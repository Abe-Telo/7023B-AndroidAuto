"""Offline MCU TX allowlist, exact frames, mock UART, and refusals."""
from pathlib import Path
import os
import subprocess
import tempfile
import time
import unittest

ROOT = Path(__file__).resolve().parents[2]
SVC = ROOT / "tools" / "mcu" / "zcd-mcu-svc"
MENU = (ROOT / "tools" / "diag" / "zcd-menu.sh").read_text(encoding="utf-8")
SRC = (ROOT / "tools" / "mcu" / "zcd-mcu-svc.c").read_text(encoding="utf-8")


class McuTx0102(unittest.TestCase):
    def test_source_allowlist(self):
        self.assertIn("0x83", SRC)
        self.assertIn("0x84", SRC)
        self.assertNotIn("tx_cmd != 0x0F", SRC)
        self.assertIn("0x55, 0xAA, 0x01, 0x83, 0x00, 0x7C", SRC)
        self.assertIn("0x55, 0xAA, 0x01, 0x84, 0x00, 0x7B", SRC)
        self.assertIn("only 0x83 and 0x84", SRC)
        self.assertIn("no startup transmit", SRC)
        self.assertIn("TIOCEXCL", SRC)
        self.assertIn("MCU TX listen incoming responses", SRC)
        self.assertNotIn("ZCD_MCU_TX=1", MENU.split("live_stage_begin")[0])

    def test_refuses_without_gate(self):
        with tempfile.TemporaryDirectory() as work:
            result = subprocess.run(
                [str(SVC), "--tx-cmd", "0x83", "--dir", work, "--mock-uart", "--seconds", "1"],
                capture_output=True, text=True)
            self.assertEqual(result.returncode, 3)
            self.assertIn("transmit stays gated", result.stdout + result.stderr)

    def test_refuses_unrelated_commands(self):
        env = os.environ.copy()
        env["ZCD_MCU_TX"] = "1"
        for cmd in ("0x0F", "0x80", "0x82", "0x96", "0x97", "0x98", "0x99",
                    "0x9A", "0x9F", "0xA4", "0xA8", "0xA9", "0xAA", "0xB9", "0xD0", "0xD2"):
            with self.subTest(cmd=cmd):
                with tempfile.TemporaryDirectory() as work:
                    result = subprocess.run(
                        [str(SVC), "--tx-enable", "--tx-cmd", cmd, "--dir", work,
                         "--mock-uart", "--seconds", "1"],
                        env=env, capture_output=True, text=True)
                    self.assertEqual(result.returncode, 3, result.stdout + result.stderr)
                    self.assertFalse((Path(work) / "mcu-mock-tx.bin").exists() and
                                     (Path(work) / "mcu-mock-tx.bin").stat().st_size)

    def test_mock_exact_frames_and_command_file(self):
        env = os.environ.copy()
        env["ZCD_MCU_TX"] = "1"
        with tempfile.TemporaryDirectory() as work:
            proc = subprocess.Popen(
                [str(SVC), "--tx-enable", "--dir", work, "--mock-uart", "--seconds", "8"],
                env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            try:
                time.sleep(0.3)
                Path(work, "mcu-tx.cmd").write_text("0x83\n", encoding="utf-8")
                deadline = time.time() + 8
                while time.time() < deadline and not Path(work, "mcu-tx.result").exists():
                    time.sleep(0.05)
                self.assertEqual(Path(work, "mcu-tx.result").read_text().strip(), "OK 0x83")
                Path(work, "mcu-tx.cmd").write_text("0x84\n", encoding="utf-8")
                deadline = time.time() + 8
                while time.time() < deadline and Path(work, "mcu-tx.result").read_text().strip() != "OK 0x84":
                    time.sleep(0.05)
                self.assertEqual(Path(work, "mcu-tx.result").read_text().strip(), "OK 0x84")
                Path(work, "mcu-tx.cmd").write_text("0x0F\n", encoding="utf-8")
                deadline = time.time() + 8
                while time.time() < deadline and "FAIL" not in Path(work, "mcu-tx.result").read_text():
                    time.sleep(0.05)
            finally:
                proc.terminate()
                out, _ = proc.communicate(timeout=3)
            tx = Path(work, "mcu-mock-tx.bin").read_bytes()
            self.assertEqual(tx, bytes.fromhex("55aa0183007c55aa0184007b"))
            log = Path(work, "mcu-svc.log").read_text(encoding="utf-8")
            self.assertIn("MCU TX attempt", log)
            self.assertIn("MCU TX write complete", log)
            self.assertIn("55 AA 01 83 00 7C", log)
            self.assertIn("55 AA 01 84 00 7B", log)
            self.assertIn("no startup transmit", log)
            self.assertIn("command is not in the authorized mute/unmute set", log)
            self.assertNotIn("55 AA 01 0F", log)


if __name__ == "__main__":
    unittest.main()
