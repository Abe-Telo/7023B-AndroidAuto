"""Host-only lifecycle regression. No codec, player, register or bus I/O."""
from pathlib import Path
import subprocess
import tempfile
import unittest

source = Path(__file__).with_name("zcd-audio-func.sh").read_text()
functions = source[source.index("invalidate_aux_init()"):source.index("apply_codec_analog()")]


class AuxRestore(unittest.TestCase):
    def run_script(self, steps):
        script = functions + """
set -e
HOST=1 VOLFILE=vol MUTEFILE=mute INITFILE=init DAC_HOLD=20
CMDLOG=cmd
log() { echo "$*" >> "$CMDLOG"; }
aux_run() { echo "$*"; [ "$1" != "$fail" ]; }
codec_set() { :; }
apply() {
    echo "$1" > vol
    echo "$2" > mute
    apply_live_volume
}
""" + steps
        with tempfile.TemporaryDirectory() as root:
            result = subprocess.run(
                ["/bin/sh", "-c", script],
                cwd=root,
                timeout=5,
                env={"PATH": "/usr/bin:/bin"},
                capture_output=True,
                text=True,
            )
            log = (Path(root) / "cmd").read_text() if (Path(root) / "cmd").exists() else ""
            init = (Path(root) / "init").read_text().strip() if (Path(root) / "init").exists() else "missing"
        return result, log, init

    def plans(self, steps):
        result, log, init = self.run_script(steps)
        self.assertEqual(result.returncode, 0, result.stderr + log)
        return result.stdout.splitlines(), log, init

    def test_startup_unmuted(self):
        plans, log, init = self.plans("echo 0 > init\napply 20 0\n")
        self.assertEqual(plans, ["plan-vol --vol 20"])
        self.assertEqual(init, "1")
        self.assertIn("AUX PLAN plan-vol reason=restore_speakers_and_master", log)

    def test_mute_then_unmute(self):
        plans, log, init = self.plans("apply 20 0\napply 20 1\napply 19 0\napply 18 0\n")
        self.assertEqual(plans, ["plan-vol --vol 20", "plan-mute", "plan-vol --vol 19",
                                 "plan-vol-only --vol 18"])
        self.assertEqual(init, "1")
        self.assertIn("SOFTWARE UNMUTE requested; cabin sound remains SEPARATE", log)

    def test_volume_zero_then_positive(self):
        plans, _, init = self.plans("apply 20 0\napply 0 0\napply 19 0\napply 18 0\n")
        self.assertEqual(plans, ["plan-vol --vol 20", "plan-mute", "plan-vol --vol 19",
                                 "plan-vol-only --vol 18"])
        self.assertEqual(init, "1")

    def test_repeated_mute(self):
        plans, _, init = self.plans("apply 20 0\napply 20 1\napply 20 1\napply 20 1\n")
        self.assertEqual(plans, ["plan-vol --vol 20", "plan-mute", "plan-mute", "plan-mute"])
        self.assertEqual(init, "0")

    def test_repeated_unmute(self):
        plans, _, _ = self.plans("apply 20 0\napply 20 1\napply 20 0\napply 20 0\n")
        self.assertEqual(plans, ["plan-vol --vol 20", "plan-mute", "plan-vol --vol 20",
                                 "plan-vol-only --vol 20"])

    def test_volume_changes_while_muted(self):
        plans, _, init = self.plans("apply 20 0\napply 20 1\napply 12 1\napply 8 1\napply 18 0\n")
        self.assertEqual(plans, ["plan-vol --vol 20", "plan-mute", "plan-mute", "plan-mute",
                                 "plan-vol --vol 18"])
        self.assertEqual(init, "1")

    def test_protective_mute_then_recovery(self):
        plans, _, init = self.plans("apply 20 0\nprotective_mute shutdown\napply 19 0\n")
        self.assertEqual(plans, ["plan-vol --vol 20", "plan-mute", "plan-vol --vol 19"])
        self.assertEqual(init, "1")

    def test_partial_aux_failure(self):
        result, log, init = self.run_script("""
apply 20 0
fail=plan-mute
if apply 20 1; then exit 1; fi
""")
        self.assertEqual(result.returncode, 0, result.stderr + log)
        self.assertEqual(init, "0")
        self.assertIn("AUX PLAN plan-mute reason=live_mute_or_volume_zero", log)

    def test_failed_restore_then_recovery(self):
        plans, _, init = self.plans("""
apply 20 0
apply 20 1
fail=plan-vol
if apply 17 0; then exit 1; fi
fail=
apply 16 0
""")
        self.assertEqual(plans, ["plan-vol --vol 20", "plan-mute", "plan-vol --vol 17",
                                 "plan-vol --vol 16"])
        self.assertEqual(init, "1")

    def test_ordinary_positive_volume_stays_master_only(self):
        plans, log, init = self.plans("apply 20 0\napply 21 0\napply 22 0\n")
        self.assertEqual(plans, ["plan-vol --vol 20", "plan-vol-only --vol 21",
                                 "plan-vol-only --vol 22"])
        self.assertEqual(init, "1")
        self.assertIn("AUX PLAN plan-vol-only reason=cached_init_valid", log)


if __name__ == "__main__":
    unittest.main()
