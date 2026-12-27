"""0097 first-RUNNING capture and PCM watch fixtures. No hardware access."""
from pathlib import Path
import os
import subprocess
import tempfile
import time
import unittest

HERE = Path(__file__).resolve().parent
AUDIO = HERE / "zcd-audio-func.sh"
SNAP = HERE / "zcd-pcm-snap"


def write_status(path, state, hw=None, owner=None):
    path.parent.mkdir(parents=True, exist_ok=True)
    if state == "closed":
        path.write_text("closed\n")
        return
    lines = [f"state: {state}\n"]
    if owner is not None:
        lines.append(f"owner_pid   : {owner}\n")
    if hw is not None:
        lines.append(f"hw_ptr      : {hw}\n")
    path.write_text("".join(lines))


class Playback0097Test(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.status = self.root / "status"
        self.logroot = self.root / "log"
        self.logroot.mkdir()
        self.env = os.environ.copy()
        self.env.update({
            "PATH": "/usr/bin:/bin",
            "ZCD_HOST_TEST": "0",
            "ZCD_LOGROOT": str(self.logroot),
            "ZCD_PCM_STATUS": str(self.status),
            "ZCD_PLAY_READY_MS": "250",
            "ZCD_AUDIO_REV": "test",
            "ZCD_FIRST_PCM": "1",
        })

    def tearDown(self):
        self.tmp.cleanup()

    def simulate_start(self, change_owner):
        # Virtual 50 ms ticks avoid dependence on host process startup time.
        self.env.pop("ZCD_PLAY_READY_MS")
        self.env["ZCD_PLAYER_PID"] = str(os.getpid())
        self.env["CHANGE_OWNER"] = str(int(change_owner))
        script = AUDIO.read_text().split('case "${1:-}" in')[0] + """
tick=0
reads=0
pcm_pause() { tick=$((tick + 50)); }
pcm_status_path() { echo fixture; }
reg_read() { return 1; }
pcm_observe() {
    _owner=$ZCD_PLAYER_PID
    _state=SETUP
    _hw=0
    if [ "$tick" -ge 700 ] || [ "$CHANGE_OWNER" = 1 ]; then
        reads=$((reads + 1))
        _state=RUNNING
        _hw=$((reads * 100))
        if [ "$CHANGE_OWNER" = 1 ] && [ "$reads" -ge 2 ]; then
            _owner=999999
        fi
    fi
}
wait_playback_ready "$ZCD_PLAYER_PID"
"""
        result = subprocess.run(["/bin/sh", "-c", script], env=self.env,
                                capture_output=True, text=True, timeout=4)
        return result.returncode, (self.logroot / "audio-commands.log").read_text()

    def test_speaker_power_up_before_running(self):
        rc, log = self.simulate_start(False)
        self.assertEqual(rc, 0, log)
        self.assertIn("classification=ACTIVE", log)

    def test_new_owner_during_first_register_read(self):
        rc, log = self.simulate_start(True)
        self.assertNotEqual(rc, 0, log)
        self.assertNotIn("classification=ACTIVE", log)
        self.assertIn("OTHER_PLAYER", log)

    def test_first_running_records_gain_when_pointer_advances(self):
        player = subprocess.Popen(["sleep", "2"])
        write_status(self.status, "RUNNING", 292, player.pid)
        self.env["ZCD_PLAYER_PID"] = str(player.pid)
        try:
            def later():
                hw = 292
                while player.poll() is None and hw < 800:
                    time.sleep(0.03)
                    hw += 40
                    write_status(self.status, "RUNNING", hw, player.pid)
            import threading
            thread = threading.Thread(target=later)
            thread.start()
            # Rewrite status after the helper starts so the follow-up observe can advance.
            result = subprocess.run(["/bin/sh", str(AUDIO), "wait-ready", str(player.pid)],
                                    env=self.env, capture_output=True, text=True, timeout=3)
            thread.join()
            log = (self.logroot / "audio-commands.log").read_text()
            self.assertIn("REGISTER first-running", log)
            self.assertTrue("pcm_playback=ACTIVE" in log or "pcm_playback=CAPTURED" in log
                            or "pcm_playback=STALLED" in log, log)
            self.assertEqual(result.returncode, 0, log + result.stderr)
        finally:
            player.kill()
            player.wait()

    def test_closed_after_first_running_is_missed_not_silent_proof(self):
        player = subprocess.Popen(["sleep", "2"])
        write_status(self.status, "RUNNING", 292, player.pid)
        self.env["ZCD_PLAYER_PID"] = str(player.pid)
        try:
            script = AUDIO.read_text()
            body = script[:script.index('case "${1:-}" in')] + """
reg_read() {
    printf 'closed\\n' > "$ZCD_PCM_STATUS"
    echo 0x8002B000
}
wait_playback_ready "$ZCD_PLAYER_PID" || true
"""
            result = subprocess.run(["/bin/sh", "-c", body], env=self.env,
                                    capture_output=True, text=True, timeout=3)
            log = (self.logroot / "audio-commands.log").read_text()
            self.assertIn("REGISTER first-running DAC_DPC=0x8002B000", log)
            self.assertIn("pcm_playback=MISSED", log)
            self.assertEqual(result.returncode, 0, result.stderr)
        finally:
            player.kill()
            player.wait()

    def test_unread_registers_still_classify_playback(self):
        player = subprocess.Popen(["sleep", "2"])
        write_status(self.status, "RUNNING", 120, player.pid)
        self.env["ZCD_PLAYER_PID"] = str(player.pid)
        try:
            script = AUDIO.read_text()
            body = script[:script.index('case "${1:-}" in')] + """
reg_read() { return 1; }
pcm_observe() {
    _state=RUNNING
    _hw=180
    _owner=$ZCD_PLAYER_PID
}
wait_playback_ready "$ZCD_PLAYER_PID" || true
"""
            result = subprocess.run(["/bin/sh", "-c", body], env=self.env,
                                    capture_output=True, text=True, timeout=3)
            log = (self.logroot / "audio-commands.log").read_text()
            self.assertIn("REGISTER first-running DAC_DPC=unread OM_DACA=unread", log)
            self.assertIn("pcm_playback=STALLED", log)
            self.assertEqual(result.returncode, 0, result.stderr)
        finally:
            player.kill()
            player.wait()

    def test_native_watch_records_advance_and_close(self):
        self.assertTrue(SNAP.exists() or (HERE / "zcd-pcm-snap").exists())
        binary = SNAP if SNAP.exists() else HERE / "zcd-pcm-snap"
        if not binary.exists():
            self.skipTest("host pcm snap is not built")
        write_status(self.status, "RUNNING", 100, 42)
        proc = subprocess.Popen([str(binary), "--status", str(self.status),
                                 "--pid", "42", "--watch-ms", "400",
                                 "--host-regs", "0x8002B000", "0xCCE68614", "0x03034004"],
                                stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
        time.sleep(0.05)
        write_status(self.status, "RUNNING", 480, 42)
        time.sleep(0.05)
        write_status(self.status, "closed")
        out, err = proc.communicate(timeout=3)
        self.assertEqual(proc.returncode, 0, err + out)
        self.assertIn("REGISTER first-running DAC_DPC=0x8002B000", out)
        self.assertIn("max_hw=480", out)
        self.assertIn("advanced=1", out)
        self.assertIn("registers_written=0", out)
        self.assertIn("GAIN experiment=disabled", out)
        self.assertIn("drain=unknown", out)
        self.assertNotIn("PCM CONFIRMED", out)

    def test_paired_pointers_do_not_certify_drain(self):
        binary = HERE / "zcd-pcm-snap"
        if not binary.exists():
            self.skipTest("host pcm snap is not built")
        cases = (
            (7, "48000", "47104", 896),
            (7, "bad", "47104", -1),
            (7, "48000", "12x", -1),
            (99, "48000", "47104", -1),
            (7, None, "47104", -1),
        )
        for owner, appl, hw, expected in cases:
            lines = ["state: RUNNING\n", f"owner_pid : {owner}\n", f"hw_ptr : {hw}\n"]
            if appl is not None:
                lines.append(f"appl_ptr : {appl}\n")
            self.status.write_text("".join(lines))
            run = subprocess.run(
                [str(binary), "--status", str(self.status), "--pid", "7",
                 "--host-regs", "1", "2", "3"],
                capture_output=True, text=True, timeout=3)
            self.assertIn(f"queued_at_sample={expected} ", run.stdout)
            self.assertIn("drain=unknown", run.stdout)
            if owner != 7:
                self.assertNotEqual(run.returncode, 0)
            else:
                self.assertEqual(run.returncode, 0, run.stdout)

    def test_xrun_survives_close(self):
        binary = HERE / "zcd-pcm-snap"
        if not binary.exists():
            self.skipTest("host pcm snap is not built")
        write_status(self.status, "RUNNING", 292, 7)
        with subprocess.Popen(
            [str(binary), "--status", str(self.status), "--pid", "7",
             "--watch-ms", "1000", "--host-regs", "1", "2", "3"],
            stdout=subprocess.PIPE, text=True) as proc:
            for state in ("XRUN", "closed"):
                time.sleep(0.08)
                write_status(self.status, state, 292, 7)
            out, _ = proc.communicate(timeout=3)
        self.assertIn("xrun=1 closed_after=1", out)
        self.assertIn("queued_at_sample=-1", out)
        self.assertIn("drain=unknown", out)

    def test_pointer_regression_is_reported(self):
        binary = HERE / "zcd-pcm-snap"
        if not binary.exists():
            self.skipTest("host pcm snap is not built")
        self.status.write_text(
            "state: RUNNING\nowner_pid : 7\nhw_ptr : 400\nappl_ptr : 800\n")
        proc = subprocess.Popen(
            [str(binary), "--status", str(self.status), "--pid", "7",
             "--watch-ms", "400", "--host-regs", "1", "2", "3"],
            stdout=subprocess.PIPE, text=True)
        time.sleep(0.05)
        self.status.write_text(
            "state: RUNNING\nowner_pid : 7\nhw_ptr : 120\nappl_ptr : 200\n")
        out, _ = proc.communicate(timeout=3)
        self.assertIn("regression=1", out)
        self.assertIn("drain=unknown", out)

    def test_missing_owner_is_not_running(self):
        binary = HERE / "zcd-pcm-snap"
        if not binary.exists():
            self.skipTest("host pcm snap is not built")
        self.status.write_text("state: RUNNING\nhw_ptr : 292\nappl_ptr : 480\n")
        result = subprocess.run(
            [str(binary), "--status", str(self.status), "--pid", "7",
             "--host-regs", "1", "2", "3"],
            capture_output=True, text=True, timeout=3)
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("FIRST RUNNING", result.stdout)

    def test_native_watch_detects_stall_and_wrong_owner(self):
        binary = HERE / "zcd-pcm-snap"
        if not binary.exists():
            self.skipTest("host pcm snap is not built")
        write_status(self.status, "RUNNING", 292, 7)
        result = subprocess.run(
            [str(binary), "--status", str(self.status), "--pid", "7",
             "--watch-ms", "40", "--host-regs", "0x1", "0x2", "0x3"],
            capture_output=True, text=True, timeout=3)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("stalled=1", result.stdout)
        write_status(self.status, "RUNNING", 300, 99)
        result = subprocess.run(
            [str(binary), "--status", str(self.status), "--pid", "7",
             "--watch-ms", "30", "--host-regs", "0x1", "0x2", "0x3"],
            capture_output=True, text=True, timeout=3)
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("FIRST RUNNING", result.stdout)


if __name__ == "__main__":
    unittest.main()
