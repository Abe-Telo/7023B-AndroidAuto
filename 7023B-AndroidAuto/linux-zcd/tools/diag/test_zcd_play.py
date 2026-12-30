"""Host fixtures for the 0104 player. No hardware access."""
from pathlib import Path
import os
import subprocess
import tempfile
import unittest
import wave

HERE = Path(__file__).resolve().parent
PLAYER = HERE / "zcd-play"


def write_wav(path, frames=48000, rate=48000, channels=2, width=2):
    with wave.open(str(path), "wb") as handle:
        handle.setnchannels(channels)
        handle.setsampwidth(width)
        handle.setframerate(rate)
        handle.writeframes(b"\x00\x00" * channels * frames)


class PlayTest(unittest.TestCase):
    def run_play(self, mode, frames=2048, repeat=None, **wav):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "tone.wav"
            write_wav(path, frames=frames, **wav)
            env = os.environ.copy()
            if repeat:
                env["ZCD_PLAY_REPEAT"] = str(repeat)
            return subprocess.run(
                [str(PLAYER), str(path), "--mock", mode],
                capture_output=True, text=True, timeout=8, env=env)

    def test_complete_write_and_drain(self):
        run = self.run_play("ok")
        self.assertEqual(run.returncode, 0, run.stderr + run.stdout)
        self.assertIn("accepted=2048", run.stdout)
        self.assertIn("drain=OK", run.stdout)
        self.assertIn("result=OK", run.stdout)

    def test_partial_and_short_writes_continue(self):
        for mode in ("partial", "short"):
            run = self.run_play(mode)
            self.assertEqual(run.returncode, 0, run.stderr + run.stdout)
            self.assertIn("accepted=2048", run.stdout)
            self.assertRegex(run.stdout, r"partials=[1-9]")

    def test_negative_zero_and_xrun_fail(self):
        for mode in ("neg", "zero", "xrun"):
            run = self.run_play(mode)
            self.assertNotEqual(run.returncode, 0)
            self.assertIn("result=FAIL", run.stdout)

    def test_drain_timeout_and_stall_fail(self):
        for mode in ("drain-timeout", "stall"):
            run = self.run_play(mode)
            self.assertNotEqual(run.returncode, 0)
            self.assertIn("timeout=1", run.stdout)

    def test_pointer_regression_and_early_exit_fail(self):
        run = self.run_play("regress")
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("regressions=1", run.stdout)
        run = self.run_play("early")
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("result=FAIL", run.stdout)
        self.assertNotIn("accepted=2048", run.stdout)

    def test_full_tone_counts_every_frame(self):
        run = self.run_play("ok", frames=48000)
        self.assertEqual(run.returncode, 0, run.stderr + run.stdout)
        self.assertIn("requested=48000", run.stdout)
        self.assertIn("accepted=48000", run.stdout)
        self.assertIn("restarts=0", run.stdout)

    def test_two_second_tone_counts_96000_frames(self):
        run = self.run_play("ok", frames=96000)
        self.assertEqual(run.returncode, 0, run.stderr + run.stdout)
        self.assertIn("wav_frames=96000", run.stdout)
        self.assertIn("requested=96000", run.stdout)
        self.assertIn("accepted=96000", run.stdout)
        self.assertIn("drain=OK", run.stdout)

    def test_repeat_counts_every_frame(self):
        run = self.run_play("ok", frames=96000, repeat=3)
        self.assertEqual(run.returncode, 0, run.stderr + run.stdout)
        self.assertIn("stream period=1024 repeat=3", run.stdout)
        self.assertIn("requested=288000", run.stdout)
        self.assertIn("accepted=288000", run.stdout)
        self.assertIn("drain=OK", run.stdout)
        self.assertIn("xruns=0", run.stdout)
        self.assertIn("restarts=0", run.stdout)

    def test_repeat_short_writes_continue(self):
        run = self.run_play("short", frames=4096, repeat=2)
        self.assertEqual(run.returncode, 0, run.stderr + run.stdout)
        self.assertIn("accepted=8192", run.stdout)
        self.assertRegex(run.stdout, r"partials=[1-9]")
        self.assertIn("drain=OK", run.stdout)

    def test_repeat_xrun_fails_without_restart(self):
        run = self.run_play("xrun", frames=96000, repeat=3)
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("result=FAIL", run.stdout)
        self.assertIn("xruns=1", run.stdout)
        self.assertIn("restarts=0", run.stdout)
        self.assertNotIn("accepted=288000", run.stdout)

    def test_large_track_under_memory_limit(self):
        import resource
        import struct
        def limit():
            resource.setrlimit(resource.RLIMIT_AS, (16 << 20, 16 << 20))
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)/"track.wav"
            size = 48 << 20
            with path.open("wb") as fp:
                fp.write(struct.pack("<4sI4s4sIHHIIHH4sI", b"RIFF", size+36, b"WAVE",
                                     b"fmt ", 16, 1, 2, 48000, 192000, 4, 16, b"data", size))
                fp.truncate(size+44)
            r = subprocess.run([PLAYER, path, "--mock", "ok"], preexec_fn=limit,
                               capture_output=True, text=True, timeout=10)
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertIn(f"accepted={size//4}", r.stdout)
            with path.open("r+b") as fp:
                fp.truncate(80)
            self.assertEqual(subprocess.run([PLAYER, path], capture_output=True).returncode, 2)

    def test_rejects_wrong_wav(self):
        run = self.run_play("ok", rate=44100)
        self.assertEqual(run.returncode, 2)
        self.assertIn("bad_wav", run.stderr)


if __name__ == "__main__":
    unittest.main()
