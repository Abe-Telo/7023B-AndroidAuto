#!/usr/bin/env python3
"""Map app_root calls through the desktop Bluetooth export table. Read-only."""
from __future__ import annotations

import struct
from pathlib import Path

DESK = Path("/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/mod/desktop.mod.sec0.dec")
APP = Path("/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/app_root.axf.sec0.dec")
OUT = Path("/work/f1c200s-linux-zcd/output/decode-0087-bluetooth-ui.txt")

NAMES = {
    0x86DC: "get_mode ioctl9",
    0x8754: "get_source ioctl8",
    0x87CC: "get_buf ioctl10",
    0x8848: "get_buf ioctl11",
    0x895C: "bt_opened",
    0x8974: "send 0x87 payload0",
    0x8994: "send 0x85 payload0",
    0x89B4: "send 0x86 payload0",
    0x89D4: "send 0x8F payload0",
    0x89F4: "send 0x8D caller",
    0x8A14: "send 0x8C caller",
    0x8A34: "send 0x93 payload0",
    0x8A54: "send 0x93 payload0",
    0x8A74: "send 0x90 payload0",
    0x8A94: "send 0x92 payload0",
    0x8AB4: "send 0x91 payload0",
    0x8AD4: "send 0x91 payload0",
    0x8AF4: "send 0x91 payload0",
    0x8B14: "check_open only",
    0x8B28: "send 0x88 if mode!=5",
    0x8B68: "send 0x88 if mode==5",
    0x8BA8: "send 0x8B payload0",
    0x8BC8: "send 0x8A payload0",
    0x8BE8: "check_open only",
    0x8BFC: "send 0x95 caller",
    0x8C1C: "check_open only",
    0x8C30: "check_open only",
    0x8C44: "check_open only",
    0x8C58: "check_open only",
    0x8C6C: "store flag",
    0x8C7C: "flag==1",
    0x8C94: "store flag2",
    0x8CA4: "flag2==1",
    0x8CBC: "ioctl12",
    0x8D24: "ioctl13",
    0x8D64: "ioctl15",
    0xD00C: "ioctl2 send helper",
    0xD060: "ioctl14 copy6",
}


def u32(data: bytes, i: int) -> int:
    return struct.unpack_from("<I", data, i)[0]


def strings(data: bytes, n: int = 4):
    out = []
    cur = bytearray()
    start = 0
    for i, b in enumerate(data):
        if 32 <= b < 127:
            if not cur:
                start = i
            cur.append(b)
        else:
            if len(cur) >= n:
                out.append((start, cur.decode()))
            cur = bytearray()
    return out


def nearest(strs, off, window=0x400):
    best = None
    for s, text in strs:
        d = abs(s - off)
        if d <= window and (best is None or d < best[0]):
            best = (d, s, text)
    return best


def main() -> None:
    desk = DESK.read_bytes()
    app = APP.read_bytes()
    app_strs = strings(app)
    lines: list[str] = []

    slots = {}
    lines.append("desktop export slots 0x600-0x720:")
    for off in range(0x600, 0x724, 4):
        w = u32(desk, off)
        low = w & 0xFFFF
        name = NAMES.get(low, "")
        if w:
            lines.append(f"  slot {off:#x} -> {w:#x} {name}")
        if low in NAMES:
            slots[off] = (low, NAMES[low])

    lines.append("app_root calls through those slots:")
    for i in range(0, len(app) - 7, 4):
        w = u32(app, i)
        # ldr rd, [rn, #imm]
        if (w & 0x0E500000) != 0x04100000:
            continue
        if ((w >> 20) & 1) == 0:
            continue  # not load? bit 20 is L. LDR has L=1 so bit20 set: 0x041 vs 0x040
        imm = w & 0xFFF
        if imm not in slots:
            continue
        rd = (w >> 12) & 0xF
        rn = (w >> 16) & 0xF
        # look ahead for blx rd
        call = None
        for k in range(1, 6):
            nw = u32(app, i + 4 * k)
            if nw == (0xE12FFF30 | rd):
                call = i + 4 * k
                break
        if call is None:
            continue
        # recover r0 immediate just before call
        r0 = None
        for k in range(1, 8):
            pw = u32(app, call - 4 * k)
            if (pw & 0x0FE0F000) == 0x03A00000:
                r0 = pw & 0xFF
                break
        near = nearest(app_strs, i)
        near_s = "" if near is None else f" near {near[1]:#x}:{near[2]}"
        lines.append(
            f"  {i:#x} ldr r{rd},[r{rn},#{imm:#x}] blx {call:#x} "
            f"{slots[imm][1]} r0imm={None if r0 is None else hex(r0)}{near_s}"
        )

    # Also catch add-pc / ldr literal patterns that load the slot then blx.
    lines.append("app_bt window calls already listed above if present")

    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"wrote {OUT} lines {len(lines)}")


if __name__ == "__main__":
    main()
