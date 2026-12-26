#!/usr/bin/env python3
"""Read-only factory Bluetooth payload decode. Does not transmit UART bytes."""
from __future__ import annotations

import struct
from pathlib import Path

ROOT = Path("/work")
DESK = ROOT / "wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/mod/desktop.mod.sec0.dec"
APP = ROOT / "wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/app_root.axf.sec0.dec"
INIT = ROOT / "wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/init.axf.sec0.dec"
UART = ROOT / "f1c200s-linux-zcd/output/mcu-re/uart_com/uart_com.drv"
OUT = ROOT / "f1c200s-linux-zcd/output/decode-0087-bluetooth-full.txt"

BT_CMDS = set(range(0x80, 0xA9))


def u32(data: bytes, i: int) -> int:
    return struct.unpack_from("<I", data, i)[0]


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
    w = u32(data, i)
    if (w >> 28) != 0xE or ((w >> 24) & 0xF) != 0xB:
        return None
    imm = w & 0xFFFFFF
    if imm & 0x800000:
        imm -= 0x1000000
    return (i + 8 + (imm << 2)) & 0xFFFFFFFF


def is_mov_imm(w: int) -> tuple[int, int] | None:
    # MOV Rd, #imm8 rotated. ARM data processing, opcode MOV, I=1.
    if (w & 0x0FE00000) != 0x03A00000:
        return None
    rd = (w >> 12) & 0xF
    imm8 = w & 0xFF
    rot = ((w >> 8) & 0xF) * 2
    val = ((imm8 >> rot) | (imm8 << (32 - rot))) & 0xFFFFFFFF if rot else imm8
    return rd, val


def is_ldr_pc(w: int) -> tuple[int, int] | None:
    # LDR Rd, [PC, #imm]
    if (w & 0x0F7F0000) != 0x051F0000 and (w & 0x0F7F0000) != 0x059F0000:
        return None
    rd = (w >> 12) & 0xF
    imm = w & 0xFFF
    add = (w >> 23) & 1
    return rd, (imm if add else -imm)


def recover_regs(data: bytes, call: int, lookback: int = 16) -> dict[int, int]:
    regs: dict[int, int] = {}
    for k in range(1, lookback + 1):
        off = call - 4 * k
        if off < 0:
            break
        w = u32(data, off)
        mov = is_mov_imm(w)
        if mov:
            rd, val = mov
            if rd not in regs:
                regs[rd] = val
            continue
        ldr = is_ldr_pc(w)
        if ldr:
            rd, disp = ldr
            lit = off + 8 + disp
            if 0 <= lit <= len(data) - 4 and rd not in regs:
                regs[rd] = u32(data, lit)
    return regs


def checksum(length: int, cmd: int, payload: bytes) -> int:
    s = (length + cmd + sum(payload)) & 0xFF
    return (-s) & 0xFF


def frame(cmd: int, payload: bytes) -> str:
    length = len(payload)
    chk = checksum(length, cmd, payload)
    body = bytes([0x55, 0xAA, length, cmd]) + payload + bytes([chk])
    return " ".join(f"{b:02X}" for b in body)


def find_ioctl_fn(data: bytes) -> int | None:
    # Previous decode used 0xEF9C. Confirm by counting BL targets near UART_COM open.
    return 0xEF9C if len(data) > 0xEFA0 else None


def dump_window(data: bytes, start: int, end: int, lines: list[str]) -> None:
    start = max(0, start & ~3)
    end = min(len(data) - 3, end)
    for i in range(start, end, 4):
        w = u32(data, i)
        extra = ""
        dest = bl_dest(data, i)
        if dest is not None:
            extra = f"  bl {dest:#x}"
        mov = is_mov_imm(w)
        if mov:
            extra = f"  mov r{mov[0]}, #{mov[1]} ({mov[1]:#x})"
        ldr = is_ldr_pc(w)
        if ldr:
            rd, disp = ldr
            lit = i + 8 + disp
            val = u32(data, lit) if 0 <= lit <= len(data) - 4 else None
            extra = f"  ldr r{rd}, [{lit:#x}] = {None if val is None else hex(val)}"
        lines.append(f"  {i:06x}: {w:08x}{extra}")


def decode_file(name: str, data: bytes, lines: list[str], ioctl: int | None) -> None:
    lines.append(f"==== {name} size {len(data)} ====")
    keys = (
        "bt", "BT", "Bluetooth", "bluetooth", "pair", "CAR-KIT", "CAR KIT",
        "a2dp", "A2DP", "avrcp", "AVRCP", "hfp", "HFP", "phone", "call",
        "volume", "mute", "UART_COM", "PIN", "connect", "disconnect",
        "dsk_bluetooth", "open bt",
    )
    lines.append("strings:")
    for off, text in strings(data):
        if any(k.lower() in text.lower() for k in keys):
            lines.append(f"  {off:#x} {text}")

    lines.append("immediate Bluetooth-range command bytes:")
    for i in range(0, len(data) - 3, 4):
        mov = is_mov_imm(u32(data, i))
        if mov and mov[1] in BT_CMDS:
            lines.append(f"  {i:#x} mov r{mov[0]}, #{mov[1]:#x}")

    if ioctl is None:
        return
    lines.append(f"ioctl BL sites to {ioctl:#x}:")
    for i in range(0, len(data) - 3, 4):
        if bl_dest(data, i) != ioctl:
            continue
        regs = recover_regs(data, i)
        r1 = regs.get(1)
        r2 = regs.get(2)
        r3 = regs.get(3)
        cmdish = None
        if r2 is not None and r2 in BT_CMDS:
            cmdish = r2
        elif r1 is not None and r1 in BT_CMDS:
            cmdish = r1
        if cmdish is None and not (r1 is not None and r1 <= 20):
            continue
        payload = None
        if r3 is not None and r3 <= 0xFF:
            payload = bytes([r3])
        frame_s = ""
        if cmdish is not None and payload is not None:
            frame_s = " frame " + frame(cmdish, payload)
        elif cmdish is not None and r1 == 2:
            # ioctl 2 often uses r3 as payload pointer or immediate
            pass
        lines.append(
            f"  {i:#x} ioctl={None if r1 is None else hex(r1)} "
            f"r2={None if r2 is None else hex(r2)} "
            f"r3={None if r3 is None else hex(r3)}{frame_s}"
        )


def decode_uart_ioctl_table(uart: bytes, lines: list[str]) -> None:
    lines.append("==== uart_com ioctl jump table ====")
    # MIoctl at 0xE2801938, cmp r1, #16, addls pc, pc, r1 lsl 2
    base = 0xE2801938
    # file offset = vaddr - 0xE2800000 for this ELF? The unpacked drv may be ELF.
    # Use the disassembly-known mapping: file offset equals vaddr low 16 bits if
    # the unpacked image starts at 0. Check ELF.
    if uart[:4] == b"\x7fELF":
        e_phoff = struct.unpack_from("<I", uart, 28)[0]
        e_phentsize = struct.unpack_from("<H", uart, 42)[0]
        e_phnum = struct.unpack_from("<H", uart, 44)[0]
        lines.append(f"ELF phnum {e_phnum}")
        load = None
        for n in range(e_phnum):
            off = e_phoff + n * e_phentsize
            p_type, p_offset, p_vaddr, _, p_filesz, _, _, _ = struct.unpack_from(
                "<IIIIIIII", uart, off
            )
            lines.append(
                f"  ph {n} type {p_type} off {p_offset:#x} vaddr {p_vaddr:#x} filesz {p_filesz:#x}"
            )
            if p_type == 1 and load is None:
                load = (p_offset, p_vaddr)
        if load is None:
            return
        p_offset, p_vaddr = load

        def va_to_off(va: int) -> int:
            return p_offset + (va - p_vaddr)

    else:
        def va_to_off(va: int) -> int:
            return va - 0xE2800000

    ioctl_off = va_to_off(0xE2801938)
    lines.append(f"MIoctl file {ioctl_off:#x}")
    dump_window(uart, ioctl_off, ioctl_off + 0x70, lines)
    # jump table starts at 0xE2801954
    table = va_to_off(0xE2801954)
    lines.append("ioctl destinations:")
    for n in range(0, 17):
        w = u32(uart, table + 4 * n)
        dest = bl_dest(uart, table + 4 * n)  # B encoding same as BL without link bit? B is 0xEA
        if (w >> 24) == 0xEA:
            imm = w & 0xFFFFFF
            if imm & 0x800000:
                imm -= 0x1000000
            dest = (0xE2801954 + 4 * n + 8 + (imm << 2)) & 0xFFFFFFFF
        lines.append(f"  ioctl {n} -> {None if dest is None else hex(dest)}")


def main() -> None:
    lines: list[str] = []
    desk = DESK.read_bytes()
    ioctl = find_ioctl_fn(desk)
    decode_file("desktop.mod.sec0.dec", desk, lines, ioctl)
    if APP.exists():
        decode_file("app_root.axf.sec0.dec", APP.read_bytes(), lines, None)
    if INIT.exists():
        decode_file("init.axf.sec0.dec", INIT.read_bytes(), lines, None)
    uart = UART.read_bytes()
    decode_uart_ioctl_table(uart, lines)
    lines.append("uart_com strings:")
    for off, text in strings(uart):
        lines.append(f"  {off:#x} {text}")

    # Detailed desktop windows around recovered ioctl 2 Bluetooth sends.
    bt = desk.find(b"functions\\bluetooth\\dsk_bluetooth.c")
    lines.append(f"dsk_bluetooth.c {bt:#x}")
    if bt >= 0:
        lines.append("desktop window around dsk_bluetooth.c:")
        dump_window(desk, bt - 0x1800, bt + 0x200, lines)

    OUT.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"wrote {OUT} lines {len(lines)}")


if __name__ == "__main__":
    main()
