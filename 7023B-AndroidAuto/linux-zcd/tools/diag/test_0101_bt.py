"""0101 Bluetooth isolation menu checks. Host only."""
from pathlib import Path
import unittest

MENU = Path(__file__).resolve().parent / "zcd-menu.sh"


class Bt0101(unittest.TestCase):
    def setUp(self):
        self.menu = MENU.read_text(encoding="utf-8")

    def test_windows_and_gates(self):
        self.assertIn("MENU BLUETOOTH START", self.menu)
        self.assertIn("bt_prepare_route", self.menu)
        self.assertIn("plan-bt-factory --vol 20", self.menu)
        self.assertIn("BT ROUTE live restore remains gated", self.menu)
        self.assertIn("MCU 0x84 stage DISABLED", self.menu)
        self.assertIn("PE2 stage DISABLED", self.menu)
        self.assertIn('ask_heard "BLUETOOTH MUSIC"', self.menu)
        self.assertIn("BT REPEAT music listen", self.menu)
        self.assertIn("PLAY tap is not cabin proof", self.menu)
        self.assertNotIn("plan-bt --vol 20 --execute", self.menu)
        self.assertNotIn("ZCD_BT_SPEAKER_EXECUTE=1", self.menu)
        self.assertIn("bt_route_live_ok", self.menu)
        self.assertNotIn("tail -n 5", self.menu)
        self.assertNotIn("uniq -c", self.menu)
        self.assertIn("5 STOP", self.menu)

    def test_longer_listen(self):
        self.assertIn("45", self.menu[self.menu.index("run_bt()"):])
        self.assertIn("0101 observe", self.menu)

    def test_mute_log(self):
        self.assertIn("AUX intended-state MUTE speakers-max", self.menu)
        self.assertIn("protective mute remains", self.menu)


if __name__ == "__main__":
    unittest.main()
