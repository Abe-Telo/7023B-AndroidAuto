"""Offline regression tests. No serial devices, firmware, or live logs."""
from pathlib import Path
import os
import pty
import termios
import time
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent


def find_capture():
    candidates = (
        HERE / "../../logs/0095-return/mcu-ttyS2-460800.bin",
        HERE / "../../output/card-read/extract-0095-return/ZCD7106-20261225-0095/mcu-ttyS2-460800.bin",
    )
    for path in candidates:
        if path.is_file():
            return path
    raise FileNotFoundError("0095 UART2 460800 capture is missing")


CAPTURE = find_capture()


def report(command, *payload):
    body = bytes([len(payload), command, *payload])
    return b"\x55\xaa" + body + bytes([-sum(body) % 256])


class Replay(unittest.TestCase):
    def test_short_session_shutdown(self):
        # Only a private pseudo-terminal and the saved radio RX fixture.
        master, slave = pty.openpty()
        self.addCleanup(os.close, master)
        self.addCleanup(os.close, slave)
        with tempfile.TemporaryDirectory() as directory:
            raw = Path(directory) / "mcu-svc-rx.bin"
            with subprocess.Popen([HERE / "zcd-mcu-svc", "--device",
                                   os.ttyname(slave), "--dir", directory],
                                  stdout=subprocess.DEVNULL) as service:
                try:
                    deadline = time.monotonic() + 3
                    while termios.tcgetattr(slave)[4] != termios.B460800:
                        self.assertLess(time.monotonic(), deadline)
                        time.sleep(0.01)
                    data = CAPTURE.read_bytes()
                    os.write(master, data)
                    while raw.stat().st_size < len(data):
                        self.assertLess(time.monotonic(), deadline)
                        time.sleep(0.01)
                finally:
                    service.terminate()
            self.assertEqual(raw.read_bytes(), data)
            self.assertIn("frames=33 checksum_ok=33", self.replay(data))

    def replay(self, data, expected=0):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "mcu-svc-rx.bin"
            path.write_bytes(data)
            result = subprocess.run([HERE / "zcd-mcu-svc", "--file", path,
                                     "--dir", directory], capture_output=True, text=True)
            self.assertEqual(result.returncode, expected, result.stderr)
            self.assertEqual(path.read_bytes(), data)
            self.assertEqual(list(path.parent.iterdir()), [path])
            return result.stdout

    def test_radio(self):
        data = CAPTURE.read_bytes()
        self.assertEqual(len(data), 429)
        log = self.replay(data)
        self.assertIn("frames=33 checksum_ok=33 clock=33 keys=0 source_reports=0", log)
        self.assertIn("2020-01-04 00:50:50", log)
        self.assertIn("2020-01-04 00:51:00", log)

    def test_receive_cadence(self):
        # The aborted attempt reused the same label. Only the last window
        # corresponds to the saved binary and its monotonic stamp file.
        menu = CAPTURE.with_name("menu.log").read_text(errors="replace")
        lines = menu.rsplit(" mcu-ttyS2-460800 bytes=0 clock=monotonic", 1)[1].splitlines()
        times = [int(line.split()[0].replace(".", "")) for line in lines
                 if " mcu-ttyS2-460800 bytes=13 clock=monotonic" in line]
        self.assertEqual(len(times), 33)
        gaps = [b - a for a, b in zip(times, times[1:])]
        self.assertEqual((min(gaps), max(gaps), sum(gaps)), (285, 314, 9619))

    def test_boundaries(self):
        frame = report(0x15, *range(255))
        for split in (1, 2, 3, 4, 129, 259):
            log = self.replay(bytes(8192 - split) + frame + CAPTURE.read_bytes())
            self.assertIn("frames=34 checksum_ok=34 clock=33", log)

    def test_source_and_mode(self):
        damaged = report(0x14, 9, 9)[:-1] + b"\x00"
        log = self.replay(report(0x15, 0) + report(0x14, 3, 1) + damaged +
                          report(0x14, 4) + report(0x14, 3, 2) + report(0x14, 4, 2) +
                          report(0x14, 4, 2) + report(0x14, 1, 0) + report(0x19, 1))
        self.assertIn("status_ioctl=10 len=1 source=-1 mode=-1", log)
        self.assertIn("status_ioctl=11 len=1 source=1 mode=0", log)
        self.assertEqual([s.split("change=")[1].split()[0] for s in log.splitlines()
                          if s.startswith("MCU SOURCE ")],
                         ["initial", "mode", "source", "repeat", "both"])
        self.assertIn("source=3 mode=1 change=initial app_state=2", log)
        self.assertIn("source=3 mode=2 change=mode app_state=2", log)
        self.assertIn("source=4 mode=2 change=source app_state=unresolved", log)
        self.assertIn("source=1 mode=0 change=both app_state=0", log)
        self.assertIn("bad checksum", log)
        self.assertIn("source_reports=5", log)
        self.assertIn("MCU BT bt_state=3 call_state=1", log)
        self.assertIn("bad checksum", log)

    def test_truncated(self):
        self.assertIn("frames=0", self.replay(report(0x14, 3, 1)[:-1], 1))


if __name__ == "__main__":
    unittest.main()
