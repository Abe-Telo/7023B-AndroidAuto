"""Replay the menu decision on copied 0099 logs with restricted host utilities."""
from pathlib import Path
import os
import subprocess
import sys
import tempfile

root = Path(sys.argv[1])
menu = Path(__file__).with_name("zcd-menu.sh").read_text()
live = menu[menu.index("run_audio() {"):]
start = live.index('if [ "$_audio_diag" != STOP ]; then', live.index('log "PLAYBACK completion'))
gate = live[start:live.index('ZCD_PLAYER_PID=', start)]
with tempfile.TemporaryDirectory() as temp:
    d = Path(temp)
    for name in ("grep", "sed"):
        (d / name).symlink_to("/usr/bin/" + name)
    # Host grep/sed stay on this restricted PATH check. Packaged BusyBox
    # replay is replay_packaged_hearing.py and must not use host tools.

    def run(data, pid, expect, rc="0"):
        (d / "play.log").write_bytes(data)
        env = dict(
            PATH=temp,
            _audio_diag="PASS",
            _play_rc=rc,
            _player=pid,
            _rundir=temp,
            EXPECT_FRAMES="48000",
        )
        p = subprocess.run(
            ["/bin/sh", "-c", 'log() { :; }\n' + gate + 'echo "$_audio_diag"'],
            env=env,
            capture_output=True,
            check=True,
        )
        if p.stderr or p.stdout.strip() != expect:
            raise ValueError((pid, p.stdout, p.stderr))

    for n in range(1, 10):
        folder = root / f"audio-run-{n}"
        data = (folder / "play.log").read_bytes()
        pid = (folder / "player.pid").read_text().strip()
        run(data, pid, b"PASS")
        run(data, pid, b"FAIL", "1")
        run(data, "0", b"FAIL")
        run(data + data, pid, b"FAIL")
        run(data.replace(b"drain=OK", b"drain=FAIL"), pid, b"FAIL")
        run(data.replace(b"accepted=48000", b"accepted=1024"), pid, b"FAIL")
        run(data.replace(b"xruns=0", b"xruns=1"), pid, b"FAIL")
print("9 original verdicts passed, 54 negative cases rejected without tail")
