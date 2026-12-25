"""Offline tests for the 0096 menu. All hardware helpers are replaced."""
from pathlib import Path
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
MENU = (HERE / "zcd-menu.sh").read_text()
AUDIO = (HERE / "zcd-audio-func.sh").read_text()


class MenuTest(unittest.TestCase):
    def shell(self, script):
        with tempfile.TemporaryDirectory() as work:
            result = subprocess.run(["/bin/sh", "-c", script], cwd=work,
                                    env={"PATH": "/usr/bin:/bin"},
                                    capture_output=True, text=True, timeout=5)
            self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
            return result.stdout

    def test_audio_failures(self):
        # Use only shell functions, never the helper lookup or actual player.
        functions = AUDIO[AUDIO.index("protective_mute()"):AUDIO.index('case "${1:-}"')]
        for failed in ("aux", "codec", "readback", "none"):
            log = self.shell("failed=" + failed + "\n" + functions + """
HOST=0 VOL_START=20 VOLFILE=vol MUTEFILE=mute TONE=tone CMDLOG=cmd
touch tone
log() { echo "$*"; }
aux_run() { echo "$*"; [ "$failed" != aux ]; }
codec_set() { echo "$*"; [ "$failed" != codec ]; }
find_bin() { echo fake_register; }
fake_register() { if [ "$failed" = readback ]; then echo 0; else echo 0xCC068614; fi; }
if start_playback; then echo prepared; else echo failed; fi
""")
            if failed == "none":
                self.assertIn("prepared", log)
                self.assertIn("plan-vol --vol 20", log)
            else:
                self.assertIn("failed", log)
                self.assertNotIn("plan-vol", log)

    def test_window_requires_fresh_reports(self):
        functions = MENU[MENU.index("rx_mark()"):MENU.index("bt_window()")]
        self.shell(functions + """
set -e
LOGROOT=.
log() { echo "$*"; }
echo $$ > mcu-svc.pid
echo raw > mcu-svc-rx.bin
echo 'MCU RX cmd=0x12' > mcu-svc.log
rx_mark play
if rx_check play; then exit 1; fi
echo more >> mcu-svc-rx.bin
if rx_check play; then exit 2; fi
echo 'MCU RX cmd=0x12' >> mcu-svc.log
rx_check play
""")

    def test_failed_player_never_marks_cabin(self):
        functions = MENU[MENU.index("run_audio()"):MENU.index("rx_mark()")]
        result = self.shell(functions + """
LOGROOT=. LOG=log REV=test
log() { echo "$*"; }
screen() { :; }
start_mcu_service() { :; }
write_audio_vol() { echo "$1" > audio.vol; }
record_pair() { echo "$*"; }
ask_heard() { echo heard; }
fb_helper() { :; }
fb_ready() { return 1; }
helper_path() { if [ "$1" = zcd-audio-func.sh ]; then echo ./fake; fi; }
echo 'echo "$1" >> calls; [ "$1" != play ]' > fake
if run_audio; then exit 1; fi
cat calls
""")
        self.assertIn("audio FAIL UNKNOWN", result)
        self.assertIn("prepare\nplay\nstop", result)


if __name__ == "__main__":
    unittest.main()
