#!/usr/bin/env python3
"""Replay stale zcd-ui-touch.live handling to show release/down retention bugs."""
from __future__ import annotations

import tempfile
from pathlib import Path


def loop_reads_legacy(phase: str, x: int, y: int, *, pressing: bool, iterations: int = 34) -> int:
    """Pre-repair model: stale live file re-triggers dirty every loop."""
    dirty_renders = 0
    g_pressing = pressing
    with tempfile.TemporaryDirectory() as tmp:
        live_path = Path(tmp) / "zcd-ui-touch.live"
        live_path.write_text(f"{phase} {x} {y}\n", encoding="utf-8")
        for _ in range(iterations):
            dirty = 0
            if live_path.is_file():
                parts = live_path.read_text(encoding="utf-8").split()
                if len(parts) == 3:
                    p = parts[0]
                    if p in ("down", "move"):
                        if not g_pressing:
                            g_pressing = True
                            dirty = 1
                    elif p == "up":
                        g_pressing = 0
                        dirty = 1
            if dirty:
                dirty_renders += 1
    return dirty_renders


def loop_reads(phase: str, x: int, y: int, *, pressing: bool, iterations: int = 34) -> tuple[int, bool]:
    """Post-repair model: unlink live snapshot after one read."""
    dirty_renders = 0
    g_pressing = pressing
    live_path = None
    with tempfile.TemporaryDirectory() as tmp:
        live_path = Path(tmp) / "zcd-ui-touch.live"
        live_path.write_text(f"{phase} {x} {y}\n", encoding="utf-8")
        for _ in range(iterations):
            dirty = 0
            if live_path.is_file():
                parts = live_path.read_text(encoding="utf-8").split()
                if len(parts) == 3:
                    p, lx, ly = parts[0], int(parts[1]), int(parts[2])
                    if p in ("down", "move"):
                        if not g_pressing:
                            g_pressing = True
                            dirty = 1
                    elif p == "up":
                        if g_pressing:
                            g_pressing = 0
                            dirty = 1
                    live_path.unlink(missing_ok=True)
                else:
                    live_path.unlink(missing_ok=True)
            if dirty:
                dirty_renders += 1
    return dirty_renders, g_pressing


def main() -> int:
    legacy_up = loop_reads_legacy("up", 100, 200, pressing=False, iterations=34)
    stale_up, _ = loop_reads("up", 100, 200, pressing=False, iterations=34)
    stale_down, pressing_after = loop_reads("down", 50, 50, pressing=False, iterations=34)
    print(f"legacy_stale_up_renders={legacy_up} (bug: expect >>1)")
    print(f"stale_up_renders={stale_up} (expect 0)")
    print(f"stale_down_renders={stale_down} pressing_end={pressing_after} (expect 1 True)")
    ok = stale_up == 0 and stale_down == 1 and pressing_after
    print("TOUCH_LIVE_REPLAY_OK" if ok else "TOUCH_LIVE_REPLAY_FAIL")
    return 0 if ok else 1


if __name__ == "__main__":
    raise SystemExit(main())