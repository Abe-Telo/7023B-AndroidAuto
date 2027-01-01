"""Live diagnostic button run: stream, shell reader, framebuffer hits, SAVE."""
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import time

from test_0103_package import button_xy, menu_xy

here = Path(__file__).resolve().parent
fb = Path(sys.argv[1]).resolve()
guide = Path(sys.argv[2]).resolve()
menu = Path(sys.argv[3]).resolve()


def runner(path):
    raw = path.read_bytes()
    if raw.startswith(b"\x7fELF") and raw[18] == 40:
        qemu = os.environ.get("QEMU_ARM", "qemu-arm-static")
        return [qemu, str(path)]
    return [str(path)]


def tap_event(x, y):
    return [(3, 0, round((799 - x) * 4095 / 799)), (3, 1, round(y * 4095 / 479)),
            (1, 330, 1), (1, 330, 0)]


buttons = [
    ("STOP", "run", "stop", button_xy("run", "stop")),
    ("BACK", "run", "back", button_xy("run", "back")),
    ("HOME", "home", "home", (400, 20)),
    ("SKIP", "run", "skip", button_xy("run", "skip")),
    ("HEARD", "heard", "heard", button_xy("heard", "heard")),
    ("CLICK ONLY", "tone", "blip", button_xy("tone", "blip")),
    ("NOT HEARD", "heard", "notheard", button_xy("heard", "notheard")),
    ("REVIEW", "menu", "review", menu_xy("review")),
    ("FINISH", "menu", "finish", menu_xy("finish")),
]

guide_text = guide.read_text()
menu_text = menu.read_text()
assert "--latest --stream" in guide_text
assert "z_wait_xy()" in guide_text
assert "z_wait_xy" in menu_text
assert "z_save()" in guide_text

with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    pipe = root / "input"
    os.mkfifo(pipe)
    fd = os.open(pipe, os.O_RDWR)
    src = (here / "zcd-touch-choice.c").read_text().replace("/dev/input/event1", str(pipe))
    src = src.replace('#include "../ui/zcd_touchq.h"', '#include "zcd_touchq.h"')
    (root / "touch.c").write_text(src)
    subprocess.run(["gcc", "-O2", "-I", str(here.parent / "ui"), "-DZCD_TOUCHQ_PUBLISH",
                    "touch.c", "-o", "touch"], cwd=root, check=True)
    tap = root / "tap"
    proc = subprocess.Popen(["./touch", "--latest", "--stream", "tap"], cwd=root)
    read = guide_text.split("z_tap_read() {")[1].split("\n}")[0]
    script = "Z_TMP=.; Z_TAP=0; z_tap_read() {" + read + '\n}\nz_tap_read && echo "$Z_X $Z_Y"'
    try:
        for seq, (label, layout, name, (x, y)) in enumerate(buttons, 1):
            time.sleep(.065)
            os.write(fd, b"".join(struct.pack("llHHi", 0, 0, *e) for e in tap_event(x, y)))
            for _ in range(100):
                if tap.exists() and tap.read_text().startswith(f"{seq} "):
                    break
                time.sleep(.005)
            else:
                raise AssertionError((label, seq))
            pos = subprocess.check_output(["sh", "-c", script], cwd=root, text=True).split()
            if name == "home":
                assert int(pos[1]) < 40, pos
                hit = "home"
            elif layout == "menu":
                hit = subprocess.check_output(runner(fb) + ["--hit-menu-0103", *pos], text=True).strip()
            else:
                hit = subprocess.check_output(runner(fb) + ["--hit-page-0103", layout, *pos], text=True).strip()
            assert hit == name, (label, pos, hit)
            print(f"{label} RESPOND x={pos[0]} y={pos[1]} hit={hit}")
        logroot = root / "ram"
        sdroot = root / "sd"
        logroot.mkdir()
        sdroot.mkdir()
        for name in ("attempts.tsv", "commands.log", "zcd-0103-report.json", "zcd-0103-summary.txt"):
            (logroot / name).write_text(name + "\n")
        save = r"""
LOGROOT="$1"
SDROOT="$2"
LOG_FAIL=0
ERRDST=/dev/null
z_mem() { :; }
z_report() {
  echo report > "$LOGROOT/zcd-0103-report.json"
  echo summary > "$LOGROOT/zcd-0103-summary.txt"
}
z_sd_mounted() { return 0; }
log() { echo "$*"; }
note_log_fail() { LOG_FAIL=1; }
""" + "z_save() {" + guide_text.split("z_save() {")[1].split("\n}\n")[0] + "\n}\nz_save\n"
        out = subprocess.check_output(["sh", "-c", save, "save", str(logroot), str(sdroot)], text=True)
        assert "0103 SAVE OK" in out, out
        for name in ("attempts.tsv", "commands.log", "zcd-0103-report.json", "zcd-0103-summary.txt"):
            assert (sdroot / name).read_text() == (logroot / name).read_text()
        print("SAVE RESPOND 0103 SAVE OK")
        print("DIAG_LIVE_OK")
    finally:
        proc.terminate()
        proc.wait()
        os.close(fd)
