"""0101 Bluetooth speaker-test menu checks. Host only."""
from pathlib import Path
import os
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
MENU = HERE / "zcd-menu.sh"
FB = HERE / "zcd-fb-menu"


class SpeakerMenu0101(unittest.TestCase):
    def setUp(self):
        self.menu = MENU.read_text(encoding="utf-8")

    def test_guided_strings(self):
        self.assertIn("MENU BLUETOOTH SPEAKER TEST START", self.menu)
        self.assertIn("CONNECT YOUR PHONE TO CAR-KIT", self.menu)
        self.assertIn("START MUSIC ON YOUR PHONE", self.menu)
        self.assertIn("DO YOU HEAR MUSIC THROUGH THE CAR SPEAKERS?", self.menu)
        self.assertIn("SIMULATION ONLY — AUDIO ROUTE NOT APPLIED", self.menu)
        self.assertIn("bluetooth-speaker-answers.txt", self.menu)
        self.assertIn("STEP 8 RESTORE AND SAVE", self.menu)
        self.assertIn("STAGE 3 FACTORY ROUTE WITH MCU 0x84", self.menu)
        self.assertIn("STAGE 4 ALTERNATE ROUTE WITH MCU 0x84", self.menu)
        self.assertIn("run_bt()", self.menu)
        self.assertIn("run_bt_speaker()", self.menu)
        self.assertIn("connection unconfirmed; no route attempted", self.menu)
        self.assertIn("playback unconfirmed; no route attempted", self.menu)
        self.assertIn("factory setup failed; hearing unknown", self.menu)
        self.assertIn('if [ "$_ans" = notheard ]', self.menu)
        self.assertIn("ZCD_MCU_TX=1", self.menu)
        self.assertIn("ZCD_BT_SPEAKER_EXECUTE=1", self.menu)

    def test_observer_kept(self):
        self.assertIn("MENU BLUETOOTH START", self.menu)
        self.assertIn("0101 observe", self.menu)

    def test_graphical_hits(self):
        if not FB.exists():
            self.skipTest("host fb-menu not built")

        def hit(mode, x, y):
            return subprocess.check_output([str(FB), mode, str(x), str(y)], text=True).strip()

        self.assertEqual(hit("--hit-connect", 200, 140), "connected")
        self.assertEqual(hit("--hit-connect", 600, 140), "retry")
        self.assertEqual(hit("--hit-connect", 200, 250), "skip")
        self.assertEqual(hit("--hit-connect", 600, 250), "stop")
        self.assertEqual(hit("--hit-playask", 200, 140), "playing")
        self.assertEqual(hit("--hit-btheard", 200, 130), "heard")
        self.assertEqual(hit("--hit-btheard", 600, 130), "notheard")
        self.assertEqual(hit("--hit-btheard", 200, 250), "repeat")
        self.assertEqual(hit("--hit-btheard", 600, 250), "skip")
        self.assertEqual(hit("--hit-btheard", 400, 390), "stop")
        self.assertEqual(hit("--hit-btchoice", 200, 280), "speaker")
        self.assertEqual(hit("--hit-btchoice", 600, 280), "observe")
        self.assertEqual(hit("--hit-heard", 200, 220), "heard")
        self.assertEqual(hit("--hit-heard", 400, 448), "stop")

    def _fixture(self, work, live=False, missing=False):
        body = MENU.read_text(encoding="utf-8")
        start = body.index("bt_aux_helper()")
        end = body.index("run_mcu()")
        helpers = body[start:end]
        prelude = f"""
LOGROOT={work}
LOG=$LOGROOT/menu.log
ERRDST=/dev/null
BOOTMNT={work}
REV=host
log() {{ echo "$*" >> "$LOG"; }}
screen() {{ :; }}
helper_path() {{ echo ""; }}
fb_helper() {{ echo ""; }}
fb_ready() {{ return 1; }}
fb_draw() {{ return 0; }}
record_pair() {{ echo "$1 $2 $3 $4 $5" >> "$LOGROOT/pair.txt"; }}
bt_window() {{ log "BT WINDOW $1"; return 0; }}
bt_classify_mcu() {{ log "MCU classify"; }}
bt_last_aux() {{ log "AUX last-ack none"; }}
live_package() {{ return 1; }}
live_stage_begin() {{ log "SIMULATION STAGE begin $1"; }}
live_stage_end() {{ log "LIVE STAGE end $1"; }}
mcu_tx_cmd() {{ log "MCU TX host-test mock cmd=0x$1"; return 0; }}
"""
        if missing:
            extra = """
bt_route_live_ok() { return 1; }
"""
        else:
            live_fn = "return 0" if live else "return 1"
            extra = f"""
bt_aux_helper() {{ echo fake_aux; }}
fake_aux() {{
    log "mock $*"
    case " $* " in
        *" --execute "*)
            [ "${{FAIL_EXEC:-}}" != "$1" ] || return 1
            ;;
        *)
            [ "${{FAIL_PLAN:-}}" != "$1" ] || return 1
            ;;
    esac
    return 0
}}
bt_route_live_ok() {{ {live_fn}; }}
"""
        return prelude + helpers + extra

    def _run(self, work, script, env):
        Path(work, "menu.log").write_text("", encoding="utf-8")
        Path(work, "pair.txt").write_text("", encoding="utf-8")
        Path(work, "bluetooth-speaker-answers.txt").write_text("", encoding="utf-8")
        result = subprocess.run(["/bin/sh", "-c", script], env=env,
                                capture_output=True, text=True)
        self.assertEqual(result.returncode, 0, result.stderr + result.stdout)
        return (Path(work, "menu.log").read_text(encoding="utf-8"),
                Path(work, "pair.txt").read_text(encoding="utf-8"),
                Path(work, "bluetooth-speaker-answers.txt").read_text(encoding="utf-8"))

    def test_host_speaker_preserves_answers(self):
        with tempfile.TemporaryDirectory() as work:
            env = os.environ.copy()
            env.update({
                "ZCD_HOST_TEST": "1",
                "ZCD_BT_SPEAKER_TEST": "1",
                "ZCD_LOGROOT": work,
                "ZCD_BOOTMNT": work,
                "PATH": "/usr/bin:/bin",
            })
            log, pair, answers = self._run(
                work, self._fixture(work) + "\nrun_bt_speaker\n", env)
            self.assertIn("connect connected", answers)
            self.assertIn("play playing", answers)
            self.assertIn("factory notheard", answers)
            self.assertIn("raw skip", answers)
            self.assertIn("SIMULATION ONLY", pair)
            self.assertNotIn("LIVE AUX ROUTE applied", pair)
            self.assertIn("SIMULATION ONLY — AUDIO ROUTE NOT APPLIED", log)
            self.assertNotIn("BT SPEAKER live route applied", log)
            self.assertIn("BT SPEAKER listen host-test factory 25s", log)
            self.assertIn("BT SPEAKER listen host-test raw 25s", log)
            self.assertNotIn("factory-mcu ", answers)

    def test_route_matrix(self):
        cases = [
            dict(name="heard-first", first="heard", raw="heard",
                 expect_raw=False, pair="cabin heard", answers=["factory heard"]),
            dict(name="notheard-then-heard", first="notheard", raw="heard",
                 expect_raw=True, pair="cabin heard",
                 answers=["factory notheard", "raw heard"]),
            dict(name="factory-skip", first="skip", raw="heard",
                 expect_raw=False, pair="cabin skip", answers=["factory skip"]),
            dict(name="factory-stop", first="stop", raw="heard",
                 expect_raw=False, pair="cabin stop", answers=["factory stop"]),
            dict(name="raw-skip", first="notheard", raw="skip",
                 expect_raw=True, pair="cabin skip",
                 answers=["factory notheard", "raw skip"]),
            dict(name="raw-stop", first="notheard", raw="stop",
                 expect_raw=True, pair="cabin stop",
                 answers=["factory notheard", "raw stop"]),
            dict(name="connect-skip", connect="skip", play="playing",
                 first="heard", expect_raw=False, pair="connection unconfirmed",
                 answers=["connect skip"], no_factory=True),
            dict(name="play-skip", connect="connected", play="skip",
                 first="heard", expect_raw=False, pair="playback unconfirmed",
                 answers=["play skip"], no_factory=True),
            dict(name="connect-stop", connect="stop", play="playing",
                 first="heard", expect_raw=False, pair="STOP",
                 answers=["connect stop"], no_factory=True),
            dict(name="factory-fail", first="heard", fail_plan="plan-bt-factory",
                 expect_raw=False, pair="factory setup failed", no_factory=True),
            dict(name="raw-fail", first="notheard", fail_plan="plan-bt-raw",
                 expect_raw=False, pair="raw setup failed",
                 answers=["factory notheard"]),
            dict(name="missing-helper", first="heard", missing=True,
                 expect_raw=False, pair="factory setup failed", no_factory=True),
            dict(name="live-heard", first="heard", live=True,
                 expect_raw=False, pair="LIVE AUX ROUTE applied",
                 answers=["factory heard"], live_log=True),
            dict(name="partial-mute", first="heard", live=True,
                 fail_exec="plan-mute", expect_raw=False,
                 pair="factory setup failed", no_factory=True, cleanup=True),
            dict(name="failed-restore", first="heard", live=True,
                 fail_exec="plan-bt-factory", expect_raw=False,
                 pair="factory setup failed", no_factory=True, cleanup=True),
        ]
        for case in cases:
            with self.subTest(case["name"]):
                with tempfile.TemporaryDirectory() as work:
                    env = os.environ.copy()
                    env.update({
                        "ZCD_HOST_TEST": "1",
                        "ZCD_LOGROOT": work,
                        "PATH": "/usr/bin:/bin",
                        "FAIL_PLAN": case.get("fail_plan", ""),
                        "FAIL_EXEC": case.get("fail_exec", ""),
                    })
                    fixture = self._fixture(
                        work, live=case.get("live", False),
                        missing=case.get("missing", False))
                    script = fixture + f"""
bt_ask() {{
    case "$1" in
        connect) echo {case.get("connect", "connected")} ;;
        playask) echo {case.get("play", "playing")} ;;
        btheard) case "$2" in RAW*) echo {case.get("raw", "skip")} ;; *) echo {case.get("first", "heard")} ;; esac ;;
    esac
}}
run_bt_speaker
"""
                    log, pair, answers = self._run(work, script, env)
                    self.assertIn(case["pair"], pair)
                    for item in case.get("answers", []):
                        self.assertIn(item, answers)
                    self.assertEqual("raw " in answers, case["expect_raw"])
                    if case.get("no_factory"):
                        self.assertNotIn("factory ", answers)
                    if case.get("live_log"):
                        self.assertIn("BT SPEAKER live route applied", log)
                        self.assertIn("LIVE AUX ROUTE", pair)
                    else:
                        self.assertNotIn("BT SPEAKER live route applied", log)
                    if case.get("cleanup"):
                        self.assertIn("BT SPEAKER restore safe mute begin", log)
                    self.assertIn("BT SPEAKER restore safe mute begin", log)

    def test_repeat_both_stages(self):
        with tempfile.TemporaryDirectory() as work:
            env = os.environ.copy()
            env.update({
                "ZCD_HOST_TEST": "1",
                "ZCD_LOGROOT": work,
                "PATH": "/usr/bin:/bin",
            })
            fixture = self._fixture(work)
            script = fixture + r"""
COUNT=$LOGROOT/count
echo 0 > "$COUNT"
bt_ask() {
    case "$1" in
        connect) echo connected ;;
        playask) echo playing ;;
        btheard)
            n=$(cat "$COUNT")
            n=$((n + 1))
            echo "$n" > "$COUNT"
            case "$2" in
                RAW*)
                    if [ "$n" -lt 4 ]; then echo repeat; else echo heard; fi
                    ;;
                *)
                    if [ "$n" -eq 1 ]; then echo repeat; else echo notheard; fi
                    ;;
            esac
            ;;
    esac
}
run_bt_speaker
"""
            log, pair, answers = self._run(work, script, env)
            self.assertIn("BT SPEAKER REPEAT listen factory", log)
            self.assertIn("BT SPEAKER REPEAT listen raw", log)
            self.assertGreaterEqual(log.count("BT SPEAKER listen host-test factory 25s"), 2)
            self.assertGreaterEqual(log.count("BT SPEAKER listen host-test raw 25s"), 2)
            self.assertIn("factory notheard", answers)
            self.assertIn("raw heard", answers)
            self.assertIn("winner raw", pair)


if __name__ == "__main__":
    unittest.main()
