"""Run the target player with real tinyalsa 2.0.0 and a model of ARM ALSA.

Usage: test_play_kernel.py TINYALSA_TARBALL
"""
from pathlib import Path
import os
import re
import struct
import subprocess
import sys
import tempfile
import unittest
import wave

HERE = Path(__file__).resolve().parent
TARBALL = Path(sys.argv.pop(1)) if len(sys.argv) > 1 else Path(
    os.environ.get("ZCD_TINYALSA_TARBALL", "/work/f1c200s-linux-zcd/buildroot/dl/tinyalsa/tinyalsa-2.0.0.tar.gz"))


def build(tmp):
    subprocess.run(["tar", "xzf", str(TARBALL), "-C", str(tmp)], check=True)
    src = next(tmp.glob("tinyalsa-*"))
    flags = ["-O1", "-I", str(src / "include"), "-I", str(src / "src")]
    obj = tmp / "pcm.o"
    subprocess.run(["cc", "-w", "-include", "time.h", *flags, "-c", str(src / "src/pcm.c"), "-o", str(obj)],
                   check=True)
    exe = tmp / "test-play-kernel"
    subprocess.run(["cc", "-std=gnu11", "-Wall", "-Wextra", "-Werror", *flags, "-I", str(HERE),
                    str(HERE / "test_play_kernel.c"), str(obj), "-o", str(exe)], check=True)
    return exe


class KernelPlayer(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.dir = Path(cls.tmp.name)
        cls.exe = build(cls.dir)
        # Every frame is distinct so a rewind or reorder changes the output.
        cls.pcm = b"".join(struct.pack("<I", 0x10000 + i) for i in range(96000))
        cls.wav = cls.dir / "tone.wav"
        with wave.open(str(cls.wav), "wb") as w:
            w.setnchannels(2)
            w.setsampwidth(2)
            w.setframerate(48000)
            w.writeframes(cls.pcm)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def run_player(self, which="player", mode="ok", repeat=1):
        out = self.dir / "played.raw"
        env = dict(os.environ, ZCD_FAKE_MODE=mode, ZCD_FAKE_OUT=str(out), ZCD_PLAY_REPEAT=str(repeat))
        env.pop("ZCD_PLAY_END", None)
        run = subprocess.run([str(self.exe), which, str(self.wav)], env=env,
                             capture_output=True, text=True, timeout=20)
        line = re.search(r"(?m)^FAKE (.*)$", run.stdout)
        self.assertIsNotNone(line, run.stdout + run.stderr)
        fake = {k: int(v) for k, v in (f.split("=") for f in line[1].split())}
        self.assertEqual(fake["mmap_refused"], 1)
        self.assertEqual(fake["errors"], 0)
        return run, fake, out.read_bytes()

    def test_model_reproduces_0104_failure(self):
        run, fake, played = self.run_player("legacy")
        self.assertNotEqual(run.returncode, 0)
        self.assertIn("accepted=96000", run.stdout)
        self.assertIn("xruns=0", run.stdout)
        self.assertIn("delay_first=0 delay_last=0 drain=FAIL", run.stdout)
        self.assertIn("state=2 appl=768", run.stderr)
        self.assertEqual((fake["played"], fake["writes"], fake["rewinds"]), (0, 94, 93))
        self.assertEqual(played, b"")

    def test_period_writes_start_and_drain(self):
        run, fake, played = self.run_player()
        self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
        self.assertIn("threshold state=3 appl=4096 hw=0 accepted=4096", run.stdout)
        self.assertIn("accepted=96000", run.stdout)
        self.assertIn("drain=OK", run.stdout)
        self.assertEqual(fake["writes"], 94)
        self.assertEqual((fake["prepares"], fake["drains"], fake["rewinds"]), (1, 1, 0))
        self.assertGreater(fake["drain_reads"], 0)
        self.assertEqual(played, self.pcm)

    def test_repeated_tone_is_continuous(self):
        run, fake, played = self.run_player(repeat=3)
        self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
        self.assertEqual(fake["rewinds"], 0)
        self.assertEqual(played, self.pcm * 3)

    def test_short_kernel_writes(self):
        run, fake, played = self.run_player(mode="short")
        self.assertEqual(run.returncode, 0, run.stdout + run.stderr)
        self.assertRegex(run.stdout, r"partials=[1-9]")
        self.assertEqual(played, self.pcm)

    def test_xrun_does_not_restart(self):
        run, fake, _ = self.run_player(mode="xrun")
        self.assertEqual(run.returncode, 5, run.stdout + run.stderr)
        self.assertIn("xruns=1", run.stdout)
        self.assertEqual((fake["prepares"], fake["drains"]), (1, 0))

    def test_prepare_failure(self):
        run, fake, _ = self.run_player(mode="noprepare")
        self.assertEqual(run.returncode, 3)
        self.assertIn("ZCD_PLAY prepare:", run.stderr)
        self.assertEqual(fake["writes"], 0)

    def test_stop_during_write(self):
        run, fake, _ = self.run_player(mode="stop", repeat=3)
        self.assertEqual(run.returncode, 7, run.stdout + run.stderr)
        self.assertIn("stop=1", run.stdout)
        self.assertEqual(fake["drains"], 0)


if __name__ == "__main__":
    unittest.main()
