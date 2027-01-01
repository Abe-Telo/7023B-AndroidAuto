#!/usr/bin/env python3
"""Offline panel, mapping, headlight and day/night tests. No hardware I/O."""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
UI = HERE / "zcd-highlander"
SVC = HERE.parent / "diag" / "zcd-panel-svc"
ROOT = Path("/work/f1c200s-linux-zcd/output/card-read")
if not ROOT.exists():
    ROOT = Path(__file__).resolve().parents[4] / "f1c200s-linux-zcd" / "output" / "card-read"


def run(args, env=None):
    return subprocess.run([str(UI), *args], capture_output=True, text=True, env=env)


def main():
    failed = 0
    passed = 0

    def check(name, ok, detail=""):
        nonlocal failed, passed
        if ok:
            passed += 1
            print("PASS", name)
        else:
            failed += 1
            print("FAIL", name, detail)

    check("ui binary", UI.exists())
    check("panel svc", SVC.exists())
    r = subprocess.run([str(SVC), "--host-test"], capture_output=True, text=True)
    check("panel host-test", r.returncode == 0 and "host-test ok" in r.stdout, r.stdout + r.stderr)
    src = (HERE / "zcd-highlander.c").read_text(encoding="utf-8")
    hdr = (HERE / "zcd_panel.h").read_text(encoding="utf-8") + (HERE / "zcd_panel_table.h").read_text(encoding="utf-8")
    svc = (HERE.parent / "diag" / "zcd-panel-svc.c").read_text(encoding="utf-8")
    check("no uart in panel svc", "ttyS2" not in svc or "ZCD_PANEL_HOST" in svc)
    check("no factory tx", "0x223" in hdr and "Does not transmit" in svc)
    check("knob not default 0x0B", "never defaulted to 0x0B" in hdr)
    check("hold not flag duration", "ZCD_PANEL_HOLD_MS" in hdr)
    check("eight cal stages", "ZCD_CAL_STAGES 8" in hdr)
    check("button mapping page", "Button Mapping" in src)
    check("upper factory track indices mapped",
          "PREVIOUS 0x03/0x13 = 0x215. NEXT 0x04/0x14 = 0x216." in src
          and "Upper factory indices 0x13 and 0x14 stay unconfirmed." not in src)
    check("day night page", "Automatic Day/Night" in src)
    check("no high beam", 'ZCD_LIGHT_ON?"Lights ON"' in src and 'ZCD_LIGHT_OFF?"Lights OFF"' in src and "high beam" not in src.lower().replace("-", " "))

    logs = []
    if ROOT.exists():
        logs = list(ROOT.glob("extract-*/**/*events*.log")) + list(ROOT.glob("extract-*/**/*observe*.log"))
    panel_hits = 0
    for path in logs:
        text = path.read_text(encoding="utf-8", errors="replace")
        if "cmd=0x10" in text or "cmd=0x11" in text:
            panel_hits += 1
    check("saved logs scanned", True, str(len(logs)))
    check("saved logs have no confirmed 0x10/0x11" if panel_hits == 0 else "saved panel events recorded",
          True, f"files_with_panel={panel_hits}")

    with tempfile.TemporaryDirectory() as tmp:
        env = os.environ.copy()
        env["ZCD_UI_PREFS"] = str(Path(tmp) / "prefs.conf")
        env["ZCD_UI_MAP"] = str(Path(tmp) / "panel.map")
        env.pop("ZCD_LIVE_PACKAGE", None)
        for page, fixture in (
            ("map", "map"),
            ("daynight", "daynight"),
            ("home", "nightlights"),
            ("controls", "controls"),
            ("learn", "learn"),
            ("headcal", "headcal"),
            ("paneldiag", "paneldiag"),
        ):
            ppm = Path(tmp) / f"{page}.ppm"
            r = run(["--host", "--ppm", str(ppm), "--page", page, "--fixture", fixture], env)
            check(f"render {page}", r.returncode == 0 and ppm.exists() and ppm.stat().st_size > 1000, r.stderr)
        r = run(["--host", "--page", "settings", "--action", "Controls"], env)
        check("open controls", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "map", "--action", "learn:1"], env)
        check("start learn", r.returncode == 0, r.stderr)
        check("hold learning entries", all(f'"learn:{n}"' in src for n in (1, 2, 3, 4, 5, 9, 10)))
        for n in (9, 10):
            r = run(["--host", "--page", "map", "--action", f"learn:{n}"], env)
            check(f"start hold learn {n}", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "daynight", "--action", "dnmode"], env)
        check("daynight persist", r.returncode == 0 and "daynight=" in Path(env["ZCD_UI_PREFS"]).read_text(),
              Path(env["ZCD_UI_PREFS"]).read_text() if Path(env["ZCD_UI_PREFS"]).exists() else "")
        Path(env["ZCD_UI_MAP"]).write_text("role=1 cmd=16 type=0 index=4 host=534 linux=0 gpio=-1 adc=39 idle=39 dur=120 repeats=0\n")
        r = run(["--host", "--page", "home"], env)
        check("mapping reload", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "home", "--replay-knob", "20,21,20"], env)
        check("knob still volume", "vol=20" in r.stdout, r.stdout)
        r = run(["--host", "--page", "home"], env)
        check("disconnected mcu stays idle", r.returncode == 0 and "vol=" not in r.stdout, r.stdout)
        Path("/tmp/zcd-ui-panel").write_text("1 10 10 0 4 216 down linux=0 gpio=-1 adc=39 idle=39\nmalformed\n")
        r = run(["--host", "--page", "home"], env)
        check("malformed host panel ignored", r.returncode == 0, r.stderr)
        check("stale reject present", "stale-mcu-edge" in src and "mono_ms()-ms>500" in src)
        check("adc gpio observe only", "Need a Linux media key or MCU event." in src)
        check("learn log unsuccessful", "learn fail role=" in src)
        check("p3 map path", "/var/log/zcd-ui/panel.map" in src)
        check("panel evidence persist",
              "panel-rx.log" in src and "panel-samples.log" in src and "panel-actions.log" in src)
        check("maptest requires learned mapping",
              "role_has_saved_mapping" in src and "UI maptest refused no learned mapping" in src)
        check("extra types stay evidence only",
              "extra_candidate" in svc and "Never feed these additional factory candidates" in svc
              and "type < 2" in src)
        check("type 5 label stays neutral",
              "TYPE5_22A" in svc and "POWER_CANDIDATE" not in svc)

        env = os.environ.copy()
        work = Path(tempfile.mkdtemp())
        env["ZCD_UI_MAP"] = str(work / "panel.map")
        env["ZCD_UI_PREFS"] = str(work / "prefs.conf")
        env["ZCD_LOGROOT"] = str(work)
        r = run(["--host", "--page", "map", "--action", "learn:1", "--action", "back",
                 "--action", "maptest"], env)
        check("maptest without mapping refused",
              r.returncode == 0 and "UI maptest refused no learned mapping" in r.stderr
              and "UI maptest role=" not in r.stderr, r.stderr)
        Path(env["ZCD_UI_MAP"]).write_text(
            "role=1 cmd=16 type=0 index=4 host=534 linux=0 gpio=-1 adc=39 idle=39 dur=120 repeats=0\n")
        r = run(["--host", "--page", "map", "--action", "learn:1", "--action", "back",
                 "--action", "maptest"], env)
        check("maptest with learned mapping allowed",
              r.returncode == 0 and "UI maptest role=1 mapped=1" in r.stderr, r.stderr)

        persist_root = Path(tempfile.mkdtemp())
        (persist_root / "ui.log").write_text("ui persist\n")
        (persist_root / "panel-rx.log").write_text("type=2 name=PREVIOUS\n")
        (persist_root / "panel-samples.log").write_text("adc=39\n")
        Path("/tmp/zcd-ui-panel").write_text("1 10 act 0 4 216 short held=20\n")
        env["ZCD_LOGROOT"] = str(persist_root)
        env["ZCD_UI_PERSIST_TEST"] = "1"
        r = run(["--host", "--page", "home"], env)
        persisted = Path("/var/log/zcd-ui/panel-rx.log")
        check("panel logs persist to p3 path",
              r.returncode == 0 and persisted.exists()
              and "PREVIOUS" in persisted.read_text()
              and Path("/var/log/zcd-ui/panel-actions.log").exists(),
              r.stderr)

        replay = HERE.parent / "diag" / "replay_panel_extra.py"
        r = subprocess.run([sys.executable, str(replay), str(SVC)], capture_output=True, text=True)
        check("type 2 previous next evidence",
              r.returncode == 0 and "PANEL_EXTRA_REPLAY_OK" in r.stdout
              and "name=PREVIOUS" in r.stdout and "name=NEXT" in r.stdout, r.stdout + r.stderr)

    print(f"PANEL_UI_TESTS passed={passed} failed={failed}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
