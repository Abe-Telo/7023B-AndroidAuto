#!/usr/bin/env python3
"""Run the packaged ARM MCU service, panel service and production UI together.

MCU frames come from a pseudo terminal and the display is a file.
No hardware is opened and nothing is transmitted.
"""
import os
import struct
import subprocess
import sys
import tempfile
import time
import zlib
from pathlib import Path

IMAGE = Path(sys.argv[1]).resolve()
OUT = Path(sys.argv[2]).resolve() if len(sys.argv) > 2 else None
QEMU = os.environ.get("ZCD_QEMU", "qemu-arm-static")


def frame(cmd, payload):
    body = bytes([len(payload), cmd]) + bytes(payload)
    return b"\x55\xaa" + body + bytes([(-sum(body)) & 0xFF])


def wait(pred, what, limit=20):
    end = time.monotonic() + limit
    while time.monotonic() < end:
        if pred():
            return
        time.sleep(0.02)
    raise SystemExit(f"timeout waiting for {what}")


def png(raw, path):
    rows = bytearray()
    for y in range(480):
        rows.append(0)
        line = raw[y * 3200:(y + 1) * 3200]
        rgb = bytearray(2400)
        rgb[0::3], rgb[1::3], rgb[2::3] = line[2::4], line[1::4], line[0::4]
        rows += rgb

    def chunk(t, d):
        return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
    path.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", 800, 480, 8, 2, 0, 0, 0))
                     + chunk(b"IDAT", zlib.compress(bytes(rows), 9)) + chunk(b"IEND", b""))


def main():
    for f in ("/tmp/zcd-ui-panel", "/tmp/zcd-ui-lights", "/tmp/zcd-ui-tap.q", "/tmp/zcd-ui-tap", "/tmp/zcd-ui-learning"):
        Path(f).unlink(missing_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        subprocess.run(f"gzip -dc '{IMAGE}' | cpio -idm --quiet", shell=True, cwd=root, check=True)
        logs = root / "ram/ZCD7106-20261230-0107R2"
        logs.mkdir(parents=True, exist_ok=True)
        fb, mp, uilog = root / "fb", root / "panel.map", root / "ui.log"
        env = {k: v for k, v in os.environ.items() if not k.startswith("ZCD_")}
        env.update(ZCD_LOGROOT=str(logs), ZCD_UI_PREFS=str(root / "prefs.conf"), ZCD_UI_MAP=str(mp),
                   ZCD_UI_FBFILE=str(fb), ZCD_UI_LEARNLOG=str(root / "learn.log"),
                   ZCD_UI_VOLFILE=str(root / "vol"), ZCD_HIGHLANDER_ART=str(root / "usr/share/zcd/highlander.zrgb"))
        diag = root / "usr/diag"
        procs = []

        def start(name, args, extra=None, err=subprocess.DEVNULL):
            p = subprocess.Popen([QEMU, str(diag / name), *args], env={**env, **(extra or {})},
                                 stdout=subprocess.DEVNULL, stderr=err)
            procs.append(p)
            return p

        master, slave = os.openpty()

        def rx(cmd, payload):
            os.write(master, frame(cmd, payload))

        seq = [0]

        def tap(x, y, want):
            seq[0] += 1
            Path("/tmp/zcd-ui-tap.t").write_text(f"{seq[0]} {x} {y}\n")
            os.replace("/tmp/zcd-ui-tap.t", "/tmp/zcd-ui-tap.q")
            wait(lambda: f"hit={want}" in uilog.read_text(errors="replace"), want)
            time.sleep(0.3)

        def press(index, hold):
            rx(0x10, [0, 0, 0, 0, 0, index])
            time.sleep(hold)
            rx(0x11, [0, 0, 0, 0, 0, index])
            time.sleep(0.4)

        try:
            start("zcd-mcu-svc", ["--device", os.ttyname(slave), "--baud", "460800", "--dir", str(logs),
                                  "--seconds", "0"],
                  {"ZCD_MCU_TX_PROFILE": "0103", "ZCD_MCU_REDACT": "1"})
            wait(lambda: (logs / "mcu-svc.log").exists() and "exclusive UART owner" in (logs / "mcu-svc.log").read_text(),
                 "mcu service")
            rx(0x13, [0, 1, 0, 0, 0])
            wait(lambda: (logs / "mcu-events.log").exists(), "mcu events")
            start("zcd-panel-svc", ["--persist", "--dir", str(logs)])
            wait(lambda: Path("/tmp/zcd-ui-lights").exists(), "panel service")
            with open(uilog, "w") as err:
                start("zcd-highlander", ["--page", "map"], err=err)
            wait(lambda: fb.exists() and fb.stat().st_size == 800 * 480 * 4 and any(fb.read_bytes()[:4096]), "display")
            time.sleep(0.5)
            if OUT:
                OUT.mkdir(parents=True, exist_ok=True)
                png(fb.read_bytes(), OUT / "mapping.png")
            tap(200, 73, "learn:1")
            wait(lambda: Path("/tmp/zcd-ui-learning").exists(), "learning flag")
            rx(0x1C, list(range(1, 12)))
            for i in range(3):
                press(0x14, 0.12)
                if OUT and i == 1:
                    png(fb.read_bytes(), OUT / "learning-next.png")
            if OUT:
                png(fb.read_bytes(), OUT / "learning-next-done.png")
            tap(200, 266, "learnok")
            wait(mp.exists, "saved mapping")
            tap(600, 117, "learn:10")
            for i in range(3):
                press(0x13, 1.0)
            if OUT:
                png(fb.read_bytes(), OUT / "learning-prev-hold.png")
            seq[0] += 1
            Path("/tmp/zcd-ui-tap.t").write_text(f"{seq[0]} 200 266\n")
            os.replace("/tmp/zcd-ui-tap.t", "/tmp/zcd-ui-tap.q")
            wait(lambda: len(mp.read_text().splitlines()) == 2, "second mapping")
            saved = mp.read_text()
            panel = Path("/tmp/zcd-ui-panel").read_text()
            events = (logs / "mcu-events.log").read_text()
            print(saved, end="")
            assert "role=1 cmd=16 type=0 index=20 host=534 " in saved, saved
            assert "role=10 cmd=16 type=0 index=19 host=533 " in saved, saved
            assert "1c 0 0 0 observed" in panel and "raw=0102030405060708090A0B" in panel, panel
            assert "data=00 00 00 00 00 14 candidate=0x0216" in events, events
            os.set_blocking(master, False)
            try:
                assert not os.read(master, 64), "unexpected transmit"
            except BlockingIOError:
                pass
            if OUT:
                (OUT / "panel.map").write_text(saved)
                (OUT / "panel-events.log").write_text(panel)
        except BaseException:
            for f in (uilog, root / "learn.log", Path("/tmp/zcd-ui-panel"), logs / "mcu-events.log", logs / "mcu-svc.log"):
                if f.exists():
                    print(f"--- {f.name}\n" + f.read_text(errors="replace")[-2000:], file=sys.stderr)
            raise
        finally:
            for p in procs:
                p.kill()
                p.wait()
    print("PACKAGED_LEARNING_OK")


if __name__ == "__main__":
    main()
