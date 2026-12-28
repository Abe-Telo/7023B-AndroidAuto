"""0101 Bluetooth speaker-test menu checks. Host only."""
from pathlib import Path
import os
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
MENU = HERE / "zcd-menu.sh"
FB = HERE / "zcd-fb-menu"


class SpeakerMenu0101(unittest.TestCase):
    def setUp(self):
        self.menu = MENU.read_text(encoding="utf-8")

    def test_guided_strings(self):
        self.assertIn("MENU BLUETOOTH SPEAKER TEST START", self.menu)
        self.assertIn("CONNECT YOUR PHONE TO CAR-KIT", self.menu)
        self.assertIn("START MUSIC ON YOUR PHONE", self.menu)
        self.assertIn("DO YOU HEAR MUSIC THROUGH THE CAR SPEAKERS?", self.menu)
        self.assertIn("SIMULATION ONLY — AUDIO ROUTE NOT APPLIED", self.menu)
        self.assertIn("bluetooth-speaker-answers.txt", self.menu)
        self.assertIn("STEP 7 RESTORE AND SAVE", self.menu)
        self.assertIn("run_bt()", self.menu)
        self.assertIn("run_bt_speaker()", self.menu)
        self.assertNotIn("ZCD_MCU_TX=1", self.menu)

    def test_observer_kept(self):
        self.assertIn("MENU BLUETOOTH START", self.menu)
        self.assertIn("0101 observe", self.menu)

    def test_graphical_hits(self):
        if not FB.exists():
            self.skipTest("host fb-menu not built")
        def hit(mode, x, y):
            return subprocess.check_output([str(FB), mode, str(x), str(y)], text=True).strip()
        self.assertEqual(hit("--hit-connect", 200, 140), "connected")
        self.assertEqual(hit("--hit-connect", 600, 140), "retry")
        self.assertEqual(hit("--hit-connect", 200, 250), "skip")
        self.assertEqual(hit("--hit-connect", 600, 250), "stop")
        self.assertEqual(hit("--hit-playask", 200, 140), "playing")
        self.assertEqual(hit("--hit-btheard", 200, 130), "heard")
        self.assertEqual(hit("--hit-btheard", 600, 130), "notheard")
        self.assertEqual(hit("--hit-btheard", 200, 250), "repeat")
        self.assertEqual(hit("--hit-btheard", 600, 250), "skip")
        self.assertEqual(hit("--hit-btheard", 400, 390), "stop")
        self.assertEqual(hit("--hit-btchoice", 200, 280), "speaker")
        self.assertEqual(hit("--hit-btchoice", 600, 280), "observe")
        self.assertEqual(hit("--hit-heard", 200, 220), "heard")

    def test_host_speaker_preserves_answers(self):
        with tempfile.TemporaryDirectory() as work:
            env = os.environ.copy()
            env.update({
                "ZCD_HOST_TEST": "1",
                "ZCD_BT_SPEAKER_TEST": "1",
                "ZCD_LOGROOT": work,
                "ZCD_BOOTMNT": work,
                "PATH": "/usr/bin:/bin",
            })
            script = f"""
set -e
. /dev/null
LOGROOT={work}
# Source only the speaker helpers by running named bt.
ZCD_MENU_ACTIONS='start back' /bin/sh {MENU} >/dev/null
"""
            # Full menu host path starts at calibration; invoke the function instead.
            body = MENU.read_text(encoding="utf-8")
            start = body.index("bt_aux_helper()")
            end = body.index("run_mcu()")
            helpers = body[start:end]
            prelude = """
LOGROOT=$ZCD_LOGROOT
LOG=$LOGROOT/menu.log
ERRDST=/dev/null
BOOTMNT=$ZCD_BOOTMNT
REV=host
log() { echo "$*" >> "$LOG"; }
screen() { :; }
helper_path() { echo ""; }
fb_helper() { echo ""; }
fb_ready() { return 1; }
fb_draw() { return 0; }
record_pair() { echo "$1 $2 $3 $4 $5" >> "$LOGROOT/pair.txt"; }
bt_window() { log "BT WINDOW $1"; return 0; }
bt_classify_mcu() { log "MCU classify"; }
bt_last_aux() { log "AUX last-ack none"; }
"""
            Path(work, "menu.log").write_text("", encoding="utf-8")
            result = subprocess.run(["/bin/sh", "-c", prelude + helpers + "\nrun_bt_speaker\n"],
                                    env=env, capture_output=True, text=True)
            self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
            answers = Path(work, "bluetooth-speaker-answers.txt").read_text(encoding="utf-8")
            self.assertIn("connect connected", answers)
            self.assertIn("play playing", answers)
            self.assertIn("factory notheard", answers)
            pair = Path(work, "pair.txt").read_text(encoding="utf-8")
            self.assertIn("SIMULATION ONLY", pair)
            self.assertNotIn("LIVE AUX ROUTE applied", pair)
            log = Path(work, "menu.log").read_text(encoding="utf-8")
            self.assertIn("SIMULATION ONLY — AUDIO ROUTE NOT APPLIED", log)
            self.assertNotIn("BT SPEAKER live route applied", log)


if __name__ == "__main__":
    unittest.main()
