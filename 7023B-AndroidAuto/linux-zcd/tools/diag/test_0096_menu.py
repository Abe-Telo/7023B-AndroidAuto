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
        functions = AUDIO[AUDIO.index("codec_get()"):AUDIO.index('case "${1:-}"')]
        for failed in ("aux", "codec", "readback", "none"):
            log = self.shell("failed=" + failed + "\n" + functions + """
HOST=0 VOL_START=20 DAC_HOLD=20 VOLFILE=vol MUTEFILE=mute INITFILE=init TONE=tone CMDLOG=cmd
touch tone
log() { echo "$*"; }
aux_run() { echo "$*"; [ "$failed" != aux ]; }
codec_set() { echo "$*"; [ "$failed" != codec ]; }
codec_get() { echo host; }
reg_read() { echo host; }
pe2_observe() { echo "PE2 $1 observe-only"; }
find_bin() { echo fake_register; }
fake_register() { if [ "$failed" = readback ]; then echo 0; else echo 0xCC068614; fi; }
if start_playback; then echo prepared; else echo failed; fi
""")
            if failed == "none":
                self.assertIn("prepared", log)
                self.assertIn("plan-vol --vol 20", log)
                self.assertIn("DAC Playback Volume 20", log)
                self.assertIn("REGISTER before-playback", log)
            else:
                self.assertIn("failed", log)
                self.assertNotIn("plan-vol", log)

    def test_live_volume_does_not_drive_dac(self):
        functions = AUDIO[AUDIO.index("codec_get()"):AUDIO.index('case "${1:-}"')]
        log = self.shell(functions + """
HOST=1 VOL_START=20 DAC_HOLD=20 VOLFILE=vol MUTEFILE=mute INITFILE=init TONE=tone CMDLOG=cmd
touch tone
log() { echo "$*"; }
aux_run() { echo "$*"; }
codec_set() { echo "$*"; }
codec_get() { echo host; }
reg_read() { echo host; }
pe2_observe() { echo "PE2 $1 observe-only"; }
start_playback
echo 21 > vol
echo 0 > mute
apply_live_volume
""")
        self.assertIn("Headphone Playback Volume 21", log)
        self.assertIn("plan-vol-only --vol 21", log)
        self.assertNotIn("DAC Playback Volume 21", log)
        self.assertIn("dac_hold=20", log)

    def freshness(self, body):
        functions = MENU[MENU.index("rx_count()"):MENU.index("bt_window()")]
        return self.shell(functions + "\nset -e\nLOGROOT=.\nlog() { echo \"$*\"; }\n" + body)

    def test_window_requires_fresh_reports(self):
        self.freshness("""
echo $$ > mcu-svc.pid
echo raw > mcu-svc-rx.bin
echo 'MCU RX cmd=0x12' > mcu-svc.log
rx_mark play
if rx_check play; then exit 1; fi
echo more >> mcu-svc-rx.bin
echo 'MCU RX bad checksum cmd=0x12' >> mcu-svc.log
if rx_check play; then exit 2; fi
echo 'MCU RX time=1970-01-01 00:00:01 cmd=0x12 name=clock' >> mcu-svc.log
rx_check play
rx_mark bt
echo 'MCU RX time=unknown cmd=0x13 name=keys' >> mcu-svc.log
if rx_check bt; then exit 3; fi
echo raw >> mcu-svc-rx.bin
rx_check bt
rx_mark old
echo raw >> mcu-svc-rx.bin
echo 'MCU RX cmd=0x12' >> mcu-svc.log
rx_check old
""")

    def test_empty_and_missing_logs(self):
        self.freshness("""
echo $$ > mcu-svc.pid
echo raw > mcu-svc-rx.bin
: > mcu-svc.log
rx_mark empty
echo more >> mcu-svc-rx.bin
if rx_check empty; then exit 1; fi
rm -f mcu-svc.log
rx_mark missing
echo more >> mcu-svc-rx.bin
if rx_check missing; then exit 2; fi
""")

    def test_stopped_service_fails(self):
        self.freshness("""
echo 999999 > mcu-svc.pid
echo raw > mcu-svc-rx.bin
echo 'MCU RX time=2026-12-26 21:48:10 cmd=0x12 name=clock' > mcu-svc.log
rx_mark stop
echo more >> mcu-svc-rx.bin
echo 'MCU RX time=2026-12-26 21:48:11 cmd=0x12 name=clock' >> mcu-svc.log
if rx_check stop; then exit 1; fi
""")

    def test_timestamped_replay_counts_thirty_three(self):
        functions = MENU[MENU.index("rx_count()"):MENU.index("bt_window()")]
        capture = HERE.parents[1] / "output/card-read/extract-0095-return/ZCD7106-20261225-0095/mcu-ttyS2-460800.bin"
        service = HERE.parent / "mcu" / "zcd-mcu-svc"
        self.assertTrue(capture.is_file(), capture)
        self.assertTrue(service.is_file(), service)
        with tempfile.TemporaryDirectory() as work:
            result = subprocess.run([str(service), "--file", str(capture)],
                                    capture_output=True, text=True, timeout=5)
            self.assertEqual(result.returncode, 0, result.stderr)
            Path(work, "mcu-svc.log").write_text(result.stdout)
            count = subprocess.run(
                ["/bin/sh", "-c", functions + "\nLOGROOT=.\nrx_count\n"],
                cwd=work, capture_output=True, text=True, timeout=5)
            self.assertEqual(count.returncode, 0, count.stderr)
            self.assertEqual(count.stdout.strip(), "33")
            old = subprocess.run(
                ["grep", "-c", "^MCU RX cmd=", str(Path(work, "mcu-svc.log"))],
                capture_output=True, text=True)
            self.assertEqual(old.stdout.strip(), "0")


    def test_failed_player_never_marks_cabin(self):
        functions = MENU[MENU.index("live_package()"):MENU.index("stop_mcu_service()")]
        functions += MENU[MENU.index("run_audio()"):MENU.index("rx_mark()")]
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
echo 'echo "$*" >> calls; [ "$1" != play ]' > fake
if run_audio; then exit 1; fi
cat calls
""")
        self.assertIn("audio FAIL UNKNOWN", result)
        self.assertIn("prepare", result)
        self.assertIn("play", result)
        self.assertIn("snapshot", result)
        self.assertIn("stop", result)

    def test_pe2_logging_is_observe_only(self):
        self.assertIn("pe2_observe()", AUDIO)
        self.assertIn("devmem 0x01C20890 32", AUDIO)
        self.assertIn("devmem 0x01C208AC 32", AUDIO)
        self.assertIn("devmem 0x01C208A0 32", AUDIO)
        self.assertIn("registers_written=0", AUDIO)
        self.assertNotIn("devmem 0x01C20890 32 ", AUDIO)
        self.assertNotIn("devmem 0x01C208AC 32 ", AUDIO)
        self.assertNotIn("devmem 0x01C208A0 32 ", AUDIO)
        self.assertIn("PE2 observe-only", AUDIO)
        functions = AUDIO[AUDIO.index("codec_get()"):AUDIO.index('case "${1:-}"')]
        log = self.shell(functions + """
HOST=1 VOL_START=20 DAC_HOLD=20 VOLFILE=vol MUTEFILE=mute INITFILE=init TONE=tone CMDLOG=cmd
touch tone
log() { echo "$*"; }
aux_run() { echo "$*"; }
codec_set() { echo "$*"; }
codec_get() { echo host; }
reg_read() { echo host; }
start_playback
""")
        self.assertIn("PE2 before-prepare observe-only", log)
        self.assertIn("PE2 before-playback observe-only", log)
        self.assertIn("PE2 during-playback observe-only", log)
        self.assertIn("registers_written=0", log)


if __name__ == "__main__":
    unittest.main()
