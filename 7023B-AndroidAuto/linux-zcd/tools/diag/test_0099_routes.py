"""0099 routing, isolation and restoration checks. No hardware access."""
from pathlib import Path
import hashlib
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
        ch = wav.getnchannels()
        width = wav.getsampwidth()
        rate = wav.getframerate()
        n = wav.getnframes()
    samples = struct.unpack("<" + "h" * (len(frames) // 2), frames)
    left = samples[0::2]
    right = samples[1::2]
    return {
        "channels": ch, "width": width, "rate": rate, "frames": n,
        "left_peak": max(abs(x) for x in left),
        "right_peak": max(abs(x) for x in right),
        "left_zero": all(x == 0 for x in left),
        "right_zero": all(x == 0 for x in right),
    }


class Routes0099(unittest.TestCase):
    def test_verified_routes_only(self):
        self.assertIn("run_audio_routes", MENU)
        self.assertIn("ROUTE mixer", AUDIO)
        self.assertIn("zcd-tone-left-2s.wav", AUDIO)
        self.assertIn("zcd-tone-right-2s.wav", AUDIO)
        self.assertIn("restore_route", AUDIO)
        self.assertNotIn("0x43", AUDIO.split("apply_route")[1].split("restore_route")[0])
        self.assertIn("0x43 IS SHUTDOWN", MENU)
        self.assertIn("GAIN experiment disabled", AUDIO)
        self.assertIn("MCU 0x83/0x84 stay unsent", AUDIO)

    def test_host_route_prepare_does_not_touch_hardware(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = {"PATH": "/usr/bin:/bin", "ZCD_HOST_TEST": "1",
                   "ZCD_LOGROOT": tmp, "ZCD_AUDIO_ROUTE": "mixer"}
            result = subprocess.run(["/bin/sh", str(HERE / "zcd-audio-func.sh"), "host-test"],
                                    env=env, capture_output=True, text=True, timeout=5)
            self.assertEqual(result.returncode, 0, result.stderr)
            log = Path(tmp, "audio-commands.log").read_text()
            self.assertIn("ROUTE mixer", log)
            self.assertIn("ROUTE restore", log)
            self.assertIn("host-test codec Headphone Source Playback Route 1 1", log)
            self.assertNotIn("tinymix -D 0 set Headphone Source", log.replace("COMMAND tinymix", ""))

    def test_left_right_wavs_keep_peak(self):
        low = peak_and_silence(SOUNDS / "zcd-tone-low.wav")
        left = peak_and_silence(SOUNDS / "zcd-tone-left.wav")
        right = peak_and_silence(SOUNDS / "zcd-tone-right.wav")
        self.assertEqual(low["frames"], 48000)
        self.assertEqual(left["frames"], 48000)
        self.assertEqual(right["frames"], 48000)
        self.assertEqual(left["rate"], 48000)
        self.assertTrue(left["right_zero"])
        self.assertFalse(left["left_zero"])
        self.assertTrue(right["left_zero"])
        self.assertFalse(right["right_zero"])
        self.assertEqual(left["left_peak"], max(low["left_peak"], low["right_peak"]))
        self.assertEqual(right["right_peak"], max(low["left_peak"], low["right_peak"]))

    def test_route_results_are_independent(self):
        self.assertIn('echo "$_ans" > "$LOGROOT/audio-route-${_route}.heard"', MENU)
        self.assertIn('echo "route=$_route hearing=$_ans" >> "$LOGROOT/audio-routes.log"', MENU)
        self.assertIn("AUDIO SKIP route=$_hit", MENU)

    def test_hearing_choices_remain(self):
        self.assertIn("heard", MENU)
        self.assertIn("notheard", MENU)
        self.assertIn("skip", MENU)


if __name__ == "__main__":
    unittest.main()
