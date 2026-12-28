"""Offline 0102 live-package and mock I2C checks. No hardware I/O."""
from pathlib import Path
import os
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
AUX = ROOT / "tools" / "audio" / "zcd-aux"
MENU = (ROOT / "tools" / "diag" / "zcd-menu.sh").read_text(encoding="utf-8")
LIVE = (ROOT / "overlay" / "etc" / "zcd-live.conf").read_text(encoding="utf-8")
SIM = (ROOT / "overlay" / "etc" / "zcd-live-sim.conf").read_text(encoding="utf-8")


class Live0102(unittest.TestCase):
    def test_configs(self):
        self.assertIn("ZCD_LIVE_PACKAGE=1", LIVE)
        self.assertIn("ZCD_LIVE_PACKAGE=0", SIM)

    def test_menu_live_stages(self):
        self.assertIn("ZCD_BT_SPEAKER_EXECUTE=1", MENU)
        self.assertIn("ZCD_AUX_EXECUTE=1", MENU)
        self.assertIn("ZCD_MCU_TX=1", MENU)
        self.assertIn("plan-bt-factory", MENU)
        self.assertIn("plan-bt-raw", MENU)
        self.assertIn("STAGE 3 FACTORY ROUTE WITH MCU 0x84", MENU)
        self.assertIn("STAGE 4 ALTERNATE ROUTE WITH MCU 0x84", MENU)
        self.assertIn("LIVE HARDWARE OPERATION", MENU)
        self.assertIn("winning configuration preserved", MENU)
        self.assertNotIn("0x0F", MENU[MENU.index("mcu_tx_cmd()"):MENU.index("start_mcu_service()")])
        self.assertIn("PE2 stage DISABLED", MENU)
        self.assertIn("5 STOP", MENU)
        self.assertIn("run_audio", MENU)
        self.assertIn("AUDIO REPEAT from hearing", MENU)

    def test_mock_i2c_factory_and_raw(self):
        env = os.environ.copy()
        env["ZCD_AUX_EXECUTE"] = "1"
        with tempfile.TemporaryDirectory() as work:
            log = Path(work) / "i2c.mock"
            env["ZCD_AUX_MOCK_LOG"] = str(log)
            factory = subprocess.check_output(
                [str(AUX), "plan-bt-factory", "--vol", "20", "--execute"],
                env=env, text=True)
            raw = subprocess.check_output(
                [str(AUX), "plan-bt-raw", "--vol", "20", "--execute"],
                env=env, text=True)
            mute = subprocess.check_output(
                [str(AUX), "plan-mute", "--execute"], env=env, text=True)
            self.assertIn("ack i2c 0x44 cmd 0x54", factory)
            self.assertNotIn("cmd 0x54", raw)
            self.assertIn("ack i2c 0x44 cmd 0x3f", mute)
            cmds = [ln.split()[-1] for ln in factory.splitlines() if ln.startswith("ack ")]
            self.assertEqual(cmds, [
                "0x50", "0x50", "0x80", "0xc0", "0xa0", "0xe0",
                "0x67", "0x77", "0x13", "0x67", "0x77", "0x54",
            ])
            self.assertTrue(log.exists())

    def test_execute_refused_without_env(self):
        env = os.environ.copy()
        env.pop("ZCD_AUX_EXECUTE", None)
        result = subprocess.run(
            [str(AUX), "plan-bt-factory", "--vol", "20", "--execute"],
            env=env, capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)


if __name__ == "__main__":
    unittest.main()
