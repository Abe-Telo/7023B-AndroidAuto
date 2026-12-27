"""Replay hearing decisions with packaged BusyBox only. Host tools stay off PATH."""
from pathlib import Path
import os
import shutil
import subprocess
import sys
import tempfile

LOGS = Path(sys.argv[1])
BUSYBOX = Path(sys.argv[2])
QEMU = sys.argv[3] if len(sys.argv) > 3 else ""
SYSROOT = sys.argv[4] if len(sys.argv) > 4 else str(BUSYBOX.resolve().parents[1])
MENU = Path(__file__).with_name("zcd-menu.sh").read_text()
APPLETS = (
    "sh", "grep", "sed", "cat", "echo", "mkdir", "rm", "cp", "date",
    "sleep", "head", "cut", "tr", "wc", "chmod", "touch", "ls", "printf",
    "awk", "kill",
)


def run_bb(root, args, env, check=True):
    # Locate qemu on the host PATH. The guest PATH stays packaged BusyBox only.
    if QEMU:
        qemu = shutil.which(QEMU) or QEMU
        cmd = [qemu, "-L", SYSROOT, str(root / "busybox")]
    else:
        cmd = [str(root / "busybox")]
    cmd.extend(args)
    guest = dict(env)
    if QEMU:
        guest["QEMU_LD_PREFIX"] = SYSROOT
    return subprocess.run(cmd, env=guest, capture_output=True, check=check)


def live_path():
    live = MENU[MENU.index("run_audio() {"):]
    start = live.index('log "PLAYBACK completion')
    end = live.index('if [ "$_ans" = repeat ]; then', start)
    return live[start:end]


def gate_only():
    live = MENU[MENU.index("run_audio() {"):]
    start = live.index('if [ "$_audio_diag" != STOP ]; then', live.index('log "PLAYBACK completion'))
    return live[start:live.index('ZCD_PLAYER_PID=', start)]


def main():
    path = live_path().replace("/bin/sh", "sh")
    gate = gate_only()
    heard_fn = MENU[MENU.index("ask_heard() {"):MENU.index("ask_ready() {")]
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        (root / "busybox").write_bytes(BUSYBOX.read_bytes())
        os.chmod(root / "busybox", 0o755)
        for name in APPLETS:
            target = root / name
            if not target.exists():
                target.symlink_to("busybox")
        env_base = {"PATH": str(root), "EXPECT_FRAMES": "48000"}
        helper = root / "fb-helper"
        helper.write_text(
            f"#!{root}/busybox sh\n"
            "if [ \"$1\" = --hit-heard ]; then\n"
            "  x=$2; y=$3\n"
            "  if [ \"$y\" -lt 300 ]; then\n"
            "    if [ \"$x\" -lt 400 ]; then echo heard; else echo notheard; fi\n"
            "  else\n"
            "    if [ \"$x\" -lt 400 ]; then echo repeat; else echo skip; fi\n"
            "  fi\n"
            "fi\n"
        )
        os.chmod(helper, 0o755)
        func = root / "audio-func"
        func.write_text(
            f"#!{root}/busybox sh\n"
            "echo \"FUNC $*\" >> \"$LOGROOT/func.log\"\n"
            "if [ \"$1\" = stop ] && [ \"${ZCD_STOP_FAIL:-0}\" = 1 ]; then exit 1; fi\n"
            "exit 0\n"
        )
        os.chmod(func, 0o755)

        def gate_run(play, pid, expect, rc="0"):
            (root / "play.log").write_bytes(play)
            script = 'log() { :; }\n' + gate + 'echo "$_audio_diag"\n'
            env = dict(env_base, _audio_diag="PASS", _play_rc=rc, _player=pid, _rundir=str(root))
            proc = run_bb(root, ["sh", "-c", script], env)
            got = proc.stdout.strip()
            if proc.stderr or got != expect:
                raise SystemExit(
                    f"gate mismatch pid={pid} expect={expect!r} out={proc.stdout!r} err={proc.stderr!r}"
                )

        accepted = 0
        rejected = 0
        for n in range(1, 10):
            folder = LOGS / f"audio-run-{n}"
            play = (folder / "play.log").read_bytes()
            pid = (folder / "player.pid").read_text().strip()
            gate_run(play, pid, b"PASS")
            accepted += 1
            negatives = (
                (play, pid, "1"),
                (play, "0", "0"),
                (play + play, pid, "0"),
                (play.replace(b"drain=OK", b"drain=FAIL"), pid, "0"),
                (play.replace(b"accepted=48000", b"accepted=1024"), pid, "0"),
                (play.replace(b"xruns=0", b"xruns=1"), pid, "0"),
                (b"", pid, "0"),
                (play.replace(b"wav_frames=48000", b"wav_frames=96000"), pid, "0"),
            )
            for payload, expect_pid, rc in negatives:
                gate_run(payload, expect_pid, b"FAIL", rc)
                rejected += 1
        print(f"PACKAGED_GATE originals={accepted} negatives={rejected}")

        taps = {
            "heard": "200 220",
            "notheard": "600 220",
            "repeat": "200 380",
            "skip": "600 380",
        }

        def hearing_run(play, pid, answer, xy, extra=None):
            hear = Path(tempfile.mkdtemp(dir=temp))
            rundir = hear / "audio-run-1"
            rundir.mkdir()
            (rundir / "play.log").write_bytes(play)
            script = f"""
LOGROOT={hear}
LOG=$LOGROOT/menu.log
ERRDST=$LOGROOT/helper.err
mkdir -p "$LOGROOT"
: > "$LOG"
: > "$LOGROOT/func.log"
log() {{ echo "$*" >> "$LOG"; }}
rx_count() {{ echo 0; }}
record_pair() {{ echo "PAIR $*" >> "$LOG"; }}
fb_helper() {{ echo {helper}; }}
fb_ready() {{ return 0; }}
fb_draw() {{ return 0; }}
screen() {{ :; }}
read_touch_xy() {{ echo "{xy}"; }}
ZCD_HOST_TEST=0
ZCD_DISPATCH_TEST=1
ZCD_AUDIO_ROUTE=dac
ZCD_AUDIO_TESTID=A0100-DAC2S
_func={func}
_rundir={rundir}
_run=1
_player={pid}
_play_rc=0
_audio_diag=PASS
{heard_fn}
run_live() {{
{path}
}}
run_live
echo "diag=$_audio_diag ans=${{_ans:-none}}"
"""
            env = dict(env_base)
            if extra:
                env.update(extra)
            proc = run_bb(root, ["sh", "-c", script], env)
            return proc, hear, rundir

        play1 = (LOGS / "audio-run-1" / "play.log").read_bytes()
        pid1 = (LOGS / "audio-run-1" / "player.pid").read_text().strip()
        for n in range(1, 10):
            folder = LOGS / f"audio-run-{n}"
            play = (folder / "play.log").read_bytes()
            pid = (folder / "player.pid").read_text().strip()
            proc, hear, rundir = hearing_run(play, pid, "notheard", taps["notheard"])
            out = proc.stdout.decode()
            if proc.returncode != 0 or "ans=notheard" not in out:
                raise SystemExit(f"run {n} hearing transition failed out={proc.stdout!r} err={proc.stderr!r}")
            if (rundir / "hearing").read_text().strip() != "notheard":
                raise SystemExit(f"run {n} hearing file missing")
            if (hear / "audio-run-1.heard").read_text().strip() != "notheard":
                raise SystemExit(f"run {n} per-run hearing missing")
            log = (hear / "menu.log").read_text()
            if "HEARING HOLD" not in log or "hit=notheard" not in log:
                raise SystemExit(f"run {n} missing hearing log: {log}")
        print("PACKAGED_TRANSITION nine 0099 logs reached NOT HEARD")

        for answer, xy in taps.items():
            proc, hear, rundir = hearing_run(play1, pid1, answer, xy)
            got = (rundir / "hearing").read_text().strip()
            if got != answer:
                raise SystemExit(f"hearing {answer} got {got!r} out={proc.stdout!r} err={proc.stderr!r}")
            log = (hear / "menu.log").read_text()
            if f"hit={answer}" not in log:
                raise SystemExit(f"missing tap log for {answer}: {log}")
        print("PACKAGED_HEARING heard notheard repeat skip")

        proc, hear, rundir = hearing_run(play1, pid1, "heard", taps["heard"], {"ZCD_STOP_FAIL": "1"})
        if "diag=FAIL" not in proc.stdout.decode():
            raise SystemExit(f"failed shutdown not classified FAIL: {proc.stdout!r} {proc.stderr!r}")
        if (rundir / "hearing").read_text().strip() != "heard":
            raise SystemExit("failed shutdown lost the hearing result")
        print("PACKAGED_SHUTDOWN_FAIL preserved hearing")

        stop_dir = Path(tempfile.mkdtemp(dir=temp))
        stop_run = stop_dir / "audio-run-1"
        stop_run.mkdir()
        (stop_run / "play.log").write_bytes(play1)
        stop_script = f"""
LOGROOT={stop_dir}
LOG=$LOGROOT/menu.log
: > "$LOG"
log() {{ echo "$*" >> "$LOG"; }}
rx_count() {{ echo 0; }}
record_pair() {{ :; }}
_func={func}
_rundir={stop_run}
_run=1
_player={pid1}
_play_rc=0
_audio_diag=STOP
run_live() {{
{path}
}}
run_live
echo "diag=$_audio_diag"
"""
        proc = run_bb(root, ["sh", "-c", stop_script], dict(env_base))
        if (stop_run / "hearing").read_text().strip() != "STOP":
            raise SystemExit(f"STOP did not skip hearing: {proc.stdout!r} {proc.stderr!r}")
        if (stop_dir / "menu.log").read_text().find("HEARING HOLD") >= 0:
            raise SystemExit("STOP still asked for hearing")
        print("PACKAGED_STOP skipped hearing")

        fail_dir = Path(tempfile.mkdtemp(dir=temp))
        fail_run = fail_dir / "audio-run-1"
        fail_run.mkdir()
        (fail_run / "play.log").write_bytes(b"")
        fail_script = f"""
LOGROOT={fail_dir}
LOG=$LOGROOT/menu.log
: > "$LOG"
log() {{ echo "$*" >> "$LOG"; }}
rx_count() {{ echo 0; }}
record_pair() {{ :; }}
_func={func}
_rundir={fail_run}
_run=1
_player={pid1}
_play_rc=0
_audio_diag=PASS
run_live() {{
{path}
}}
run_live
echo "diag=$_audio_diag"
"""
        proc = run_bb(root, ["sh", "-c", fail_script], dict(env_base), check=False)
        if "diag=FAIL" not in proc.stdout.decode():
            raise SystemExit(f"empty log was not FAIL: {proc.stdout!r} {proc.stderr!r}")
        if (fail_dir / "menu.log").read_text().find("HEARING HOLD") >= 0:
            raise SystemExit("empty log still asked for hearing")
        print("PACKAGED_EMPTY skipped hearing")

        stale = play1 + b"ZCD_PLAY pid=1 wav_frames=48000 rate=48000 channels=2 bits=16\n"
        gate_run(stale, pid1, b"FAIL")
        print("PACKAGED_STALE_AND_DUPLICATE rejected")

        live960 = (
            b"ZCD_PLAY pid=42 wav_frames=96000 rate=48000 channels=2 bits=16\n"
            b"ZCD_PLAY requested=96000 accepted=96000 discarded=0 retried=0\n"
            b"ZCD_PLAY writes=1 partials=0 zero_writes=0 xruns=0 prepares=1 restarts=0 regressions=0\n"
            b"ZCD_PLAY delay_first=0 delay_last=0 drain=OK timeout=0 stop=0\n"
            b"ZCD_PLAY result=OK\n"
        )
        env_base["EXPECT_FRAMES"] = "96000"
        gate_run(live960, "42", b"PASS")
        gate_run(live960.replace(b"wav_frames=96000", b"wav_frames=48000"), "42", b"FAIL")
        print("PACKAGED_96000 accepted two-second proof")
        print("PACKAGED_RUNTIME_OK")


if __name__ == "__main__":
    main()
