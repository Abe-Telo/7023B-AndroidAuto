"""Exercise the diagnostic --latest stream and the real framebuffer helper.
Run in a disposable offline Linux container. The framebuffer helper may be
the host build or the packaged ARM binary.
"""
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import time

from test_0103_package import LAYOUTS, MENU, button_xy, menu_xy

here = Path(__file__).resolve().parent
fb = Path(sys.argv[1]).resolve()


def runner(path):
    data = path.read_bytes()[:5]
    if data.startswith(b"\x7fELF") and path.read_bytes()[18] == 40:
        qemu = os.environ.get("QEMU_ARM", "qemu-arm-static")
        return [qemu, str(path)]
    return [str(path)]


def tap_event(x, y):
    return [(3, 0, round((799 - x) * 4095 / 799)), (3, 1, round(y * 4095 / 479)),
            (1, 330, 1), (1, 330, 0)]


cases = [(layout, key, button_xy(layout, key))
         for layout, (ids, _) in LAYOUTS.items() for key in ids]
cases += [("menu", name, menu_xy(name)) for name in MENU]
named = [
    ("run", "stop", button_xy("run", "stop")),
    ("run", "back", button_xy("run", "back")),
    ("run", "skip", button_xy("run", "skip")),
    ("heard", "heard", button_xy("heard", "heard")),
    ("tone", "blip", button_xy("tone", "blip")),
    ("heard", "notheard", button_xy("heard", "notheard")),
    ("menu", "review", menu_xy("review")),
    ("menu", "finish", menu_xy("finish")),
    ("home", "home", (400, 20)),
]
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    pipe = root / "input"
    os.mkfifo(pipe)
    fd = os.open(pipe, os.O_RDWR)
    src = (here / "zcd-touch-choice.c").read_text()
    assert "/dev/input/event1" in src
    src = src.replace("/dev/input/event1", str(pipe)).replace(
        '#include "../ui/zcd_touchq.h"', '#include "zcd_touchq.h"')
    (root / "touch.c").write_text(src)
    subprocess.run(["gcc", "-O2", "-I", str(here.parent / "ui"), "-DZCD_TOUCHQ_PUBLISH",
                    "touch.c", "-o", "touch"], cwd=root, check=True)
    sh = (here / "zcd-0103.sh").read_text()
    assert "--latest --stream" in sh
    assert "z_wait_xy()" in sh
    read = sh.split("z_tap_read() {")[1].split("\n}")[0]
    script = "Z_TMP=.; Z_TAP=0; z_tap_read() {" + read + '\n}\nz_tap_read && echo "$Z_X $Z_Y"'
    tap = root / "tap"
    proc = subprocess.Popen(["./touch", "--latest", "--stream", "tap"], cwd=root)
    seen = {}
    try:
        for seq, (layout, name, (x, y)) in enumerate(cases, 1):
            time.sleep(.065)
            os.write(fd, b"".join(struct.pack("llHHi", 0, 0, *e) for e in tap_event(x, y)))
            for _ in range(100):
                if tap.exists() and tap.read_text().startswith(f"{seq} "):
                    break
                time.sleep(.005)
            else:
                raise AssertionError((seq, layout, name))
            pos = subprocess.check_output(["sh", "-c", script], cwd=root, text=True).split()
            args = ["--hit-menu-0103"] if layout == "menu" else ["--hit-page-0103", layout]
            hit = subprocess.check_output(runner(fb) + [*args, *pos], text=True).strip()
            assert hit == name, (layout, name, pos, hit)
        print("TOUCH_PIPELINE_OK", len(cases))
        seq = len(cases)
        for layout, name, (x, y) in named:
            seq += 1
            time.sleep(.065)
            os.write(fd, b"".join(struct.pack("llHHi", 0, 0, *e) for e in tap_event(x, y)))
            for _ in range(100):
                if tap.exists() and tap.read_text().startswith(f"{seq} "):
                    break
                time.sleep(.005)
            else:
                raise AssertionError(("named", seq, layout, name))
            pos = subprocess.check_output(["sh", "-c", script], cwd=root, text=True).split()
            if name == "home":
                assert int(pos[1]) < 40, pos
                hit = "home"
            elif layout == "menu":
                hit = subprocess.check_output(runner(fb) + ["--hit-menu-0103", *pos], text=True).strip()
            else:
                hit = subprocess.check_output(runner(fb) + ["--hit-page-0103", layout, *pos], text=True).strip()
            assert hit == name, (layout, name, pos, hit)
            seen[name] = pos
            print("DIAG_BUTTON", name, " ".join(pos), hit)
        for need in ("stop", "back", "home", "skip", "heard", "blip", "notheard", "review", "finish"):
            assert need in seen, need
        print("DIAG_NAMED_BUTTONS_OK")
    finally:
        proc.terminate()
        proc.wait()
        os.close(fd)
