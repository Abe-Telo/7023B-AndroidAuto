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
        check("no demo call", "Demo call" not in src and "Demo incoming" not in src)
        check("no fictional contacts", "Alex Morgan" not in src)
        check("uart owner comment", "exclusive UART owner" in src)
        check("no pe2 drive", "PE2" not in src or "undriven" in src.lower() or "PE2" not in src)
    print(f"UI_TESTS passed={passed} failed={failed}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
