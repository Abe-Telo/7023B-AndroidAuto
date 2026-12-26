#!/usr/bin/env python3
"""Find factory Bluetooth PIN send path and compute frames. Read-only."""
from __future__ import annotations

import struct
from pathlib import Path

APP = Path("/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/app_root.axf.sec0.dec")
OUT = Path("/work/f1c200s-linux-zcd/output/decode-0087-bluetooth-pin.txt")


def u32(data: bytes, i: int) -> int:
    return struct.unpack_from("<I", data, i)[0]


def checksum(length: int, cmd: int, payload: bytes) -> int:
    return (-(length + cmd + sum(payload))) & 0xFF


def frame(cmd: int, payload: bytes) -> str:
    body = bytes([0x55, 0xAA, len(payload), cmd]) + payload + bytes([checksum(len(payload), cmd, payload)])
    return " ".join(f"{b:02X}" for b in body)


def dump(data: bytes, start: int, end: int, lines: list[str]) -> None:
    for i in range(start, min(end, len(data) - 3), 4):
        w = u32(data, i)
        extra = ""
        op = (w >> 24) & 0xF
        if op in (0xA, 0xB):
            imm = w & 0xFFFFFF
            if imm & 0x800000:
                imm -= 0x1000000
            dest = (i + 8 + (imm << 2)) & 0xFFFFFFFF
            extra = f"  {'bl' if op == 0xB else 'b'} {dest:#x}"
        elif (w & 0x0FE00000) == 0x03A00000:
            extra = f"  mov r{(w >> 12) & 0xF}, #{w & 0xFF:#x}"
        elif (w & 0x0E500000) == 0x04100000:
            extra = f"  ldr r{(w >> 12) & 0xF}, [r{(w >> 16) & 0xF}, #{w & 0xFFF:#x}]"
        elif w in (0xE12FFF30, 0xE12FFF31, 0xE12FFF32):
            extra = f"  blx r{w & 0xF}"
        elif (w & 0x0FFF0000) == 0x028F0000:
            imm8 = w & 0xFF
            rot = ((w >> 8) & 0xF) * 2
            imm = ((imm8 >> rot) | (imm8 << (32 - rot))) & 0xFFFFFFFF if rot else imm8
            extra = f"  add r{(w >> 12) & 0xF}, pc -> {i + 8 + imm:#x}"
        lines.append(f"{i:06x}: {w:08x}{extra}")


def main() -> None:
    app = APP.read_bytes()
    lines: list[str] = []
    for needle in (b"bt_pw", b"0000", b"bt_name", b"bt_para", b"CAR-KIT"):
        i = 0
        lines.append(f"find {needle!r}:")
        while True:
            j = app.find(needle, i)
            if j < 0:
                break
            lines.append(f"  {j:#x}")
            i = j + 1

    bt_pw = app.find(b"bt_pw")
    lines.append(f"bt_pw {bt_pw:#x}")
    # find add-pc to bt_pw
    if bt_pw >= 0:
        for i in range(0, len(app) - 3, 4):
            w = u32(app, i)
            if (w & 0x0FFF0000) != 0x028F0000:
                continue
            imm8 = w & 0xFF
            rot = ((w >> 8) & 0xF) * 2
            imm = ((imm8 >> rot) | (imm8 << (32 - rot))) & 0xFFFFFFFF if rot else imm8
            dest = i + 8 + imm
            if dest == bt_pw:
                lines.append(f"  add-pc {i:#x} -> bt_pw")
                dump(app, max(0, i - 0x40), i + 0x80, lines)

    lines.append("computed frames, not transmitted:")
    for cmd in (0x85, 0x86, 0x87, 0x88, 0x8A, 0x8B, 0x8F, 0x90, 0x91, 0x92, 0x93, 0x94):
        lines.append(f"  payload0 {cmd:#x} {frame(cmd, bytes([0]))}")
    name = b"CAR-KIT"
    lines.append(f"  0x95 CAR-KIT {frame(0x95, name)}")
    pin = b"0000"
    lines.append(f"  candidate pin {frame(0x95, pin)}")

    # 0x8C / 0x8D callers already known; dump 0x127c0 and 0x1283c again with nearby strings
    lines.append("==== 0x8C/0x8D/0x8F helper 0x127c0 ====")
    dump(app, 0x127C0, 0x12880, lines)

    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"wrote {OUT}")


if __name__ == "__main__":
    main()
