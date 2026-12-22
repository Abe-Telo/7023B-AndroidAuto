#!/usr/bin/env python3
"""Read-only: compare keypad store buffers with the 0x8C send buffer."""
from __future__ import annotations

import struct
from pathlib import Path

APP = Path("/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/app_root.axf.sec0.dec")


def word(data: bytes, off: int) -> int:
    return struct.unpack_from("<I", data, off)[0]


def main() -> None:
    app = APP.read_bytes()
    print(f"0x8C helper flag ptr {word(app, 0x12CA4):#x}")
    print(f"0x8C helper send ptr {word(app, 0x12868 + 8 + 0x434):#x}")
    # 0x12868 ldr r0, [pc, #0x434]; pc=0x12870; dest=0x12ca4
    print(f"send literal {0x12870 + 0x434:#x} {word(app, 0x12870 + 0x434):#x}")

    sites = [
        (0x164E0, 0x45C, "digit1 second store"),
        (0x164C0, 0x478, "digit1 first store"),
        (0x165B4, 0x388, "digit2"),
        (0x16C70, None, "digit0"),
        (0x17100, None, "star"),
        (0x17020, None, "hash"),
    ]
    for addr, imm, name in sites:
        w = word(app, addr)
        if (w & 0x0F7F0000) != 0x051F0000:
            print(f"{name} {addr:#x} not ldr pc: {w:08x}")
            continue
        imm = w & 0xFFF
        dest = addr + 8 + imm if (w & 0x00800000) else addr + 8 - imm
        print(f"{name} ldr at {addr:#x} -> {dest:#x} value {word(app, dest):#x}")

    print("==== 0x8D helper buffers ====")
    for addr in (0x127C8, 0x127D4, 0x12800, 0x12818, 0x12824):
        w = word(app, addr)
        print(f"  {addr:#x} {w:08x}")
        if (w & 0x0F7F0000) == 0x051F0000:
            imm = w & 0xFFF
            dest = addr + 8 + imm if (w & 0x00800000) else addr + 8 - imm
            print(f"    -> {dest:#x} {word(app, dest):#x}")


if __name__ == "__main__":
    main()
