"""Host tests for bounded 0096 playback readiness. No hardware access."""
from pathlib import Path
import os
import stat
import subprocess
import tempfile
import time
import unittest

HERE = Path(__file__).resolve().parent
AUDIO = HERE / "zcd-audio-func.sh"
MENU = (HERE / "zcd-menu.sh").read_text()
FUNC = AUDIO.read_text()


def write_status(path, state, hw=None):
    path.parent.mkdir(parents=True, exist_ok=True)
    if state == "closed":
        path.write_text("closed\n")
        return
    lines = [f"state: {state}\n"]
    if hw is not None:
        lines.append(f"hw_ptr      : {hw}\n")
    path.write_text("".join(lines))


class PlaybackReadyTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.asound = self.root / "asound"
        self.status = self.asound / "card0" / "pcm0p" / "sub0" / "status"
        self.logroot = self.root / "log"
        self.logroot.mkdir()
        self.env = os.environ.copy()
        self.env.update({
            "PATH": "/usr/bin:/bin",
            "ZCD_HOST_TEST": "0",
            "ZCD_LOGROOT": str(self.logroot),
            "ZCD_ASOUND_ROOT": str(self.asound),
            "ZCD_PLAY_READY_MS": "400",
            "ZCD_AUDIO_REV": "test",
        })

    def tearDown(self):
        self.tmp.cleanup()

    def run_helper(self, *args, timeout=3):
        return subprocess.run(
            ["/bin/sh", str(AUDIO), *args],
            env=self.env,
            capture_output=True,
            text=True,
            timeout=timeout,
        )

    def log_text(self):
        cmd = self.logroot / "audio-commands.log"
        menu = self.logroot / "menu.log"
        text = ""
        if cmd.exists():
            text += cmd.read_text()
        if menu.exists():
            text += menu.read_text()
        return text

    def start_player(self, seconds=2):
        proc = subprocess.Popen(["sleep", str(seconds)])
        self.env["ZCD_PLAYER_PID"] = str(proc.pid)
        return proc

    def test_delayed_pcm_startup_then_running(self):
        write_status(self.status, "PREPARED", 0)
        player = self.start_player()
        try:
            def later():
                time.sleep(0.15)
                hw = 10
                while player.poll() is None and hw < 400:
                    write_status(self.status, "RUNNING", hw)
                    hw += 16
                    time.sleep(0.05)
            import threading
            thread = threading.Thread(target=later)
            thread.start()
            result = self.run_helper("wait-ready", str(player.pid))
            thread.join()
            log = self.log_text()
            self.assertEqual(result.returncode, 0, log + result.stderr)
            self.assertIn("classification=ACTIVE", log)
            self.assertIn("state=RUNNING", log)
            self.assertIn("hw_ptr=", log)
        finally:
            player.kill()
            player.wait()

    def test_successful_running_and_advancing_hw_ptr(self):
        write_status(self.status, "RUNNING", 8)
        player = self.start_player()
        try:
            def advance():
                hw = 8
                while player.poll() is None and hw < 400:
                    hw += 16
                    write_status(self.status, "RUNNING", hw)
                    time.sleep(0.05)
            import threading
            thread = threading.Thread(target=advance)
            thread.start()
            result = self.run_helper("wait-ready", str(player.pid))
            thread.join()
            log = self.log_text()
            self.assertEqual(result.returncode, 0, log + result.stderr)
            self.assertIn("classification=ACTIVE", log)
            self.assertIn("hw_ptr=", log)
            self.assertIn("->", log)
        finally:
            player.kill()
            player.wait()

    def test_player_startup_failure(self):
        write_status(self.status, "closed")
        result = self.run_helper("wait-ready", "999999")
        log = self.log_text()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("classification=FAILED", log)
        self.assertNotIn("classification=ACTIVE", log)

    def test_premature_player_exit(self):
        write_status(self.status, "RUNNING", 4)
        player = subprocess.Popen(["sleep", "0.05"])
        self.env["ZCD_PLAYER_PID"] = str(player.pid)
        player.wait()
        result = self.run_helper("wait-ready", str(player.pid))
        log = self.log_text()
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("player=exited", log)
        self.assertIn("classification=FAILED", log)
        self.assertNotIn("classification=ACTIVE", log)

    def test_pcm_status_unavailable(self):
        player = self.start_player()
        try:
            result = self.run_helper("wait-ready", str(player.pid))
            log = self.log_text()
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("pcm_status_unavailable", log)
            self.assertIn("classification=UNAVAILABLE", log)
            self.assertNotIn("classification=ACTIVE", log)
        finally:
            player.kill()
            player.wait()

    def test_playback_readiness_timeout(self):
        write_status(self.status, "PREPARED", 0)
        player = self.start_player()
        try:
            result = self.run_helper("wait-ready", str(player.pid))
            log = self.log_text()
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("classification=TIMEOUT", log)
            self.assertNotIn("classification=ACTIVE", log)
        finally:
            player.kill()
            player.wait()

    def test_stalled_playback(self):
        write_status(self.status, "RUNNING", 20)
        player = self.start_player()
        try:
            result = self.run_helper("wait-ready", str(player.pid))
            log = self.log_text()
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("classification=STALLED", log)
            self.assertNotIn("classification=ACTIVE", log)
        finally:
            player.kill()
            player.wait()

    def test_hw_ptr_unavailable_is_not_confirmed_active(self):
        write_status(self.status, "RUNNING", None)
        player = self.start_player()
        try:
            result = self.run_helper("wait-ready", str(player.pid))
            log = self.log_text()
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("hw_ptr_unavailable", log)
            self.assertNotIn("classification=ACTIVE", log)
        finally:
            player.kill()
            player.wait()

    def test_cleanup_and_protective_mute(self):
        env = self.env.copy()
        env["ZCD_HOST_TEST"] = "1"
        result = subprocess.run(
            ["/bin/sh", str(AUDIO), "host-test"],
            env=env,
            capture_output=True,
            text=True,
            timeout=5,
        )
        log = self.log_text()
        self.assertEqual(result.returncode, 0, result.stderr + log)
        self.assertIn("PROTECTIVE MUTE init", log)
        self.assertIn("PROTECTIVE MUTE shutdown", log)
        self.assertIn("REGISTER after-shutdown", log)
        self.assertEqual((self.logroot / "audio.mute").read_text().strip(), "1")

    def test_pe2_logging_stays_read_only(self):
        self.assertIn("devmem 0x01C20890 32", FUNC)
        self.assertIn("devmem 0x01C208AC 32", FUNC)
        self.assertIn("devmem 0x01C208A0 32", FUNC)
        self.assertNotIn("devmem 0x01C20890 32 ", FUNC)
        self.assertNotIn("devmem 0x01C208AC 32 ", FUNC)
        self.assertNotIn("devmem 0x01C208A0 32 ", FUNC)
        env = self.env.copy()
        env["ZCD_HOST_TEST"] = "1"
        subprocess.run(
            ["/bin/sh", str(AUDIO), "snapshot", "during-playback"],
            env=env,
            check=True,
            timeout=3,
        )
        log = self.log_text()
        self.assertIn("PE2 during-playback observe-only", log)
        self.assertIn("registers_written=0", log)
        self.assertIn("electrical_output=UNMEASURED", log)
        self.assertIn("cabin_audibility=SEPARATE", log)

    def test_menu_waits_before_during_snapshot(self):
        play = MENU.index('/bin/sh "$_func" play')
        wait = MENU.index("wait-ready")
        snap = MENU.index("snapshot during-playback")
        sustained = MENU.index("snapshot during-sustained")
        self.assertLess(play, wait)
        self.assertLess(wait, snap)
        self.assertLess(snap, sustained)
        self.assertIn("audio player timeout", MENU)
        self.assertIn("PROTECTIVE MUTE", FUNC)


if __name__ == "__main__":
    unittest.main()
