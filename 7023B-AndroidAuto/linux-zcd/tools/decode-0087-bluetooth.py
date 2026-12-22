#!/usr/bin/env python3
"""Read-only factory Bluetooth decode. Does not transmit UART bytes."""
from __future__ import annotations

import struct
from pathlib import Path

DESK = Path("/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/mod/desktop.mod.sec0.dec")
UART = Path("/work/f1c200s-linux-zcd/output/mcu-re/uart_com/uart_com.drv")


def strings(data: bytes, n: int = 4) -> list[tuple[int, str]]:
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
    if len(cur) >= n:
        out.append((start, cur.decode()))
    return out


def bl_dest(data: bytes, i: int) -> int | None:
    w = struct.unpack_from("<I", data, i)[0]
    if (w >> 28) != 0xE or ((w >> 24) & 0xF) != 0xB:
        return None
    imm = w & 0xFFFFFF
    if imm & 0x800000:
        imm -= 0x1000000
    return (i + 8 + (imm << 2)) & 0xFFFFFFFF


def main() -> None:
    desk = DESK.read_bytes()
    print(f"desktop.mod.sec0.dec size {len(desk)}")
    bt = desk.find(b"functions\\bluetooth\\dsk_bluetooth.c")
    print(f"dsk_bluetooth.c string {bt:#x}" if bt >= 0 else "dsk_bluetooth.c string missing")
    keys = (
        "bt", "BT", "Bluetooth", "pair", "CAR", "a2dp", "A2DP", "avrcp",
        "AVRCP", "hfp", "HFP", "phone", "call", "volume", "mute", "UART",
        "PIN", "connect",
    )
    print("strings:")
    for off, text in strings(desk):
        if any(k.lower() in text.lower() for k in keys):
            print(f"  {off:#x} {text}")

    ioctl = 0xEF9C
    print("ioctl sites near bluetooth file:")
    window_lo = max(0, bt - 0x2000) if bt >= 0 else 0
    window_hi = min(len(desk) - 4, bt + 0x4000) if bt >= 0 else len(desk) - 4
    for i in range(0, len(desk) - 3, 4):
        if bl_dest(desk, i) != ioctl:
            continue
        r1 = r2 = None
        for k in range(1, 10):
            off = i - 4 * k
            if off < 0:
                break
            w = struct.unpack_from("<I", desk, off)[0]
            if (w & 0xFFFFF000) == 0xE3A01000:
                r1 = w & 0xFF
            if (w & 0xFFFFF000) == 0xE3A02000:
                r2 = w & 0xFF
        if window_lo <= i <= window_hi or (r2 is not None and 0x80 <= r2 <= 0xA8):
            print(f"  {i:#x} ioctl={r1} cmd={None if r2 is None else hex(r2)}")

    if UART.exists():
        uart = UART.read_bytes()
        print(f"uart_com size {len(uart)}")
        for off, text in strings(uart):
            if "BT" in text or "UART" in text:
                print(f"  uart {off:#x} {text}")


if __name__ == "__main__":
    main()
