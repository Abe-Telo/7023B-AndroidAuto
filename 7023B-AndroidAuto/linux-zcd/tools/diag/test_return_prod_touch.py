"""Exercise the production five-field tap queue independently of diagnostics."""
import os
from pathlib import Path
import struct
import subprocess
import sys
import tempfile
import time

here = Path(__file__).resolve().parent
ui = Path(sys.argv[1]).resolve() if len(sys.argv) > 1 else here.parent / "ui" / "zcd-highlander"


def runner(path):
    raw = path.read_bytes()
    if raw.startswith(b"\x7fELF") and raw[18] == 40:
        qemu = os.environ.get("QEMU_ARM", "qemu-arm-static")
        return [qemu, str(path)]
    return [str(path)]


def tap_event(x, y):
    return [(3, 0, round((799 - x) * 4095 / 799)), (3, 1, round(y * 4095 / 479)),
            (1, 330, 1), (1, 330, 0)]


launch = (here.parent / "ui" / "zcd-ui.sh").read_text()
assert "--stream /tmp/zcd-ui-tap" in launch
assert "--latest" not in launch.split("start_touch()")[1].split("pref_volume()")[0]
src = (here.parent / "ui" / "zcd-highlander.c").read_text()
assert "/tmp/zcd-ui-tap.q" in src

with tempfile.TemporaryDirectory() as tmp:
    root = Path(tmp)
    pipe = root / "input"
    os.mkfifo(pipe)
    fd = os.open(pipe, os.O_RDWR)
    tsrc = (here / "zcd-touch-choice.c").read_text().replace("/dev/input/event1", str(pipe))
    tsrc = tsrc.replace('#include "../ui/zcd_touchq.h"', '#include "zcd_touchq.h"')
    (root / "touch.c").write_text(tsrc)
    subprocess.run(["gcc", "-O2", "-I", str(here.parent / "ui"), "-DZCD_TOUCHQ_PUBLISH",
                    "touch.c", "-o", "touch"], cwd=root, check=True)
    queue = root / "tap.q"
    proc = subprocess.Popen(["./touch", "--stream", str(root / "tap")], cwd=root)
    try:
        targets = [("Phone", 500, 130), ("Settings", 568, 354), ("home-miss", 10, 10)]
        for seq, (name, x, y) in enumerate(targets, 1):
            time.sleep(.065)
            os.write(fd, b"".join(struct.pack("llHHi", 0, 0, *e) for e in tap_event(x, y)))
            for _ in range(100):
                if queue.exists() and queue.read_text().strip():
                    break
                time.sleep(.005)
            else:
                raise AssertionError(("queue", seq, name))
            line = queue.read_text().strip().splitlines()[-1].split()
            assert len(line) == 5, line
            assert line[0] == str(seq), line
            sx, sy = line[1], line[2]
            hit = subprocess.check_output(
                runner(ui) + ["--host", "--page", "home", "--hit", sx, sy], text=True).strip()
            if name == "home-miss":
                assert hit != "Phone", hit
            else:
                assert hit == name, (name, sx, sy, hit)
            print("PROD_QUEUE", seq, name, sx, sy, hit)
            queue.write_text("")
        latest = root / "tap"
        assert not latest.exists() or latest.read_text().count(" ") != 2
        print("PROD_QUEUE_OK", len(targets))
    finally:
        proc.terminate()
        proc.wait()
        os.close(fd)
