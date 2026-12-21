# start.exe stub: rebuild, install, rollback (not done yet)

`start.cs` was changed on 2026-12-12 (title parsing; see header comment).
The installed binaries were **not** rebuilt or replaced. As of that date these
three files are identical (sha256 517d3f24…cfa) and contain the OLD parser:

- `tools/startfix/start.exe`
- `prefix/drive_c/windows/system32/start.exe`
- `prefix/drive_c/windows/syswow64/start.exe`

The sign-in flow (`cmd /c start <url>`, no title) behaves the same with old and
new parser, so a rebuild is optional. It matters only for callers that pass
a title (`start "" <url>`, `start "Title" "C:\path\app.exe"`).

## 0. Test first (no Wine)
    tests/startfix/run.sh        # builds start.cs natively with ~/.dotnet, LangVersion 5

## 1. Rebuild (uses Wine; close Altium first)
    cd ~/Documents/altium-wine && source env.sh
    wine 'C:\windows\Microsoft.NET\Framework\v4.0.30319\csc.exe' /nologo \
        /out:'Z:\home\USER\Documents\altium-wine\tools\startfix\start.new.exe' \
        'Z:\home\USER\Documents\altium-wine\tools\startfix\start.cs'
    file tools/startfix/start.new.exe   # expect: PE32 ... Mono/.Net assembly

## 2. Install
    cd ~/Documents/altium-wine
    mkdir -p tools/startfix/prev
    cp -p prefix/drive_c/windows/system32/start.exe tools/startfix/prev/start.system32.exe
    cp -p prefix/drive_c/windows/syswow64/start.exe tools/startfix/prev/start.syswow64.exe
    cp tools/startfix/start.new.exe prefix/drive_c/windows/system32/start.exe
    cp tools/startfix/start.new.exe prefix/drive_c/windows/syswow64/start.exe
    mv tools/startfix/start.exe tools/startfix/prev/start.exe && mv tools/startfix/start.new.exe tools/startfix/start.exe
    sha256sum tools/startfix/start.exe prefix/drive_c/windows/sys*/start.exe   # all equal
The `start.exe=native` DllOverride is already in place; nothing else changes.
Smoke test: sign out/in in Altium (browser must open), or
`wine cmd /c start "" "https://example.invalid/?x=<300 a's>"`.

## 3. Rollback
To the previous stub:

    cp -p tools/startfix/prev/start.system32.exe prefix/drive_c/windows/system32/start.exe
    cp -p tools/startfix/prev/start.syswow64.exe prefix/drive_c/windows/syswow64/start.exe
    cp -p tools/startfix/prev/start.exe tools/startfix/start.exe

To Wine's builtin start.exe: copy `tools/startfix/orig/*` back and delete the
`start.exe` DllOverride (notes/2026-12-07-installer.md §2).
