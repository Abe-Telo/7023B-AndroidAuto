#!/usr/bin/env python3
"""Render 0107 production screens from the native UI using offline fixtures."""
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
UI = HERE / "zcd-highlander"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "screens-0107"
ART = sys.argv[2] if len(sys.argv) > 2 else ""
PAGES = [
    ("home", ["--page", "home", "--fixture", "home"]),
    ("settings", ["--page", "settings", "--fixture", "settings"]),
    ("bt-confirm", ["--page", "bt", "--fixture", "bt", "--action", "btnext"]),
    ("fm", ["--page", "fm", "--fixture", "fm"]),
    ("sound", ["--page", "sound", "--fixture", "sound"]),
]


def ppm_png(ppm, png):
    subprocess.check_call([sys.executable, str(HERE / "ppm_to_png.py"), str(ppm), str(png)])


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, extra in PAGES:
        ppm = OUT / f"{name}.ppm"
        cmd = [str(UI), "--host", "--ppm", str(ppm), *extra]
        if ART:
            cmd += ["--art", ART]
        subprocess.check_call(cmd)
        ppm_png(ppm, OUT / f"{name}.png")
        print(name)
    print("RENDER_0107_OK")


if __name__ == "__main__":
    main()
