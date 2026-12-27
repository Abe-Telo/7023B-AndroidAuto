"""Simulated 0100 full-diagnostic touch workflow. No hardware access."""
from pathlib import Path
import os
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
MENU = HERE / "zcd-menu.sh"
AUDIO = HERE / "zcd-audio-func.sh"
FB = HERE / "zcd-fb-menu"
TOUCH = HERE / "zcd-touch-choice"


def copy_helpers(boot):
    boot.mkdir(parents=True, exist_ok=True)
    for src, name in (
        (MENU, "zcd-menu.sh"),
        (AUDIO, "zcd-audio-func.sh"),
        (FB, "zcd-fb-menu"),
        (TOUCH, "zcd-touch-choice"),
    ):
        dest = boot / name
        dest.write_bytes(src.read_bytes())
        dest.chmod(0o755)


class Workflow0100(unittest.TestCase):
    def run_menu(self, taps, extra=None):
        work = Path(tempfile.mkdtemp())
        boot = work / "boot"
        log = work / "log"
        sd = work / "sd"
        log.mkdir()
        sd.mkdir()
        copy_helpers(boot)
        tapfile = work / "taps.txt"
        tapfile.write_text("\n".join(taps) + "\n")
        env = {
            "PATH": "/usr/bin:/bin",
            "ZCD_DISPATCH_TEST": "1",
            "ZCD_AUDIO_FULL": "1",
            "ZCD_AUDIO_SIM": "1",
            "ZCD_BOOTMNT": str(boot),
            "ZCD_LOGROOT": str(log),
            "ZCD_SDLOG": str(sd),
            "ZCD_TOUCH_XY": str(tapfile),
        }
        if extra:
            env.update(extra)
        result = subprocess.run(
            ["/bin/sh", str(MENU)],
            env=env, capture_output=True, text=True, timeout=60,
        )
        return result, log

    def test_full_diagnostic_not_heard_save_and_back(self):
        taps = [
            "400 410",
            "300 120",
            "103 120",
        ]
        for _ in range(9):
            taps.extend(["120 280", "600 220"])
        taps.extend(["694 120", "497 262", "497 404", "600 280"])
        result, log = self.run_menu(taps)
        text = (log / "menu.log").read_text()
        self.assertEqual(result.returncode, 0, result.stderr + text)
        self.assertIn("MENU AUDIO FULL DIAGNOSTIC START", text)
        self.assertIn("START FULL TEST", text)
        self.assertIn("HEARING HOLD", text)
        self.assertIn("tap heard", text)
        self.assertIn("hit=notheard", text)
        self.assertIn("SAVE RESULTS", text)
        self.assertIn("BACK audio full diagnostic", text)
        heard = (log / "audio-route-dac.heard").read_text().strip()
        self.assertEqual(heard, "notheard")
        evidence = list(log.glob("audio-run-*/evidence.txt"))
        self.assertGreaterEqual(len(evidence), 9)
        self.assertTrue(list(log.glob("audio-save-*.txt")))

    def test_individual_repeat_skip_and_stop(self):
        taps = [
            "400 410",
            "300 120",
            "300 120",
            "103 120",
            "120 280",
            "200 380",
            "200 220",
            "300 120",
            "400 280",
            "497 404",
            "103 262",
            "497 262",
            "497 404",
            "600 280",
        ]
        result, log = self.run_menu(taps)
        text = (log / "menu.log").read_text()
        self.assertEqual(result.returncode, 0, result.stderr + text)
        self.assertIn("REPEAT CURRENT TEST from hearing", text)
        self.assertIn("hit=heard", text)
        self.assertIn("AUDIO SKIP", text)
        self.assertIn("STOP audio full diagnostic", text)
        self.assertEqual((log / "audio-success.conf").read_text().split()[0], "route=dac")

    def test_failed_playback_skips_hearing(self):
        taps = [
            "400 410",
            "300 120",
            "300 120",
            "103 120",
            "120 280",
            "497 404",
            "497 262",
            "497 404",
            "600 280",
        ]
        result, log = self.run_menu(taps, {"ZCD_AUDIO_SIM_FAIL": "1"})
        text = (log / "menu.log").read_text()
        self.assertIn("did not prove accepted frames and drain", text)
        self.assertNotIn("HEARING HOLD", text)
        self.assertFalse((log / "audio-route-dac.heard").exists())


if __name__ == "__main__":
    unittest.main()
