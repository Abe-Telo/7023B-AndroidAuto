"""Exercise real shell mixer masks without any device access."""
import os
from pathlib import Path
import subprocess
import unittest

SCRIPT = Path(__file__).with_name("zcd-audio-func.sh").read_text()
FUNCTIONS = SCRIPT[SCRIPT.index("check_mixer_sample() {"):SCRIPT.index("apply_codec_analog() {")]


def shell(body):
    busybox = os.environ.get("ZCD_TEST_BUSYBOX")
    sh = [busybox, "sh"] if busybox else ["/bin/sh"]
    return subprocess.run(sh + ["-c", "DAC_HOLD=20\nHP_HOLD=20\n" + FUNCTIONS + "\n" + body],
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

    def test_running_routes_and_held_gain(self):
        for stage, om in (("a_media", "0xCCE48414"), ("a_mixer", "0xFFE28214"), ("f_daconfm", "0xFFE68614")):
            self.assertEqual(shell(f"check_running_sample {stage} 0x8002B000 {om}").returncode, 0)
        for stage, dpc, om in (
                ("a_media", "0x8002B000", "0xCFE48414"),
                ("a_media", "0x8002B000", "0xC0E48414"),
                ("a_media", "0x0002B000", "0xCCE48414"),
                ("a_media", "0x80000000", "0xCCE48414"),
                ("a_mixer", "0x8002B000", "0xFFE2823B"),
                ("f_daconfm", "0x80028000", "0xFFE68614"),
                ("f_daconfm", "0x8002B000", "0xFFE48414"),
                ("a_media", "unread", "0xCCE48414")):
            with self.subTest(stage=stage, dpc=dpc, om=om):
                self.assertEqual(shell(f"check_running_sample {stage} {dpc} {om}").returncode, 1)

    def test_gain_step_expects_its_own_dvol(self):
        sample = f"0x{0x80000000 | (24 << 12):08X}"
        self.assertEqual(shell(f"DAC_HOLD=39; check_running_sample f_daconfm {sample} 0xFFE68614").returncode, 0)
        self.assertEqual(shell("DAC_HOLD=39; check_running_sample f_daconfm 0x8002B000 0xFFE68614").returncode, 1)
        self.assertEqual(shell(f"DAC_HOLD=39; check_running_sample f_daconfm {sample} 0xFFE6863B").returncode, 1)

    def test_both_mux_items_are_set(self):
        self.assertEqual(SCRIPT.count('codec_set "Headphone Source Playback Route" 1 1'), 2)
        self.assertNotIn('codec_set "Headphone Source Playback Route" Mixer', SCRIPT)


if __name__ == "__main__":
    unittest.main()
