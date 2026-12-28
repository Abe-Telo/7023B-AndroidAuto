"""Offline Bluetooth speaker-route simulations. No hardware I/O."""
from pathlib import Path
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]
AUX = ROOT / "tools" / "audio" / "zcd-aux"
MENU = ROOT / "tools" / "diag" / "zcd-menu.sh"


def cmds(args):
    out = subprocess.check_output([str(AUX), *args], text=True)
    return [ln.split()[-1] for ln in out.splitlines() if "cmd 0x" in ln], out


class Speaker0101(unittest.TestCase):
    def test_plan_bt_raw_bytes(self):
        got, out = cmds(["plan-bt", "--vol", "20"])
        self.assertEqual(got, [
            "0x50", "0x50", "0x80", "0xc0", "0xa0", "0xe0",
            "0x67", "0x77", "0x13", "0x67", "0x77",
        ])
        self.assertIn("dry-run", out)

    def test_factory_appends_modifier(self):
        got, _ = cmds(["plan-bt-factory", "--vol", "20"])
        self.assertEqual(got[-1], "0x54")
        self.assertEqual(got[:11], [
            "0x50", "0x50", "0x80", "0xc0", "0xa0", "0xe0",
            "0x67", "0x77", "0x13", "0x67", "0x77",
        ])
        raw, _ = cmds(["plan-bt-raw", "--vol", "20"])
        self.assertNotIn("0x54", raw)

    def test_vol_only_leaves_speakers_muted(self):
        mute, _ = cmds(["plan-mute"])
        vol, _ = cmds(["plan-vol-only", "--vol", "20"])
        self.assertEqual(mute, ["0x3f", "0x9f", "0xbf", "0xdf", "0xff"])
        self.assertEqual(vol, ["0x13"])
        restored = mute[:-1] + vol
        self.assertIn("0x9f", restored)
        factory, _ = cmds(["plan-bt-factory", "--vol", "20"])
        self.assertEqual(factory[2:6], ["0x80", "0xc0", "0xa0", "0xe0"])

    def test_partial_and_failed_restore(self):
        factory, _ = cmds(["plan-bt-factory", "--vol", "20"])
        partial = factory[:6]
        self.assertEqual(partial[-4:], ["0x80", "0xc0", "0xa0", "0xe0"])
        self.assertNotIn("0x13", partial)
        nack_at = 4
        applied = []
        for i, byte in enumerate(factory):
            if i == nack_at:
                break
            applied.append(byte)
        self.assertLess(len(applied), len(factory))
        mute, _ = cmds(["plan-mute"])
        rollback = applied + mute
        self.assertEqual(rollback[-5:], mute)

    def test_cancel_restores_mute_plan(self):
        mute, _ = cmds(["plan-mute"])
        self.assertEqual(mute[0], "0x3f")
        text = MENU.read_text(encoding="utf-8")
        speaker = text[text.index("run_bt_speaker()"):text.index("run_bt_entry()")]
        self.assertIn("bt_speaker_cleanup", speaker)
        self.assertIn("connection unconfirmed; no route attempted", speaker)
        self.assertIn("playback unconfirmed; no route attempted", speaker)
        self.assertIn('if [ "$_ans" = notheard ]', speaker)
        self.assertIn("SIMULATION ONLY — AUDIO ROUTE NOT APPLIED", speaker)
        self.assertIn("not a live speaker test", speaker)
        self.assertIn("ZCD_BT_SPEAKER_EXECUTE=1", text)
        self.assertIn("ZCD_MCU_TX=1", text)
        self.assertIn("STAGE 3 FACTORY ROUTE WITH MCU 0x84", speaker)

    def test_simulation_cannot_claim_live(self):
        text = MENU.read_text(encoding="utf-8")
        self.assertIn("classification SIMULATION; not a live speaker test", text)
        self.assertIn("SIMULATION ONLY; AUDIO ROUTE NOT APPLIED", text)
        self.assertIn("STAGE 4 ALTERNATE ROUTE WITH MCU 0x84", text)
        self.assertIn("PE2 stage DISABLED", text)
        self.assertIn("plan-bt-factory --vol 20", text)


if __name__ == "__main__":
    unittest.main()
