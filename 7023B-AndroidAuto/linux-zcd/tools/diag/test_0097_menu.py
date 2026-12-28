"""Offline tests for 0097 result preservation. No hardware access."""
from pathlib import Path
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
MENU = (HERE / "zcd-menu.sh").read_text()
AUDIO = (HERE / "zcd-audio-func.sh").read_text()


class Menu0097Test(unittest.TestCase):
    def shell(self, script):
        with tempfile.TemporaryDirectory() as work:
            result = subprocess.run(["/bin/sh", "-c", script], cwd=work,
                                    env={"PATH": "/usr/bin:/bin"},
                                    capture_output=True, text=True, timeout=5)
            self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
            return result.stdout

    def test_run_all_preserves_not_heard_and_heard(self):
        functions = MENU[MENU.index("append_history()"):MENU.index("helper_path()")]
        functions += MENU[MENU.index("run_audio()"):MENU.index("rx_count()")]
        self.shell(functions + """
set -e
LOGROOT=. ZCD_AUDIO_SKIP_LISTEN=1
log() { echo "$*"; }
screen() { :; }
helper_path() { echo fake; }
note_log_fail() { :; }
save_result() { echo "diagnostic $2" > "$1-result.txt"; }
for result in PASS FAIL; do
    echo "$result" > audio.hw
    echo PASS > audio.diag
    echo "diagnostic PASS hardware $result" > audio-result.txt
    run_audio
    test "$(cat audio.hw)" = "$result"
    test "$(cat audio.diag)" = PASS
    test "$(cat audio-result.txt)" = "diagnostic PASS hardware $result"
done
""")

    def test_record_pair_does_not_replace_fail_with_unknown(self):
        functions = MENU[MENU.index("append_history()"):MENU.index("helper_path()")]
        self.shell(functions + """
set -e
LOGROOT=.
log() { echo "$*"; }
note_log_fail() { :; }
save_result() { echo "$3" > "$1-result.txt"; }
echo FAIL > audio.hw
echo PASS > audio.diag
record_pair audio PASS UNKNOWN OBSERVE "RUN ALL skipped interactive audio"
test "$(cat audio.hw)" = FAIL
grep -q 'hardware FAIL' audio-result.txt
record_pair audio FAIL UNKNOWN FUNCTIONAL "setup, playback or shutdown failed"
test "$(cat audio.hw)" = UNKNOWN
test "$(cat audio.diag)" = FAIL
""")

    def test_camera_skip_keeps_seen(self):
        self.assertIn("PHYSICAL camera retained", MENU)
        self.assertIn("prior_physical camera", MENU)

    def test_gain_experiment_stays_disabled(self):
        self.assertIn("GAIN experiment disabled", AUDIO)
        self.assertIn("gain-experiment", AUDIO)
        result = subprocess.run(
            ["/bin/sh", str(HERE / "zcd-audio-func.sh"), "gain-experiment"],
            env={"PATH": "/usr/bin:/bin", "ZCD_HOST_TEST": "1",
                 "ZCD_LOGROOT": tempfile.mkdtemp(), "ZCD_GAIN_EXPERIMENT": "1"},
            capture_output=True, text=True, timeout=3)
        self.assertNotEqual(result.returncode, 0)

    def test_menu_starts_pcm_watch_and_first_running(self):
        self.assertIn("zcd-pcm-snap", MENU)
        self.assertIn("ZCD_FIRST_PCM=1", MENU)
        self.assertIn("did not prove accepted frames and drain", MENU)
        self.assertIn("ZCD7106-20261227-0101", MENU)
        self.assertIn("run_audio_routes", MENU)
        self.assertIn("ZCD_PLAY_CAPTURE=1", MENU)


if __name__ == "__main__":
    unittest.main()
