#!/usr/bin/env python3
"""Offline tests for the 0106 Highlander production UI. No hardware I/O."""
import os
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
UI = HERE / "zcd-highlander"
PAGES = [
    "home", "phone", "incoming", "active", "media", "bt", "fm", "sound", "eq",
    "balance", "display", "camera", "vehicle", "diag", "system", "aa", "settings",
]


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

    check("binary exists", UI.exists())
    with tempfile.TemporaryDirectory() as tmp:
        prefs = Path(tmp) / "prefs.conf"
        env = os.environ.copy()
        env["ZCD_UI_PREFS"] = str(prefs)
        env.pop("ZCD_LIVE_PACKAGE", None)
        for page in PAGES:
            ppm = Path(tmp) / f"{page}.ppm"
            r = run(["--host", "--ppm", str(ppm), "--page", page, "--fixture", page], env)
            check(f"render {page}", r.returncode == 0 and ppm.exists() and ppm.stat().st_size > 1000, r.stderr)
            if ppm.exists():
                hdr = ppm.read_bytes().split(b"\n", 2)
                check(f"size {page}", hdr[1] == b"800 480", hdr[1])
        r = run(["--host", "--page", "home", "--hit", "500", "130"], env)
        check("home phone hit", r.stdout.strip() == "Phone", r.stdout)
        r = run(["--host", "--page", "home", "--hit", "500", "200"], env)
        check("home aa hit", r.stdout.strip() == "Android Auto", r.stdout)
        r = run(["--host", "--page", "home", "--hit", "500", "275"], env)
        check("home media hit", r.stdout.strip() == "Media", r.stdout)
        r = run(["--host", "--page", "home", "--hit", "500", "350"], env)
        check("home settings hit", r.stdout.strip() == "Settings", r.stdout)
        r = run(["--host", "--page", "settings", "--hit", "400", "300"], env)
        check("settings diagnostics hit", "Diagnostics" in r.stdout, r.stdout)
        r = run(["--host", "--page", "home", "--action", "Phone"], env)
        check("action phone", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "phone", "--action", "back"], env)
        check("back action", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "fm", "--action", "home"], env)
        check("home action", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "home", "--action", "mute"], env)
        check("mute action", r.returncode == 0 and "mute=1" in prefs.read_text(), prefs.read_text() if prefs.exists() else "")
        r = run(["--host", "--page", "fm", "--action", "fmup"], env)
        check("fm step", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "fm", "--hit", "40", "16"], env)
        check("fm back hit", r.stdout.strip() == "back", r.stdout)
        r = run(["--host", "--page", "fm", "--hit", "720", "16"], env)
        check("fm home hit", r.stdout.strip() == "home", r.stdout)
        r = run(["--host", "--page", "home", "--hit", "30", "440"], env)
        check("mute hit", r.stdout.strip() == "mute", r.stdout)
        r = run(["--host", "--page", "diag", "--action", "startdiag"], env)
        check("diag action host", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "sound", "--action", "neutral"], env)
        check("neutral prefs", r.returncode == 0 and prefs.exists(), r.stderr)
        text = prefs.read_text() if prefs.exists() else ""
        check("prefs atomic fields", "volume=20" in text and "bass=0" in text, text)
        r = run(["--host", "--page", "phone", "--fixture", "phone"], env)
        check("phone fixture", r.returncode == 0)
        src = (HERE / "zcd-highlander.c").read_text(encoding="utf-8")
        launch = (HERE / "zcd-ui.sh").read_text(encoding="utf-8")
        watch = (HERE.parent / "diag" / "zcd-input-watch.c").read_text(encoding="utf-8")
        check("no demo call", "Demo call" not in src and "Demo incoming" not in src)
        check("no fictional contacts", "Alex Morgan" not in src)
        check("uart owner comment", "exclusive UART owner" in src)
        check("no pe2 drive", "PE2" not in src or "undriven" in src.lower() or "PE2" not in src)
        check("fm source opens tuner", 'fm_cmd("open")' in src and "plan-fm-factory" in src)
        check("bt source factory plan", "plan-bt-factory" in src and 'mcu_send(stage, "84"' in src)
        check("unmute restores speakers", "plan-speakers" in src and "apply_speakers()" in src)
        check("call route on answer", "open_call_route()" in src and "restore_after_call()" in src)
        check("camera setup wrapper", "zcd-camera-preview.sh" in src)
        check("call state machine", "sync_call_page()" in src)
        check("knob change only", "knob != g_knob_seen" in src)
        check("launcher persist knob", "--persist" in launch)
        check("launcher restarts helpers", "start_prod_helpers" in launch and "stop_mcu" in launch)
        check("watcher persist mode", "--persist" in watch)
        draw = (HERE / "zcd_draw.c").read_text(encoding="utf-8")
        check("bt stale confirm", "mcu-btconfirm" in src and "btconfirm" in src)
        check("call volume applied", "on_call ? g_pref.call_vol" in src)
        check("seek adopts tuner freq", "fm_adopt_status" in src and "tuner seek found freq=" in src)
        check("artwork cached", "cache_rgb" in draw)
        check("pe11 reverse labels", "PE11 unverified" not in src and "No confirmed signal" not in src
              and "PE11 trigger unconfirmed" not in src and "PE11 %d (unverified)" not in src
              and "PE11 low in Reverse" in src)
        check("pe11 claim restore", "pe11_claim()" in src and "pe11_restore()" in src)
        check("pe11 never driven", "pe11 restore" in src and "pe11 input" in src)
        check("reverse holds camera framebuffer",
              "Camera preview owns /dev/fb0 while PE11 stays low." in src and
              "if (!g_reverse && (dirty || memcmp(&before, &g_pref, sizeof before)))\n\t\t\trender();" in src)
        check("pe11 restore keeps saved mux on failure",
              "if (run_helper(cmd))\n\t\treturn;" in src)
        check("launcher restores pe11", "restore_pe11" in launch and "ZCD_PE11_EXECUTE=1" in launch)
        check("launcher keeps pe11 save on restore failure",
              "if ZCD_PE11_EXECUTE=1 /usr/diag/zcd-reg pe11 restore" in launch)
        r = run(["--host", "--page", "home", "--replay-pe11", "1,1,1,0,0,0,1,1,1"], env)
        check("pe11 reverse debounce",
              r.stdout.splitlines() == [
                  "home reverse=0", "home reverse=0", "home reverse=0",
                  "home reverse=0", "home reverse=0", "camera reverse=1",
                  "camera reverse=1", "camera reverse=1", "home reverse=0",
              ], r.stdout)
        reg = HERE.parent / "diag" / "zcd-reg"
        if not reg.exists():
            subprocess.run(["make", "-C", str(HERE.parent / "diag"), "zcd-reg"], check=False)
        if reg.exists():
            env_reg = env.copy()
            env_reg["ZCD_PE11_MOCK"] = "0x00007000"
            env_reg["ZCD_PE11_LEVEL"] = "0"
            rr = subprocess.run([str(reg), "pe11", "read"], capture_output=True, text=True, env=env_reg)
            check("pe11 read host", rr.returncode == 0 and "level=0" in rr.stdout, rr.stdout + rr.stderr)
            env_reg.pop("ZCD_PE11_EXECUTE", None)
            rr = subprocess.run([str(reg), "pe11", "input"], capture_output=True, text=True, env=env_reg)
            check("pe11 input host mock", rr.returncode == 0 and "mux=0" in rr.stdout, rr.stdout + rr.stderr)
        logdir = Path(tmp) / "logs"
        logdir.mkdir()
        env["ZCD_LOGROOT"] = str(logdir)
        prefs.write_text("volume=25\nsource=FM Radio\n", encoding="utf-8")
        r = run(["--host", "--page", "fm", "--replay-call", "2,4,0"], env)
        check("call ringing active idle", r.stdout.split() == ["incoming", "active", "fm"], r.stdout)
        volfile = Path(tmp) / "vol"
        env["ZCD_UI_VOLFILE"] = str(volfile)
        prefs.write_text("volume=25\n", encoding="utf-8")
        r = run(["--host", "--page", "home", "--replay-knob", "20,20,22"], env)
        check("knob ignores stale baseline", r.stdout.split() == ["vol=25", "vol=25", "vol=22"], r.stdout)
        r = run(["--host", "--page", "home", "--action", "FM Radio"], env)
        check("fm select host", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "home", "--action", "mute"], env)
        r = run(["--host", "--page", "home", "--action", "mute"], env)
        check("unmute host", r.returncode == 0 and "mute=0" in prefs.read_text(), prefs.read_text())
    print(f"UI_TESTS passed={passed} failed={failed}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
