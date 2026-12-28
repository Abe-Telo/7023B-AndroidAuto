"""Exercise real shell mixer masks without any device access."""
from pathlib import Path
import subprocess
import unittest

SCRIPT = Path(__file__).with_name("zcd-audio-func.sh").read_text()
FUNCTIONS = SCRIPT[SCRIPT.index("check_mixer_sample() {"):SCRIPT.index("apply_codec_analog() {")]


def shell(body):
    return subprocess.run(["/bin/sh", "-c", FUNCTIONS + "\n" + body],
                          capture_output=True, text=True, timeout=3)


class SunivMix(unittest.TestCase):
    def test_repeat_restore(self):
        run = shell("""
HOST=0
CMDLOG=/dev/null
log() { :; }
reg_read() { echo "$input"; }
find_bin() { echo fake_register; }
fake_register() { echo "$3"; }
for input in 0x3F048414 0x3F068614 0xFFE68614; do
    apply_fm_analog || exit 1
    echo "$_rb"
done
""")
        self.assertEqual(run.returncode, 0, run.stderr)
        self.assertEqual(run.stdout.split(), ["0x3F068614", "0x3F068614", "0xFFE68614"])

    def test_good_stereo_routes(self):
        for stage, om in (("f_daconfm", "0xFFE68614"), ("a_mixer", "0xFFE28214")):
            self.assertEqual(shell(f"check_mixer_sample {stage} 0x8002B000 {om}").returncode, 0)

    def test_reject_wrong_mux_missing_inputs_or_power(self):
        for stage, dpc, om in (
                ("a_mixer", "0x8002B000", "0xFDE28214"),
                ("f_daconfm", "0x8002B000", "0xFFE48414"),
                ("f_daconfm", "0x8002B000", "0xFFE28214"),
                ("f_daconfm", "0x8002B000", "0x3F068614"),
                ("f_daconfm", "0x0002B000", "0xFFE68614"),
                ("f_daconfm", "unread", "0xFFE68614"),
                ("f_daconfm", "0x8002B000", "0xZZZZZZZZ")):
            with self.subTest(stage=stage, om=om):
                self.assertEqual(shell(f"check_mixer_sample {stage} {dpc} {om}").returncode, 1)


if __name__ == "__main__":
    unittest.main()
