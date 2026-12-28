"""Offline 0101 Aux and branding checks."""
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]
AUX = ROOT / "tools" / "audio" / "zcd-aux"
MENU = ROOT / "tools" / "diag" / "zcd-menu.sh"
BRAND = ROOT / "tools" / "diag" / "zcd-branding.sh"


class Offline0101(unittest.TestCase):
    def test_plan_bt_bytes(self):
        out = subprocess.check_output([str(AUX), "plan-bt", "--vol", "20"], text=True)
        cmds = [ln.split()[-1] for ln in out.splitlines() if "cmd 0x" in ln]
        self.assertEqual(cmds, [
            "0x50", "0x50", "0x80", "0xc0", "0xa0", "0xe0",
            "0x67", "0x77", "0x13", "0x67", "0x77",
        ])
        self.assertIn("dry-run", out)

    def test_modifier_not_in_plan_bt(self):
        out = subprocess.check_output(
            [str(AUX), "plan-mod", "--src", "0x50", "--loudness", "0"], text=True)
        self.assertIn("cmd 0x54", out)
        plan = subprocess.check_output([str(AUX), "plan-bt", "--vol", "20"], text=True)
        self.assertNotIn("cmd 0x54", plan)
        factory = subprocess.check_output(
            [str(AUX), "plan-bt-factory", "--vol", "20"], text=True)
        self.assertIn("cmd 0x54", factory)
        self.assertIn("dry-run", factory)

    def test_mute_plan(self):
        out = subprocess.check_output([str(AUX), "plan-mute"], text=True)
        cmds = [ln.split()[-1] for ln in out.splitlines() if "cmd 0x" in ln]
        self.assertEqual(cmds, ["0x3f", "0x9f", "0xbf", "0xdf", "0xff"])

    def test_menu_does_not_execute_aux(self):
        text = MENU.read_text(encoding="utf-8")
        self.assertIn("no I2C bytes sent", text)
        self.assertIn("bt_route_live_ok", text)
        self.assertNotIn("--execute", text[text.index("bt_prepare_route"):text.index("bt_ask")])
        self.assertIn("ZCD_BT_SPEAKER_EXECUTE", text)
        self.assertNotIn("ZCD_BT_SPEAKER_EXECUTE=1", text)

    def test_branding_generic_default(self):
        out = subprocess.check_output(["sh", str(BRAND)], text=True)
        self.assertIn("brand=generic", out)


if __name__ == "__main__":
    unittest.main()
