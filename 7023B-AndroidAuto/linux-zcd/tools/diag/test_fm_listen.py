"""Host fixtures only. No tuner, GPIO, bus or SD access."""
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
FM = (ROOT / "overlay/usr/bin/zcd-fm-test.sh").read_text()
MENU = (ROOT / "tools/diag/zcd-menu.sh").read_text()


class ListenTest(unittest.TestCase):
    def shell(self, program):
        with tempfile.TemporaryDirectory() as tmp:
            run = subprocess.run(["/bin/sh", "-c", program], cwd=tmp, env={
                "PATH": "/usr/bin:/bin", "ZCD_LOGROOT": tmp, "ZCD_HOST_TEST": "1",
                "ZCD_FM_BIN": "/bin/true", "ZCD_AUX_BIN": "/bin/true",
            }, timeout=5, capture_output=True, text=True)
            self.assertEqual(run.returncode, 0, run.stderr + run.stdout)
            return run.stdout

    def test_no_gain_only_listen_after_standby(self):
        self.assertEqual(FM, (ROOT / "diag-fat/zcd-fm-test.sh").read_text())
        out = self.shell(FM)
        self.assertEqual(out.count("FM listen start"), 1)
        self.assertIn("host-test FM listen gain 3", out)
        self.assertIn("restore mute done", out)
        self.assertNotIn("FM listen start", out.split("restore mute done", 1)[1])

    def test_poll_ignores_old_lock_and_failed_status(self):
        self.shell(FM[FM.index("poll_reception()"):FM.index("phase1_standard()")] + """
CMDLOG=history
log() { echo "$*" >> history; }
sleep() { :; }
find_fm() { echo mock_status; }
mock_status() { echo "$response"; return "$rc"; }
response="fm reception established rssi=101 stereo=1"
rc=0
poll_reception phase1 || exit 1
rc=1
if poll_reception phase2; then exit 2; fi
rc=0
response="fm reception not established"
if poll_reception phase2; then exit 3; fi
""")

    def test_menu_rejects_old_pass_on_failure(self):
        out = self.shell(MENU[MENU.index("run_fm()"):MENU.index("ask_heard()")] + """
ZCD_HOST_TEST=0
LOGROOT=. LOG=menu.log
echo 'fm reception established' > menu.log
echo 'FM reception established on WLTW 106.7 phase1' > fm-commands.log
echo 'exit 1' > fake.sh
helper_path() { if [ "$1" = zcd-fm-test.sh ]; then echo ./fake.sh; fi; }
screen() { :; }
log() { :; }
record_pair() { echo "$*"; }
live_stage_begin() { :; }
live_stage_end() { :; }
mcu_tx_cmd() { :; }
ask_heard() { echo skip; }
if run_fm; then exit 1; fi
""")
        self.assertIn("fm FAIL UNKNOWN", out)


if __name__ == "__main__":
    unittest.main()

