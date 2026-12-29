#!/usr/bin/env python3
"""Render 0106 production screens from the native UI using offline fixtures."""
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
UI = HERE / "zcd-highlander"
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE / "screens"
ART = sys.argv[2] if len(sys.argv) > 2 else ""
SPLASH = sys.argv[3] if len(sys.argv) > 3 else ""
FB = HERE.parent / "diag" / "zcd-fb-menu"
PAGES = [
    ("02-home", "home", "home"),
    ("03-phone", "phone", "phone"),
    ("04-incoming", "incoming", "incoming"),
    ("05-active", "active", "active"),
    ("06-media", "media", "media"),
    ("07-bt", "bt", "bt"),
    ("08-fm", "fm", "fm"),
    ("09-sound", "sound", "sound"),
    ("10-eq", "eq", "eq"),
    ("11-balance", "balance", "balance"),
    ("12-display", "display", "display"),
    ("13-camera", "camera", "camera"),
    ("14-vehicle", "vehicle", "vehicle"),
    ("15-diag", "diag", "diag"),
    ("16-system", "system", "system"),
    ("17-aa", "aa", "aa"),
    ("18-settings", "settings", "settings"),
]


def ppm_png(ppm, png):
    subprocess.check_call([sys.executable, str(HERE / "ppm_to_png.py"), str(ppm), str(png)])


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    if SPLASH and Path(SPLASH).exists() and FB.exists():
        ppm = OUT / "01-splash.ppm"
        subprocess.check_call([str(FB), "--host", "--ppm", str(ppm), "--splash", SPLASH])
        ppm_png(ppm, OUT / "01-splash.png")
    for name, page, fixture in PAGES:
        ppm = OUT / f"{name}.ppm"
        cmd = [str(UI), "--host", "--ppm", str(ppm), "--page", page, "--fixture", fixture]
        if ART:
            cmd += ["--art", ART]
        subprocess.check_call(cmd)
        ppm_png(ppm, OUT / f"{name}.png")
        print(name)
    print("RENDER_0106_OK")


if __name__ == "__main__":
    main()
