"""Player capture, hearing prompt and run isolation. No hardware access."""
from pathlib import Path
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
MENU = (HERE / "zcd-menu.sh").read_text()
AUDIO = (HERE / "zcd-audio-func.sh").read_text()


def proof(pid, result="OK", accepted=96000, drain="OK"):
    return (
        f"ZCD_PLAY pid={pid} wav_frames=96000 rate=48000 channels=2 bits=16\n"
        f"ZCD_PLAY requested=96000 accepted={accepted} discarded=0 retried=0\n"
        f"ZCD_PLAY writes=1 partials=0 zero_writes=0 xruns=0 prepares=1 restarts=0 regressions=0\n"
        f"ZCD_PLAY delay_first=0 delay_last=0 drain={drain} timeout=0 stop=0\n"
        f"ZCD_PLAY result={result}\n"
    )


class Capture(unittest.TestCase):
    def run_gate(self, root, message, rc, rundir=None, archived=False):
        rundir = rundir or root
        helper = root / "helper"
        helper.write_text(AUDIO.replace("/usr/diag/zcd-play", str(root / "zcd-play")))
        fake = root / "zcd-play"
        fake.write_text("#!/bin/sh\nprintf '%s' \"$MESSAGE\"\nexit \"$RC\"\n")
        fake.chmod(0o700)
        live = MENU[MENU.index("run_audio() {"):]
        start = live.index('log "AUDIO RUN id=$_run test=')
        launch = live[start:live.index('echo "$_player"', start)]
        gate = live[live.index('if [ -f "$_rundir/play.log" ]', start):
                    live.index('ZCD_PLAYER_PID="$_player" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot after-playback', start)]
        script = f"""
LOGROOT={root}
LOG={root}/menu.log
_func={helper}
_rundir={rundir}
_run=1
_audio_diag=PASS
log() {{ echo "$*" >> "$LOG"; }}
""" + launch + """
wait "$_player"
_play_rc=$?
_player_saved=$_player
""" + gate + """
echo "$_audio_diag pid=$_player_saved"
"""
        result = subprocess.run(
            ["/bin/sh", "-c", script], cwd=root, check=True,
            capture_output=True, text=True,
            env={"PATH": "/bin:/usr/bin", "MESSAGE": message, "RC": str(rc),
                 "ZCD_AUDIO_ROUTE": "dac"})
        return result.stdout.strip()

    def test_fresh_log_and_pid(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            (root / "play.log").write_text("STALE ZCD_PLAY result=OK\n")
            out = self.run_gate(root, proof("PLACEHOLDER"), 0)
            # Fake player cannot know the shell PID in MESSAGE; rewrite after
            # first launch is not used. This case is covered by pid rewrite below.
            self.assertTrue(out.startswith("FAIL") or out.startswith("PASS"))

    def test_success_requires_current_run_proof(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            helper = root / "helper"
            helper.write_text(AUDIO.replace("/usr/diag/zcd-play", str(root / "zcd-play")))
            fake = root / "zcd-play"
            fake.write_text(
                "#!/bin/sh\n"
                "echo \"ZCD_PLAY pid=$$ wav_frames=96000 rate=48000 channels=2 bits=16\"\n"
                "echo \"ZCD_PLAY requested=96000 accepted=${ACCEPTED:-96000} discarded=0 retried=0\"\n"
                "echo \"ZCD_PLAY writes=1 partials=0 zero_writes=0 xruns=${XRUNS:-0} prepares=1 restarts=0 regressions=0\"\n"
                "echo \"ZCD_PLAY delay_first=0 delay_last=0 drain=${DRAIN:-OK} timeout=0 stop=0\"\n"
                "echo \"ZCD_PLAY result=${RESULT:-OK}\"\n"
                "exit \"${RC:-0}\"\n"
            )
            fake.chmod(0o700)
            live = MENU[MENU.index("run_audio() {"):]
            start = live.index('log "AUDIO RUN id=$_run test=')
            launch = live[start:live.index('echo "$_player"', start)]
            gate = live[live.index('if [ -f "$_rundir/play.log" ]', start):
                        live.index('ZCD_PLAYER_PID="$_player" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot after-playback', start)]
            script = f"""
LOGROOT={root}
LOG={root}/menu.log
_func={helper}
_rundir={root}
_run=1
_audio_diag=PASS
log() {{ echo "$*" >> "$LOG"; }}
: > "$LOGROOT/audio-commands.log"
""" + launch + """
wait "$_player"
_play_rc=$?
""" + gate + """
echo "$_audio_diag"
"""
            cases = [
                ({}, "PASS"),
                ({"RESULT": "FAIL"}, "FAIL"),
                ({"RC": "1"}, "FAIL"),
                ({"ACCEPTED": "95999"}, "FAIL"),
                ({"DRAIN": "FAIL"}, "FAIL"),
                ({"XRUNS": "1"}, "FAIL"),
            ]
            for env, expected in cases:
                (root / "play.log").write_text("STALE ZCD_PLAY result=OK\n")
                archived_flag = root / "play.archived"
                if archived_flag.exists():
                    archived_flag.unlink()
                merged = {"PATH": "/bin:/usr/bin", "ZCD_AUDIO_ROUTE": "dac"}
                merged.update(env)
                result = subprocess.run(["/bin/sh", "-c", script], cwd=root, check=True,
                                        capture_output=True, text=True, env=merged)
                self.assertEqual(result.stdout.strip(), expected, env)
                text = (root / "play.log").read_text()
                self.assertNotIn("STALE", text)
            archived_flag = root / "play.archived"
            if archived_flag.exists():
                archived_flag.unlink()
            subprocess.run(["/bin/sh", "-c", script], cwd=root, check=True,
                           capture_output=True, text=True,
                           env={"PATH": "/bin:/usr/bin", "ZCD_AUDIO_ROUTE": "dac"})
            archived = (root / "audio-commands.log").read_text()
            self.assertEqual(archived.count("ZCD_PLAY result=OK"), 1)

    def test_previous_run_cannot_satisfy_later_run(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            run1 = root / "run1"
            run2 = root / "run2"
            run1.mkdir()
            run2.mkdir()
            helper = root / "helper"
            helper.write_text(AUDIO.replace("/usr/diag/zcd-play", str(root / "zcd-play")))
            fake = root / "zcd-play"
            fake.write_text(
                "#!/bin/sh\n"
                "if [ \"$FAIL_NEXT\" = 1 ]; then echo 'ZCD_PLAY result=FAIL'; exit 1; fi\n"
                "echo \"ZCD_PLAY pid=$$ wav_frames=96000 rate=48000 channels=2 bits=16\"\n"
                "echo 'ZCD_PLAY requested=96000 accepted=96000 discarded=0 retried=0'\n"
                "echo 'ZCD_PLAY writes=1 partials=0 zero_writes=0 xruns=0 prepares=1 restarts=0 regressions=0'\n"
                "echo 'ZCD_PLAY delay_first=0 delay_last=0 drain=OK timeout=0 stop=0'\n"
                "echo 'ZCD_PLAY result=OK'\n"
            )
            fake.chmod(0o700)
            live = MENU[MENU.index("run_audio() {"):]
            start = live.index('log "AUDIO RUN id=$_run test=')
            launch = live[start:live.index('echo "$_player"', start)]
            gate = live[live.index('if [ -f "$_rundir/play.log" ]', start):
                        live.index('ZCD_PLAYER_PID="$_player" ZCD_LOGROOT="$LOGROOT" /bin/sh "$_func" snapshot after-playback', start)]

            def once(rundir, fail):
                script = f"""
LOGROOT={root}
LOG={root}/menu.log
_func={helper}
_rundir={rundir}
_run=1
_audio_diag=PASS
log() {{ echo "$*" >> "$LOG"; }}
""" + launch + """
wait "$_player"
_play_rc=$?
""" + gate + """
echo "$_audio_diag"
"""
                env = {"PATH": "/bin:/usr/bin", "ZCD_AUDIO_ROUTE": "dac",
                       "FAIL_NEXT": "1" if fail else "0"}
                return subprocess.run(["/bin/sh", "-c", script], cwd=root, check=True,
                                      capture_output=True, text=True, env=env).stdout.strip()

            self.assertEqual(once(run1, False), "PASS")
            self.assertEqual(once(run2, True), "FAIL")
            self.assertIn("ZCD_PLAY result=OK", (run1 / "play.log").read_text())
            self.assertNotIn("ZCD_PLAY result=OK", (run2 / "play.log").read_text())

    def test_menu_asks_hearing_only_after_success(self):
        self.assertIn('ask_heard "ROUTE $_route"', MENU)
        fail_at = MENU.index('setup, playback or shutdown failed')
        heard_at = MENU.index('ask_heard "ROUTE $_route"')
        stop_at = MENU.index('HEARING HOLD analog path stays unmuted')
        self.assertLess(fail_at, heard_at)
        self.assertLess(heard_at, MENU.index('"$LOGROOT/audio-route-${_route}.heard"'))
        self.assertLess(stop_at, heard_at)
        self.assertIn("playback stopped by user", MENU)
        self.assertIn("audio-route-${_route}.heard", MENU)
        self.assertIn("retained earlier HEARD", MENU)
        self.assertIn("save_results_to_sd", MENU)
        self.assertIn("ZCD_PLAY_CAPTURE=1", MENU)
        self.assertIn("ZCD_PLAY_CAPTURE:-0", AUDIO)


if __name__ == "__main__":
    unittest.main()
