"""Offline MCU frame fixtures. Builds bytes and refuses transmit selection."""
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]
MENU = (ROOT / "tools" / "diag" / "zcd-menu.sh").read_text(encoding="utf-8")
SVC = (ROOT / "tools" / "mcu" / "zcd-mcu-svc.c").read_text(encoding="utf-8")
FRAME = ROOT / "tools" / "mcu" / "test_zcd_mcu_frame"


def checksum(payload_and_cmd):
    return ((~sum(payload_and_cmd)) + 1) & 0xFF


class McuGate0101(unittest.TestCase):
    def test_factory_frames(self):
        mute = bytes([0x55, 0xAA, 0x01, 0x83, 0x00, checksum([0x01, 0x83, 0x00])])
        unmute = bytes([0x55, 0xAA, 0x01, 0x84, 0x00, checksum([0x01, 0x84, 0x00])])
        self.assertEqual(mute.hex(), "55aa0183007c")
        self.assertEqual(unmute.hex(), "55aa0184007b")
        self.assertNotEqual(mute, unmute)

    def test_menu_cannot_select_tx(self):
        self.assertIn("mcu_tx_cmd()", MENU)
        self.assertIn("--tx-enable", MENU)
        self.assertIn("is not 0x83 or 0x84", MENU)
        self.assertIn("no Bluetooth UART bytes transmitted", MENU)
        self.assertNotIn("0x0F", MENU[MENU.index("mcu_tx_cmd()"):MENU.index("start_mcu_service()")])

    def test_service_requires_both_gates(self):
        self.assertIn("ZCD_MCU_TX", SVC)
        self.assertIn("MCU TX refused; transmit stays gated", SVC)

    def test_listen_helper_refuses_transmit(self):
        listen = ROOT / "tools" / "mcu" / "zcd-uart-listen"
        if listen.exists():
            result = subprocess.run([str(listen), "--transmit"],
                                    capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)


if __name__ == "__main__":
    unittest.main()
