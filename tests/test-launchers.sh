#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Fake-runtime tests for env.sh, altium.sh and tools/winput.sh.
# Never runs real Wine: copies the scripts into a temporary $HOME with stub
# wine/wineserver executables (private runtime and a "system" decoy on PATH).
# Usage: tests/test-launchers.sh
set -u
SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/altium-wine-test.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
pass=0 fail=0
ok()  { pass=$((pass+1)); echo "ok   - $*"; }
bad() { fail=$((fail+1)); echo "FAIL - $*"; }

# A stub that records who ran, its args (one per line, bracketed) and env.
mkstub() { # path tag
    cat >"$1" <<EOF
#!/bin/bash
{
  echo "RAN $2 \$(basename "\$0")"
  echo "PWD=\$PWD"
  echo "WINEDEBUG=\${WINEDEBUG-<unset>}"
  echo "WINEPREFIX=\${WINEPREFIX-<unset>}"
  echo "WINESERVER=\${WINESERVER-<unset>}"
  for a in "\$@"; do echo "ARG[\$a]"; done
} >>"\$FAKE_LOG"
# A real wine starts wineserver; resolve it the way wine would (PATH).
if [ "\$(basename "\$0")" = wine ]; then wineserver --fake-from-wine; fi
exit 0
EOF
    chmod +x "$1"
}

# Fresh fake tree: $1 = case dir. Sets H (fake HOME), W, RT, SYS, FAKE_LOG.
setup() {
    H="$TMP/$1"; W="$H/Documents/altium-wine"; RT="$W/wine-runtime/bin"; SYS="$H/sysbin"
    mkdir -p "$RT" "$SYS" "$W/tools/winput" "$W/prefix/drive_c/Program Files/Altium/AD26"
    cp "$SRC/env.sh" "$SRC/altium.sh" "$W/"; cp "$SRC/tools/winput.sh" "$W/tools/"
    : >"$W/tools/winput/winput.exe"
    mkstub "$RT/wine" private; mkstub "$RT/wineserver" private
    mkstub "$SYS/wine" SYSTEM; mkstub "$SYS/wineserver" SYSTEM
    export FAKE_LOG="$H/fake.log"; : >"$FAKE_LOG"
}
# Run a command in a clean env: fake HOME, system decoys first on PATH.
run() { env -i HOME="$H" PATH="$SYS:/usr/bin:/bin" FAKE_LOG="$FAKE_LOG" ${EXTRA_ENV:-} "$@"; }

# Launcher invocations; each prints nothing itself, exit status matters.
L_env='source "$HOME/Documents/altium-wine/env.sh" || exit 9; wine run-me "a b"'
launch() { # which [args]
    local which="$1"; shift
    case "$which" in
        env)    run bash -c "$L_env" ;;
        altium) run bash "$W/altium.sh" "$@" ;;
        winput) run bash "$W/tools/winput.sh" "$@" ;;
    esac
}

# ---- HIGH 1: missing / non-executable private binaries ----------------------
for launcher in env altium winput; do
  for bin in wine wineserver; do
    for mode in missing nonexec; do
        setup "h1-$launcher-$bin-$mode"
        if [ $mode = missing ]; then rm "$RT/$bin"; else chmod -x "$RT/$bin"; fi
        launch $launcher >"$H/out" 2>&1; rc=$?
        name="$launcher: private $bin $mode"
        if [ $rc -eq 0 ]; then bad "$name: exit status 0 (expected failure)"
        elif grep -q 'RAN SYSTEM' "$FAKE_LOG"; then bad "$name: system stub ran"
        elif grep -q 'RAN private' "$FAKE_LOG"; then bad "$name: wine ran despite incomplete runtime"
        else ok "$name -> rc=$rc, no stub ran"; fi
    done
  done
done

# Sourcing a broken env.sh must not kill the shell or half-apply the env.
setup h1-source-safe; rm "$RT/wineserver"
out="$(run bash -c 'p0=$PATH; source "$HOME/Documents/altium-wine/env.sh"; rc=$?
  echo "alive rc=$rc samepath=$([ "$PATH" = "$p0" ] && echo y || echo n) prefix=${WINEPREFIX-unset}"' 2>/dev/null)"
[ "$out" = "alive rc=1 samepath=y prefix=unset" ] && ok "bash: failed source returns 1, shell survives, env untouched" \
    || bad "bash: failed source: got '$out'"
if command -v zsh >/dev/null; then
    out="$(run zsh -f -c 'source "$HOME/Documents/altium-wine/env.sh"; echo "alive rc=$? prefix=${WINEPREFIX-unset}"' 2>/dev/null)"
    [ "$out" = "alive rc=1 prefix=unset" ] && ok "zsh: failed source returns 1, shell survives" || bad "zsh: failed source: got '$out'"
    setup h1-zsh-ok
    out="$(run zsh -f -c 'source "$HOME/Documents/altium-wine/env.sh"; echo "rc=$? $(whence -p wine)"' 2>/dev/null)"
    [ "$out" = "rc=0 $RT/wine" ] && ok "zsh: valid source puts private wine first" || bad "zsh: valid source: got '$out'"
fi
# Sourcing twice does not keep growing PATH; leaves no helper names behind.
setup h1-idempotent
out="$(run bash -c 'source "$HOME/Documents/altium-wine/env.sh"; p1=$PATH; source "$HOME/Documents/altium-wine/env.sh";
  [ "$PATH" = "$p1" ] && echo same || echo grew; declare -F | grep -c altium_wine')"
[ "$out" = "$(printf 'same\n0')" ] && ok "env.sh: re-source keeps PATH, no leaked functions" || bad "env.sh: re-source: got '$out'"

# ---- HIGH 1: valid runtime, args with spaces intact --------------------------
check_valid() { # name expected-args...
    local name="$1"; shift
    if grep -q 'RAN SYSTEM' "$FAKE_LOG"; then bad "$name: system stub ran"; return; fi
    grep -q '^RAN private wine$' "$FAKE_LOG" || { bad "$name: private wine did not run"; return; }
    grep -q '^RAN private wineserver$' "$FAKE_LOG" || { bad "$name: private wineserver not first on PATH"; return; }
    local got want
    got="$(awk '/^RAN private wine$/{f=1;next} /^RAN /{f=0} f && /^ARG\[/' "$FAKE_LOG")"
    want="$(for a in "$@"; do echo "ARG[$a]"; done)"
    [ "$got" = "$want" ] && ok "$name: args intact" || bad "$name: args differ:
--- want
$want
--- got
$got"
}
setup h1-valid-env;    launch env >/dev/null 2>&1 && check_valid "env.sh valid" run-me "a b" || bad "env.sh valid: nonzero exit"
setup h1-valid-altium; run bash "$W/altium.sh" "Z:\\My Projects\\a b.PrjPcb" "two  spaces" "" >/dev/null 2>&1 \
    && check_valid "altium.sh valid" X2.EXE "Z:\\My Projects\\a b.PrjPcb" "two  spaces" "" || bad "altium.sh valid: nonzero exit"
grep -q "^PWD=$W/prefix/drive_c/Program Files/Altium/AD26\$" "$FAKE_LOG" && ok "altium.sh: runs in AD26 dir" || bad "altium.sh: wrong cwd"
grep -q "^WINESERVER=$RT/wineserver\$" "$FAKE_LOG" && ok "altium.sh: WINESERVER is the private path" || bad "altium.sh: WINESERVER not private"
setup h1-valid-winput; run bash "$W/tools/winput.sh" key "ctrl s" "" >/dev/null 2>&1 \
    && check_valid "winput.sh valid" "$W/tools/winput/winput.exe" key "ctrl s" "" || bad "winput.sh valid: nonzero exit"

# ---- MEDIUM 2: WINEDEBUG defaults and overrides -----------------------------
dbg() { awk -F= '/^RAN private wine$/{f=1} f && /^WINEDEBUG=/{sub(/^WINEDEBUG=/,""); print; exit}' "$FAKE_LOG"; }
expect_dbg() { # name want
    local got; got="$(dbg)"; [ "$got" = "$2" ] && ok "$1: WINEDEBUG=$2" || bad "$1: WINEDEBUG='$got', want '$2'"
}
setup m2-altium-unset;  run bash "$W/altium.sh" >/dev/null 2>&1;                      expect_dbg "altium.sh unset" "err+all,fixme-all"
setup m2-altium-user;   EXTRA_ENV="WINEDEBUG=+relay" run bash "$W/altium.sh" >/dev/null 2>&1; expect_dbg "altium.sh user override" "+relay"
setup m2-env-unset;     launch env >/dev/null 2>&1;                                    expect_dbg "env.sh unset" "-all"
setup m2-env-user;      EXTRA_ENV="WINEDEBUG=warn+all" launch env >/dev/null 2>&1;    expect_dbg "env.sh user override" "warn+all"
setup m2-winput-unset;  launch winput >/dev/null 2>&1;                                 expect_dbg "winput.sh unset" "-all"
setup m2-winput-user;   EXTRA_ENV="WINEDEBUG=+relay" launch winput >/dev/null 2>&1;   expect_dbg "winput.sh stays quiet" "-all"

echo "# $pass passed, $fail failed"
[ $fail -eq 0 ]
