"""0100 full-diagnostic routes, two-second frames and hearing hold."""
from pathlib import Path
import struct
import subprocess
import tempfile
import unittest
import wave

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MENU = (HERE / "zcd-menu.sh").read_text()
AUDIO = (HERE / "zcd-audio-func.sh").read_text()
SOUNDS = ROOT / "overlay" / "usr" / "share" / "sounds"


def peak_and_silence(path):
    with wave.open(str(path), "rb") as wav:
        frames = wav.readframes(wav.getnframes())
        n = wav.getnframes()
        rate = wav.getframerate()
    samples = struct.unpack("<" + "h" * (len(frames) // 2), frames)
    left = samples[0::2]
    right = samples[1::2]
    return {
        "rate": rate, "frames": n,
        "left_peak": max(abs(x) for x in left),
        "right_peak": max(abs(x) for x in right),
        "left_zero": all(x == 0 for x in left),
        "right_zero": all(x == 0 for x in right),
    }


class Routes0100(unittest.TestCase):
    def test_full_diagnostic_controls(self):
        for token in (
            "START FULL TEST", "INDIVIDUAL TEST", "REPEAT CURRENT TEST",
            "SAVE RESULTS", "HEARING HOLD", "audio-run-${_run}.heard",
            "A0100-DAC2S", "A0100-MOD9",
            "A0100-BAL0", "A0100-FAD30", "EXPECT_FRAMES",
        ):
            self.assertIn(token, MENU)
        self.assertNotIn("requested=48000 accepted=48000", MENU)
        self.assertNotIn("$(dirname", MENU)
        self.assertNotIn("| tail", MENU)

    def test_new_processor_routes(self):
        self.assertIn("plan-mod --src 0x49 --loudness 0", AUDIO)
        self.assertIn("plan-speakers --bal 0 --fad 15", AUDIO)
        self.assertIn("plan-speakers --bal 30 --fad 15", AUDIO)
        self.assertIn("zcd-tone-2s.wav", AUDIO)
        self.assertIn("TONE two seconds 96000 frames", AUDIO)
        self.assertIn("MCU 0x83/0x84 stay unsent", AUDIO)

    def test_host_prepare_does_not_need_aux_binary(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = {"PATH": "/usr/bin:/bin", "ZCD_HOST_TEST": "1",
                   "ZCD_LOGROOT": tmp, "ZCD_AUDIO_ROUTE": "mod9"}
            result = subprocess.run(["/bin/sh", str(HERE / "zcd-audio-func.sh"), "host-test"],
                                    env=env, capture_output=True, text=True, timeout=5)
            self.assertEqual(result.returncode, 0, result.stderr)
            log = Path(tmp, "audio-commands.log").read_text()
            self.assertIn("plan-mod", log)
            self.assertIn("host-test aux plan-mod", log)

    def test_two_second_wavs(self):
        low = peak_and_silence(SOUNDS / "zcd-tone-2s.wav")
        left = peak_and_silence(SOUNDS / "zcd-tone-left-2s.wav")
        right = peak_and_silence(SOUNDS / "zcd-tone-right-2s.wav")
        self.assertEqual(low["frames"], 96000)
        self.assertEqual(left["frames"], 96000)
        self.assertEqual(right["frames"], 96000)
        self.assertEqual(low["rate"], 48000)
        self.assertTrue(left["right_zero"])
        self.assertTrue(right["left_zero"])

    def test_hearing_after_success_before_mute(self):
        heard = MENU.index('ask_heard "ROUTE $_route"')
        hold = MENU.index("HEARING HOLD")
        stop_after = MENU.index(' /bin/sh "$_func" stop', heard)
        self.assertLess(hold, heard)
        self.assertLess(heard, stop_after)


if __name__ == "__main__":
    unittest.main()
