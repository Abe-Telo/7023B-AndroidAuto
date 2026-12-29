#!/usr/bin/env python3
"""Replay saved panel-correlation windows through the current timeline filters.

Reads a saved log only. No hardware I/O.
"""
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent

RUN = r'''
set -eu
Z_TMP=$1 LOGROOT=$1 Z_I0=0 Z_M0=0 Z_ALO=$4 Z_AHI=$5
z_live(){ return 0; }
sed -n "/^panel_timeline()/,/^}/p; /^panel_sort()/,/^}/p; /^panel_signals()/,/^}/p; /^panel_range()/,/^}/p" "$6" > "$Z_TMP/fns"
. "$Z_TMP/fns"
panel_timeline "$2" "$3" > "$Z_TMP/pline"
echo "RANGE $(panel_range "")"
echo "SIGNALS $(panel_signals | sort -u | tr '\n' ' ')"
cat "$Z_TMP/pline"
'''


def windows(text):
    cur = None
    for line in text.splitlines():
        f = line.split()
        if len(f) >= 7 and f[3] == "WINDOW":
            if cur:
                yield cur
            cur = {"id": f[1], "try": f[2], "name": f[4], "a": int(f[5][6:]), "b": int(f[6][4:]), "rows": []}
        elif cur and len(f) > 5 and f[0] == cur["id"] and f[2] == cur["name"] and f[3].isdigit():
            cur["rows"].append((f[3], f[4], " ".join(f[5:])))
    if cur:
        yield cur


def main():
    log = Path(sys.argv[1]).read_text(errors="replace")
    stale = Counter()
    lo, hi = 39, 40
    found = {}
    partial = 0
    with tempfile.TemporaryDirectory() as tmp:
        d = Path(tmp)
        for w in windows(log):
            ins, mcu, ui = [], [], []
            for t, kind, body in w["rows"]:
                if kind == "MCU":
                    mcu.append(body)
                elif kind == "UI":
                    ui.append(f"{t} UI {body}")
                else:
                    ins.append(body)
                    if body.startswith("OBS adc_window"):
                        s = int(body.split()[2][6:])
                        if int(t) < w["a"] or s > w["b"]:
                            stale[w["id"]] += 1
            (d / "input-events.log").write_text("".join(x + "\n" for x in ins))
            (d / "mcu-events.log").write_text("".join(x + "\n" for x in mcu))
            (d / "ptouch").write_text("".join(x + "\n" for x in ui))
            out = subprocess.run(["sh", "-c", RUN, "replay", tmp, str(w["a"]), str(w["b"]), str(lo), str(hi),
                                  str(HERE / "zcd-0103.sh")], check=True, capture_output=True, text=True).stdout
            lines = out.splitlines()
            rng = lines[0].split()[1:]
            sig = lines[1].split()[1:]
            for row in lines[2:]:
                f = row.split()
                if f[1] == "PARTIAL":
                    partial += 1
                elif f[2:4] == ["OBS", "adc_window"]:
                    assert w["a"] <= int(f[4][6:]) and int(f[0]) <= w["b"], row
                elif f[2:4] == ["OBS", "touch"]:
                    assert w["a"] <= int(f[0]) <= w["b"], row
            if w["id"] == "c_idle":
                lo, hi = map(int, rng)
                assert 0 <= lo <= hi <= 63, rng
                print(f"idle range {lo}..{hi}")
            else:
                found.setdefault((w["id"], w["try"]), Counter()).update(set(sig))
    for (tid, tr), c in found.items():
        print(f"{tid} {tr} " + (" ".join(f"{k}={v}" for k, v in sorted(c.items())) or "none"))
    print("stale adc records", sum(stale.values()), dict(stale))
    print("partial adc records", partial)
    if sum(stale.values()) != 24 or set(stale) != {"c_mode", "c_next", "c_power"}:
        return 1
    if any("adc_low" in c for c in found.values()):
        return 1
    print("PANEL_TIMING_REPLAY_OK")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
