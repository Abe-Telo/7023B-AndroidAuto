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

    def test_closed_stream_never_inherits_active(self):
        write_status(self.status, "closed")
        (self.logroot / "audio.pcm").write_text("ACTIVE 200\n")
        self.env.update(ZCD_HOST_TEST="1", ZCD_PLAYER_PID=str(os.getpid()))
        result = self.run_helper("snapshot", "during-playback")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("pcm_playback=UNCONFIRMED", self.log_text())
        self.assertNotIn("pcm_playback=ACTIVE", self.log_text())

    def test_pcm_register_interval(self):
        # Replace register reads with a deterministic change to fake procfs.
        self.env.update(ZCD_HOST_TEST="1", ZCD_PLAYER_PID=str(os.getpid()),
                        ZCD_PCM_STATUS=str(self.status))
        fake = FUNC[:FUNC.index('case "${1:-}" in')] + """
reg_read() { printf '%s\\n' "$END_STATE" > "$ZCD_PCM_STATUS"; echo mock; }
snapshot_audio "$TAG"
"""
        for tag in ("during-playback", "during-sustained"):
            for end, expected in [
                ("state: RUNNING\nhw_ptr      : 101", "ACTIVE"),
                ("state: RUNNING\nhw_ptr      : 100", "UNCONFIRMED"),
                ("state: RUNNING\nhw_ptr      : 101\nowner_pid   : 999999", "UNCONFIRMED"),
                ("state: XRUN\nhw_ptr      : 101", "UNCONFIRMED"),
                ("closed", "UNCONFIRMED"),
            ]:
                with self.subTest(tag=tag, end=end):
                    write_status(self.status, "RUNNING", 100)
                    self.env.update(TAG=tag, END_STATE=end)
                    subprocess.run(["/bin/sh", "-ec", fake], env=self.env,
                                   check=True, timeout=3)
                    line = (self.logroot / "audio-commands.log").read_text().splitlines()[-1]
                    self.assertIn(f"pcm_playback={expected}", line)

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

    def interval_case(self, start, end, expected, pid=None, kill_player=False):
        self.env.update(ZCD_HOST_TEST="1", ZCD_PCM_STATUS=str(self.status))
        if pid is None:
            self.env["ZCD_PLAYER_PID"] = str(os.getpid())
        else:
            self.env["ZCD_PLAYER_PID"] = str(pid)
        fake = FUNC[:FUNC.index('case "${1:-}" in')] + """
reg_read() { printf '%s\\n' "$END_STATE" > "$ZCD_PCM_STATUS"; echo mock; }
snapshot_audio during-playback
"""
        if start == "missing":
            if self.status.exists():
                self.status.unlink()
        elif start == "closed":
            write_status(self.status, "closed")
        else:
            self.status.parent.mkdir(parents=True, exist_ok=True)
            self.status.write_text(start)
        self.env["END_STATE"] = end
        if kill_player:
            fake = FUNC[:FUNC.index('case "${1:-}" in')] + """
sleep 5 &
ZCD_PLAYER_PID=$!
reg_read() { if kill -0 "$ZCD_PLAYER_PID" 2>/dev/null; then kill "$ZCD_PLAYER_PID"; wait "$ZCD_PLAYER_PID" 2>/dev/null || true; fi; printf '%s\\n' "$END_STATE" > "$ZCD_PCM_STATUS"; echo mock; }
snapshot_audio during-playback
"""
            subprocess.run(["/bin/sh", "-ec", fake], env=self.env, check=True, timeout=3)
        else:
            subprocess.run(["/bin/sh", "-ec", fake], env=self.env, check=True, timeout=3)
        line = (self.logroot / "audio-commands.log").read_text().splitlines()[-1]
        self.assertIn(f"pcm_playback={expected}", line)
        if expected != "ACTIVE":
            self.assertNotIn("pcm_playback=ACTIVE", line)

    def test_interval_edge_cases(self):
        running = "state: RUNNING\nowner_pid   : {pid}\nhw_ptr      : {hw}\n"
        pid = os.getpid()
        cases = [
            (running.format(pid=pid, hw=100), running.format(pid=pid, hw=140), "ACTIVE"),
            (running.format(pid=pid, hw=100), running.format(pid=pid, hw=100), "UNCONFIRMED"),
            (running.format(pid=pid, hw=100), "closed\n", "UNCONFIRMED"),
            (running.format(pid=pid, hw=100), "state: XRUN\nhw_ptr      : 140\n", "UNCONFIRMED"),
            (running.format(pid=pid, hw=100), "state: PREPARED\nhw_ptr      : 140\n", "UNCONFIRMED"),
            (running.format(pid=pid, hw=100), "state: RUNNING\nowner_pid   : {pid}\n".format(pid=pid), "UNCONFIRMED"),
            ("missing", running.format(pid=pid, hw=140), "UNAVAILABLE"),
        ]
        for start, end, expected in cases:
            with self.subTest(end=end, expected=expected):
                self.interval_case(start, end, expected)
        self.interval_case(
            running.format(pid=pid, hw=100),
            running.format(pid=999999, hw=140),
            "UNCONFIRMED",
        )
        self.interval_case(
            running.format(pid=pid, hw=100),
            running.format(pid=pid, hw=140),
            "FAILED",
            kill_player=True,
        )

    def test_stale_cache_then_later_valid_session(self):
        write_status(self.status, "closed")
        (self.logroot / "audio.pcm").write_text("ACTIVE 200\n")
        self.env.update(ZCD_HOST_TEST="1", ZCD_PLAYER_PID=str(os.getpid()),
                        ZCD_PCM_STATUS=str(self.status))
        self.run_helper("snapshot", "during-playback")
        self.assertIn("pcm_playback=UNCONFIRMED", self.log_text())
        self.assertNotIn("pcm_playback=ACTIVE", self.log_text())
        (self.logroot / "audio-commands.log").write_text("")
        self.interval_case(
            "state: RUNNING\nowner_pid   : {pid}\nhw_ptr      : 10\n".format(pid=os.getpid()),
            "state: RUNNING\nowner_pid   : {pid}\nhw_ptr      : 40\n".format(pid=os.getpid()),
            "ACTIVE",
        )

    def test_menu_waits_before_during_snapshot(self):
        play = MENU.index('/bin/sh "$_func" play')
        wait = MENU.index("wait-ready")
        snap = MENU.index("snapshot during-playback")
        sustained = MENU.index("snapshot during-sustained")
        after = MENU.index("snapshot after-playback")
        stop = MENU.index('/bin/sh "$_func" stop', after)
        self.assertLess(play, wait)
        self.assertLess(wait, snap)
        self.assertLess(snap, sustained)
        self.assertLess(sustained, after)
        self.assertLess(after, stop)
        self.assertIn("audio player timeout", MENU)
        self.assertIn("Listen on the car speakers", MENU)
        self.assertIn("PROTECTIVE MUTE", FUNC)
        self.assertIn("ZCD_AUDIO_SKIP_LISTEN=1", MENU)
        self.assertIn("RUN ALL skipped interactive audio", MENU)


if __name__ == "__main__":
    unittest.main()
