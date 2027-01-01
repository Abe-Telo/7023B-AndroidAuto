#!/usr/bin/env python3
"""Offline tests for the 0107 Highlander production UI. No hardware I/O."""
import os
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
UI = HERE / "zcd-highlander"
SRC = (HERE / "zcd-highlander.c").read_text(encoding="utf-8")
TOUCH = (HERE.parent / "diag" / "zcd-touch-choice.c").read_text(encoding="utf-8")
CAL = (HERE / "highlander-touch.cal").read_text(encoding="utf-8")
LAUNCH = (HERE / "zcd-ui.sh").read_text(encoding="utf-8")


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
    check("build id 0107R3", 'BUILD_ID "ZCD7106-20261230-0107R3"' in SRC)
    check("eq names factory order", '"User", "Classic", "Rock", "Pop"' in SRC)
    check("pe11 labels keep 0105R2 evidence", "PE11 low in Reverse" in SRC and "PE11 trigger unconfirmed" not in SRC)
    check("clock rejects 2020 MCU date", "year < 2024" in SRC)
    check("plan-bass applied", "plan-bass --step" in SRC and "plan-treble --step" in SRC)
    check("plan-eq applied", "plan-eq --preset" in SRC)
    check("plan-mod applied", "plan-mod --src" in SRC)
    check("hardware failure shown", "Hardware apply failed" in SRC)
    check("linux audio factory gain comparison", "Factory Gain Comparison" in SRC and "Linux Audio" in SRC)
    check("mcu wait result", "mcu-tx.result" in SRC and "mcu_wait" in SRC)
    check("clock validity", "clock_valid" in SRC and "clk_year" in SRC)
    check("source restore startup", "restore_source();" in SRC)
    check("fm presets persisted", "p0=%d" in SRC)
    check("touch queue", "zcd-ui-tap.q" in SRC and ".q" in TOUCH and "snprintf(qpath" in TOUCH)
    check("idle 40ms", "idle >= 2" in TOUCH and "idle >= 10" not in TOUCH.split("if (stream)")[1][:1800])
    check("saved cal reload", "/var/log/zcd-ui/zcd-touch.cal" in TOUCH)
    check("packaged invert_x 1", "invert_x 1" in CAL)
    check("launcher 0107R3", "ZCD7106-20261230-0107R3" in LAUNCH)
    check("leftover gain recovery before production", "recover_leftover_gain" in LAUNCH)
    check("save shutdown rc 3", 'rc" = 3' in LAUNCH)
    check("no pe2 drive", "PE2" not in SRC)
    check("host never live", "Host and fixture modes never open UART" in SRC)

    with tempfile.TemporaryDirectory() as tmp:
        prefs = Path(tmp) / "prefs.conf"
        env = os.environ.copy()
        env["ZCD_UI_PREFS"] = str(prefs)
        env.pop("ZCD_LIVE_PACKAGE", None)
        for page in ("home", "settings", "bt", "fm", "sound", "clock", "display", "touchcal", "panel", "system", "diag"):
            ppm = Path(tmp) / f"{page}.ppm"
            r = run(["--host", "--ppm", str(ppm), "--page", page, "--fixture", page], env)
            check(f"render {page}", r.returncode == 0 and ppm.exists() and ppm.stat().st_size > 1000, r.stderr)
            if ppm.exists():
                hdr = ppm.read_bytes().split(b"\n", 2)
                check(f"size {page}", hdr[1] == b"800 480", hdr[1])
        r = run(["--host", "--page", "home", "--hit", "0", "0"], env)
        check("home origin miss or control", r.returncode == 0, r.stdout)
        r = run(["--host", "--page", "home", "--hit", "799", "479"], env)
        check("home far corner", r.returncode == 0, r.stdout)
        r = run(["--host", "--page", "home", "--hit", "500", "130"], env)
        check("home phone", r.stdout.strip() == "Phone", r.stdout)
        r = run(["--host", "--page", "settings", "--hit", "400", "80"], env)
        check("settings first tile", r.stdout.strip() != "", r.stdout)
        r = run(["--host", "--page", "bt", "--fixture", "bt", "--action", "btnext"], env)
        check("bt ask host", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "sound", "--action", "bass"], env)
        check("bass host no hardware", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "sound", "--action", "eq:2"], env)
        check("eq host", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "fm", "--action", "fmsave"], env)
        check("fm save host", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "fm", "--action", "pre:0"], env)
        check("fm preset slot host", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "display", "--action", "logo"], env)
        check("logo persist host", r.returncode == 0 and prefs.exists(), r.stderr)
        text = prefs.read_text() if prefs.exists() else ""
        check("prefs include presets", "p0=" in text and "clock_manual=" in text and "logo=" in text, text)
        check("phone-time path", "/tmp/zcd-ui/phone-time" in (HERE / "local_clock.h").read_text(encoding="utf-8"))
        check("camera show session", "camera_session" in SRC and "/show" in SRC)
        media = (HERE / "media_files.h").read_text(encoding="utf-8")
        check("usb fat discovered", "find_fat_part" in media and "/dev/sda1" not in media)
        check("never mount boot card for music", "boot_media_name" in media and "/dev/mmcblk0" not in media
              and "/dev/mmcblk1p1" not in media)
        check("player waits for RUNNING", "waiting for RUNNING" in media and "Player running" not in media)
        check("call remounts media", "remount_media" in SRC)
        check("reverse stops media", "stop_playback()" in SRC)
        check("volume rollback restores hardware",
              SRC.count("(void)apply_volume();") >= 2
              or "change_playback_volume" in SRC)
        svc = (HERE.parent / "mcu" / "zcd-mcu-svc.c").read_text(encoding="utf-8")
        check("panel type not flag duration", "hold_ms=" in svc and "Payload byte 0 is table type" in svc
              and "since_flag1_ms" not in svc and "flag=%u" not in svc
              and "data=%s candidate=" in svc)
        ram = (HERE.parent / "ram" / "zcd-ram-init.c").read_text(encoding="utf-8")
        check("splash survives p3 failure", "A failed p3 mount" in ram and 'logo=0\\n' not in ram)
        check("aux factory 0x41", "0x41" in SRC)
        check("preference rollback", "sound_delta" in SRC)
        r = run(["--host", "--page", "clock", "--action", "hour+"], env)
        check("manual clock", r.returncode == 0 and "clock_manual=1" in prefs.read_text(), prefs.read_text())
        r = run(["--host", "--page", "system", "--action", "safeshut"], env)
        check("safeshut host stays 0", r.returncode == 0, r.stderr)
        r = run(["--host", "--page", "fm", "--hit", "40", "16"], env)
        check("back hit", r.stdout.strip() == "back", r.stdout)
        r = run(["--host", "--page", "fm", "--hit", "720", "16"], env)
        check("home hit", r.stdout.strip() == "home", r.stdout)
        r = run(["--host", "--page", "home", "--hit", "30", "440"], env)
        check("mute hit", r.stdout.strip() == "mute", r.stdout)
        r = run(["--host", "--page", "display", "--hit", "400", "280"], env)
        check("touch cal settings hit", "touchcal" in r.stdout, r.stdout)
        # Coordinate replay through invert_x 1 mapping used by the packaged cal.
        raw_x, raw_y = 1185, 1178
        sx = 799 - int(raw_x * 799 / 4095)
        sy = int(raw_y * 479 / 4095)
        r = run(["--host", "--page", "home", "--hit", str(sx), str(sy)], env)
        check("invert_x phone replay", r.stdout.strip() == "Phone", f"{sx},{sy} {r.stdout}")
        mirrored = 799 - sx
        r = run(["--host", "--page", "home", "--hit", str(mirrored), str(sy)], env)
        check("unmirrored miss", r.stdout.strip() != "Phone", r.stdout)

    print(f"UI_0107_TESTS passed={passed} failed={failed}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
