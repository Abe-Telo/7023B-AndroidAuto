#!/usr/bin/env python3
"""Read-only: locate uart_com MOpen and factory UART index."""
from __future__ import annotations

import struct
from pathlib import Path

UART = Path("/work/f1c200s-linux-zcd/output/mcu-re/uart_com/uart_com.drv")
LOW = Path("/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/uart.drv.sec0.dec")
APP = Path("/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/app_root.axf.sec0.dec")


def elf_exec(data: bytes) -> tuple[int, int, int]:
    if data[:4] != b"\x7fELF":
        return 0, 0, len(data)
    e_shoff = struct.unpack_from("<I", data, 32)[0]
    e_shentsize = struct.unpack_from("<H", data, 46)[0]
    e_shnum = struct.unpack_from("<H", data, 48)[0]
    e_shstrndx = struct.unpack_from("<H", data, 50)[0]
    shstr = e_shoff + e_shstrndx * e_shentsize
    shstr_off = struct.unpack_from("<I", data, shstr + 16)[0]
    for i in range(e_shnum):
        sh = e_shoff + i * e_shentsize
        name_off = struct.unpack_from("<I", data, sh)[0]
        name = data[shstr_off + name_off :].split(b"\x00", 1)[0]
        addr = struct.unpack_from("<I", data, sh + 12)[0]
        off = struct.unpack_from("<I", data, sh + 16)[0]
        size = struct.unpack_from("<I", data, sh + 20)[0]
        if name == b"EXEC_MOD" or (addr == 0xE2800000 and size > 1000):
            return off, addr, size
    return 0, 0, len(data)


def dump(blob: bytes, start: int, count: int, base: int) -> None:
    for i in range(start, min(len(blob), start + count * 4), 4):
        w = struct.unpack_from("<I", blob, i)[0]
        print(f"{base + i:08x}: {w:08x}")


def add_pc(w: int, i: int, base: int) -> int | None:
    if (w & 0x0FFF0000) not in (0x028F0000, 0x024F0000):
        return None
    imm = w & 0xFF
    rot = ((w >> 8) & 0xF) * 2
    if rot:
        imm = ((imm >> rot) | (imm << (32 - rot))) & 0xFFFFFFFF
    pc = base + i + 8
    return pc + imm if (w & 0x0FFF0000) == 0x028F0000 else pc - imm


def ldr_pc(w: int, i: int, base: int) -> int | None:
    if (w & 0x0E5F0000) not in (0x041F0000, 0x051F0000):
        return None
    imm = w & 0xFFF
    pc = base + i + 8
    return pc + imm if (w & 0x00800000) else pc - imm


def main() -> None:
    raw = UART.read_bytes()
    off, addr, size = elf_exec(raw)
    print(f"EXEC_MOD file={off:#x} vaddr={addr:#x} size={size:#x}")
    blob = raw[off : off + size]

    targets = {
        addr + 0x1190: "UART0",
        addr + 0x11A0: "UART1",
        addr + 0x11B0: "UART2",
        addr + 0x11A8: "already-used-wrong",
        addr + 0x11E4: "Open UART Dev File Failed",
        addr + 0x11A8: "uart com already used",
        addr + 0x1238: "UART_COM-fileoff-maybe",
    }
    # recompute string vaddrs from blob
    for s in (b"b:\\BUS\\UART0", b"b:\\BUS\\UART1", b"b:\\BUS\\UART2", b"Open UART Dev File Failed", b"uart com already used", b"uart_com_drv.bdrate"):
        i = blob.find(s)
        print(f"  string {s!r} vaddr {addr + i:#x}" if i >= 0 else f"  missing {s!r}")

    print("==== pc-relative refs to UART device strings ====")
    uart_vas = []
    for s in (b"b:\\BUS\\UART0", b"b:\\BUS\\UART1", b"b:\\BUS\\UART2", b"Open UART Dev File Failed", b"uart com already used"):
        i = blob.find(s)
        if i >= 0:
            uart_vas.append((addr + i, s.decode()))
    wanted = {va for va, _ in uart_vas}
    for i in range(0, len(blob) - 4, 4):
        w = struct.unpack_from("<I", blob, i)[0]
        dest = add_pc(w, i, addr) or ldr_pc(w, i, addr)
        if dest in wanted:
            print(f"  {addr + i:08x} -> {dest:08x}")
            dump(blob, max(0, i - 48), 28, addr)

    print("==== literal pool words equal to UART string vaddrs ====")
    for va, name in uart_vas:
        needle = struct.pack("<I", va)
        start = 0
        while True:
            j = blob.find(needle, start)
            if j < 0:
                break
            print(f"  {name} literal at {addr + j:08x}")
            start = j + 1

    print("==== module header words ====")
    dump(blob, 0, 32, addr)

    print("==== bt_pw add-pc in app_root ====")
    app = APP.read_bytes()
    pw = app.find(b"bt_pw")
    print(f"  bt_pw at {pw:#x}")
    for i in range(0, len(app) - 4, 4):
        w = struct.unpack_from("<I", app, i)[0]
        dest = add_pc(w, i, 0)
        if dest == pw:
            print(f"  {i:08x}")
            dump(app, max(0, i - 16), 24, 0)

    if LOW.exists():
        low = LOW.read_bytes()
        print("==== uart.drv.sec0.dec strings ====")
        cur = bytearray()
        start = 0
        for i, b in enumerate(low + b"\x00"):
            if 32 <= b < 127:
                if not cur:
                    start = i
                cur.append(b)
            else:
                if len(cur) >= 4:
                    print(f"  {start:08x} {cur.decode()}")
                cur = bytearray()


if __name__ == "__main__":
    main()
