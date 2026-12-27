"""Run the actual menu launch and verdict fragments with an inert player."""
from pathlib import Path
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent


class Capture(unittest.TestCase):
    def test_run_isolation(self):
        menu = (HERE / "zcd-menu.sh").read_text()
        start = menu.index('log "AUDIO RUN id=$_run"')
        launch = menu[start:menu.index('echo "$_player"', start)]
        gate = menu[menu.index('if [ -f "$_rundir/play.log" ]', start):
                    menu.index('ZCD_PLAYER_PID="$_player" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot after-playback', start)]
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            helper = root / "helper"
            helper.write_text((HERE / "zcd-audio-func.sh").read_text().replace(
                "/usr/diag/zcd-play", str(root / "zcd-play")))
            fake = root / "zcd-play"
            fake.write_text('#!/bin/sh\necho "$MESSAGE"\nexit "$RC"\n')
            fake.chmod(0o700)
            script = """
LOGROOT=$PWD
LOG=$PWD/menu.log
_func=$PWD/helper
_rundir=$PWD
_run=1
_audio_diag=PASS
log() { echo "$*" >> "$LOG"; }
""" + launch + """
wait "$_player"
_play_rc=$?
""" + gate + """
echo "$_audio_diag"
"""
            ok = "ZCD_PLAY result=OK"
            for msg, rc, expected in [(ok, 0, "PASS"), ("", 0, "FAIL"),
                                      (ok, 1, "FAIL"), (ok+"extra", 0, "FAIL")]:
                result = subprocess.run(["/bin/sh", "-c", script], cwd=root, check=True,
                                        capture_output=True, text=True,
                                        env=dict(PATH="/bin:/usr/bin", MESSAGE=msg, RC=str(rc)))
                self.assertEqual(result.stdout.strip(), expected)
                self.assertEqual((root / "play.log").read_text(), msg+"\n")
            self.assertEqual((root / "audio-commands.log").read_text().splitlines().count(ok), 2)


if __name__ == "__main__":
    unittest.main()
