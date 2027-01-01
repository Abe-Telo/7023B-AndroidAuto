"""Replay extra KEY_IC frames against the panel service. No UART or SPI writes."""
import os
import subprocess
import sys
import tempfile
import time
from pathlib import Path

panel = sys.argv[1] if len(sys.argv) > 1 else str(Path(__file__).resolve().parent / "zcd-panel-svc")
root = tempfile.mkdtemp()
for stale in ("/tmp/zcd-ui-panel", "/tmp/zcd-ui-learning", "/tmp/zcd-ui-lights"):
    try:
        os.unlink(stale)
    except FileNotFoundError:
        pass
Path("/tmp/zcd-ui-learning").write_text("1\n")
now = int(time.monotonic() * 1000)
frames = [
    (16, 2, 0x00),
    (17, 2, 0x00),
    (16, 2, 0x02),
    (17, 2, 0x02),
    (16, 2, 0xF0),
    (17, 2, 0xF2),
    (16, 5, 0x00),
    (17, 5, 0x00),
    (16, 4, 0x12),
    (16, 0, 0x04),
    (17, 0, 0x04),
]
with open(root + "/mcu-events.log", "w") as f:
    for i, (cmd, kind, raw) in enumerate(frames):
        addr1, addr2 = (0xEF, 0x00) if kind == 4 else (0x00, 0x00)
        print(
            f"EV {i} t={now - 250 + 20 * i} time=00 cmd=0x{cmd:02x} len=6 "
            f"data={kind:02X} {addr1:02X} {addr2:02X} 00 00 {raw:02X}",
            file=f,
        )
subprocess.run([panel, "--dir", root], check=True)
trace = Path(root, "panel-rx.log").read_text()
actions = Path("/tmp/zcd-ui-panel").read_text() if Path("/tmp/zcd-ui-panel").exists() else ""
print(trace)
print(actions)
assert "type=2 raw=00 candidate=215 name=PREVIOUS" in trace
assert "type=2 raw=02 candidate=216 name=NEXT" in trace
assert "type=2 raw=F0 candidate=215 name=PREVIOUS" in trace
assert "type=2 raw=F2 candidate=216 name=NEXT" in trace
assert "candidate=22A name=POWER_CANDIDATE" in trace
assert "type=4" in trace and "name=IR_UNASSIGNED" in trace
assert "act 2 " not in actions and "act 4 " not in actions and "act 5 " not in actions
assert actions.count(" act ") == 1 and "act 0 4 216 short" in actions
print("PANEL_EXTRA_REPLAY_OK")
