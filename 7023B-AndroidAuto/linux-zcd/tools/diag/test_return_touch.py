"""Exercise the real stream and shell reader against fake Linux input.
Run in a disposable offline Linux container with the ARM framebuffer helper.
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
cases = [(layout, key, button_xy(layout, key))
         for layout, (ids, _) in LAYOUTS.items() for key in ids]
cases += [("menu", name, menu_xy(name)) for name in MENU]
with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    pipe = root / "input"
    os.mkfifo(pipe)
    fd = os.open(pipe, os.O_RDWR)
    src = (here / "zcd-touch-choice.c").read_text()
    assert "/dev/input/event1" in src
    (root / "touch.c").write_text(src.replace("/dev/input/event1", str(pipe)))
    subprocess.run(["gcc", "-O2", "touch.c", "-o", "touch"], cwd=root, check=True)
    sh = (here / "zcd-0103.sh").read_text()
    assert "--latest --stream" in sh
    read = sh.split("z_tap_read() {")[1].split("\n}")[0]
    script = "Z_TMP=.; Z_TAP=0; z_tap_read() {" + read + '\n}\nz_tap_read && echo "$Z_X $Z_Y"'
    tap = root / "tap"
    proc = subprocess.Popen(["./touch", "--latest", "--stream", "tap"], cwd=root)
    try:
        for seq, (layout, name, (x, y)) in enumerate(cases, 1):
            time.sleep(.065)
            events = [(3, 0, round((799-x)*4095/799)), (3, 1, round(y*4095/479)),
                      (1, 330, 1), (1, 330, 0)]
            os.write(fd, b"".join(struct.pack("llHHi", 0, 0, *e) for e in events))
            for _ in range(100):
                if tap.exists() and tap.read_text().startswith(f"{seq} "):
                    break
                time.sleep(.005)
            else:
                raise AssertionError((seq, layout, name))
            pos = subprocess.check_output(["sh", "-c", script], cwd=root, text=True).split()
            args = ["--hit-menu-0103"] if layout == "menu" else ["--hit-page-0103", layout]
            hit = subprocess.check_output([str(fb), *args, *pos], text=True).strip()
            assert hit == name, (layout, name, pos, hit)
        print("TOUCH_PIPELINE_OK", len(cases))
    finally:
        proc.terminate()
        proc.wait()
        os.close(fd)
