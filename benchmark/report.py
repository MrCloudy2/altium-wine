#!/usr/bin/env python3
# SPDX-License-Identifier: LGPL-2.1-or-later
"""Compare results: report.py windows-*.csv linux-*.csv [more linux-*.csv] > report.md"""
import csv
import statistics as st
import sys
from collections import defaultdict

HIGHER = {"fps"}                       # everything else: lower is better
HIDDEN = {"cpu_time", "cpu_cores", "gdi_objects", "user_objects", "width", "height"}
# What a user notices. Slower than this on Windows too means that Altium itself is slow.
SLOW = {"fps": ("<", 30), "lag": (">", 100), "first_change": (">", 200), "settled": (">", 1500),
        "window": (">", 500), "drawn": (">", 800)}
SLOW_TEST = {"app.start": 30000, "app.close": 10000, "project.": 20000, "pcb.open": 20000, "sch.open": 5000}
NOISE = {"ms": 15, "fps": 3, "MB": 50}  # smaller differences than this are not a result
PROBLEMS = {"failed", "stuck", "question", "left_open", "aborted"}


def load(files):
    data, info, problems = defaultdict(lambda: defaultdict(list)), defaultdict(dict), defaultdict(list)
    limited = set()
    for f in files:
        with open(f, encoding="utf-8-sig", newline="") as h:
            for r in csv.DictReader(h):
                s, t, m = r["system"], r["test"], r["metric"]
                if t.startswith("info."):
                    if not t.startswith("info.left_after"):
                        info[t[5:] + ("" if m == "text" else " " + m)][s] = r["note"] if m == "text" else r["value"]
                    elif r["note"].strip(" ;"):
                        problems[(s, "Wine still running after Altium closed", r["note"].strip(" ;"))].append(t[-1])
                    continue
                if m in PROBLEMS or (m == "left_behind" and float(r["value"])) or "TIMEOUT" in r["note"] or "WARNING" in r["note"]:
                    problems[(s, t + " " + m, r["note"])].append(r["run"])
                if m in PROBLEMS or m == "left_behind" or "TIMEOUT" in r["note"]:
                    continue
                if "LIMIT" in r["note"]:
                    limited.add((s, t, m))
                data[(t, m, r["unit"])][s].append(float(r["value"]))
    return data, info, problems, limited


def slow(test, metric, value):
    if metric in ("ready", "settled", "exit"):
        for p, lim in SLOW_TEST.items():
            if test.startswith(p):
                return value > lim
    op, lim = SLOW.get(metric, (None, 0))
    return op == "<" and value < lim or op == ">" and value > lim


def verdict(key, win, lin, limited):
    """Returns (ratio, text). ratio > 1: Linux is worse."""
    t, m, unit = key
    w, l = st.median(win), st.median(lin)
    up = m in HIGHER
    ratio = (w / l if l else float("inf")) if up else (l / w if w else float("inf") if l else 1)
    # A value at the limit of the measurement only says "at least this much".
    lw, ll = ("windows", t, m) in limited, ("linux", t, m) in limited
    if lw and ll or lw and ratio < 1 or ll and ratio > 1:
        return ratio, "unclear, at the limit of the measurement"
    if len(win) < 3 or len(lin) < 3:
        return ratio, "too few runs"
    overlap = min(max(win), max(lin)) >= max(min(win), min(lin))
    if abs(w - l) <= NOISE.get(unit, 0) or overlap or 1 / 1.15 < ratio < 1.15:
        return ratio, "**Altium** (slow on both)" if slow(t, m, w) and slow(t, m, l) else "same"
    if ratio < 1:
        return ratio, "**Linux is better**" + (", still slow" if slow(t, m, l) else "")
    if slow(t, m, w):
        return ratio, "**ours** and Altium (slow on Windows, slower on Linux)"
    return ratio, "**ours**" + ("" if slow(t, m, l) or ratio >= 1.5 else " (small)")


def main(files):
    data, info, problems, limited = load(files)
    out = ["# Altium: Windows and Linux compared", "", "| | Windows | Linux |", "|---|---|---|"]
    for k, v in info.items():
        out.append(f"| {k} | {v.get('windows', '-')} | {v.get('linux', '-')} |")
    out.append("")
    for k in ("altium", "screen width", "screen height"):
        v = info.get(k, {})
        if len(v) == 2 and v["windows"].strip() != v["linux"].strip():
            out += [f"**Not a fair comparison: `{k}` differs ({v['windows']} / {v['linux']}).**", ""]
    rows = []
    for key, v in data.items():
        if key[1] in HIDDEN:
            continue
        if not v.get("windows") or not v.get("linux"):
            rows.append((0, key, v, "only on one system"))
        else:
            ratio, text = verdict(key, v["windows"], v["linux"], limited)
            rows.append((ratio, key, v, text))

    def cell(x):
        if not x:
            return "-"
        return f"{st.median(x):.4g} ({min(x):.4g}-{max(x):.4g})" if st.median(x) < 1000 else f"{st.median(x):.0f} ({min(x):.0f}-{max(x):.0f})"

    def table(title, sel):
        if not sel:
            return
        out.extend([f"## {title}", "", "| Test | Value | Windows | Linux | Linux / Windows | Verdict |", "|---|---|---|---|---|---|"])
        for ratio, (t, m, u), v, txt in sel:
            out.append(f"| {t} | {m}{' ' + u if u and u != m else ''} | {cell(v.get('windows'))} | {cell(v.get('linux'))} | {format(ratio, '.2f') if ratio else '-'} | {txt} |")
        out.append("")

    out += ["Median (lowest-highest). The ratio is always \"how much worse is Linux\": 2.00 = twice as bad, 0.50 = twice as good.", ""]
    rows.sort(key=lambda r: -r[0])
    table("Slower on Linux: ours to fix", [r for r in rows if "ours" in r[3]])
    table("Better on Linux", [r for r in rows if "better" in r[3]][::-1])
    table("Slow on both: Altium", [r for r in rows if "Altium" in r[3] and "ours" not in r[3]])
    table("Same or unclear", [r for r in rows if not any(w in r[3] for w in ("ours", "better", "Altium"))])
    if problems:
        out += ["## Problems", "", "| System | What | Note | Runs |", "|---|---|---|---|"]
        out += [f"| {s} | {w} | {n} | {', '.join(sorted(set(r)))} |" for (s, w, n), r in sorted(problems.items())]
    print("\n".join(out))


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
