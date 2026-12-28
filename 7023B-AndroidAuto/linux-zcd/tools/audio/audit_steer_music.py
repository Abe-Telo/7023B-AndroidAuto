"""Read-only cross-check of factory steering data sections and music routing."""
import argparse
import lzma
from hashlib import sha256
from pathlib import Path
from struct import unpack_from

from audit_mcu_progress import APP, DESK, KEY, SPI, UART, module, require, target, word


def section(fs, entry, name, digest):
    code, packed = module(fs, entry, name, digest)
    offset, length, size, _, va = unpack_from("<5I", fs, entry + 0x40)
    blob = packed[offset:offset+length]
    opts = dict(id=lzma.FILTER_LZMA1, dict_size=word(blob, 1), lc=3, lp=0, pb=2)
    data = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[opts]).decompress(
        blob[5:], max_length=size)
    require(len(data) == size, name)
    return code, data, va


def branch(buf, pc, dest, opcode=0xeb):
    require(word(buf, pc) >> 24 == opcode and target(buf, pc) == dest, hex(pc))


def verify(spi):
    require(sha256(spi).hexdigest() == SPI, "wrong backup")
    fs = spi[316432:572432]
    a, data, base = section(spi[0x24400:], 0x438, b"app_root.axf", APP)
    k, kd, kb = section(fs, 0x468, b"key_ic.drv", KEY)
    d, _ = module(spi[0x24400:], 0x1228, b"desktop.mod", DESK)
    u, _ = module(fs, 0xa14, b"uart_com.drv", UART)
    icons = unpack_from("<24I", data, word(a, 0x8a65c)-base)
    keys = unpack_from("<9I", kd, word(k, 0x2c4)-kb)
    t = spi[0x277f54:0x277f54+1311536]
    names = {int.from_bytes(t[i-2:i], "little"): t[i:i+52].split(b"\0")[0]
             for i in range(0x54, 0x54+707*64, 64)}
    actions = "PREV MUTE NEXT VDEC POWER VADD HUNGUP ANSWER WHEEL_RESET".split()
    require(keys == (0x215, 0x224, 0x216, 0x20d, 0x26d, 0x20c, 0x218, 0x217, 0x223), "key table")
    for i, action in enumerate(actions):
        for j, suffix in ((i, ""), (i+12, "_SEL")):
            require(names[icons[j]] == f"SETTING_{action}{suffix}_BMP".encode(), action)
        pc = 0x8b960 + i*40 if i < 8 else 0x8baf0
        require(word(a, pc-4) == 0xe3a00000+i, "touch index")
        branch(a, pc, 0x8afb4)
        entry = 0x8afe8 + i*4
        branch(a, entry, 0x8b00c+i*28, 0xea)
        load = 0x8b010+i*28
        ins = word(a, load)
        if ins >> 12 in (0xe51f0, 0xe59f0):
            value = word(a, load+8+(1 if ins & 0x800000 else -1)*(ins & 4095))
        else:
            require(ins >> 12 == 0xe3a00, "expected mov")
            value = ((ins & 255)*0x100000001 >> (2*((ins >> 8) & 15))) & 0xffffffff
        require(value == keys[i], action)
        branch(a, load+4, 0x8a458)
    require(icons[8] == icons[10] == icons[11], "shared art")
    require(word(k, 0x1a8) == 0xe5cd1002 and word(k, 0x1e8) == 0xe3a0209d, "index")
    require(word(u, 0x2704) == 0xe3a0109d and word(u, 0x2720) == 0xe5c01006, "writer")
    branch(a, 0x8baa0, 0x8b3a4)
    branch(a, 0x8bac8, 0x8b29c)
    require(a[0x8b4b4:].startswith(b"steer_reset_key()"), "reset")
    require(word(a, 0x8b324) == 0xe3a00000 and word(a, 0x8b34c) == 0xe3540009, "clear")
    require(word(a, 0x8b368) == 0xe3a0009e and word(a, 0x8b36c) == 0xe12fff32, "reset request")
    branch(a, 0x8b370, 0x8b114)
    branch(a, 0x8b424, 0x8b114)
    require(word(a, 0x8b218) == 0xe3a01016 and word(k, 0xf4) == 0xe3a02048, "table copy")
    branch(a, 0x945e8, 0x9463c, 0x0a)
    require(spi[0x283cc] == 0, "logo flag")
    branch(a, 0x65974, 0x659fc, 0x0a)
    require(word(a, 0x65894) == 0xe1f00000, "desktop base")
    for pc, slot, arg, routine in ((0x65a0c, 0x600, 0x49, 0x8408), (0x65a1c, 0x628, 1, 0xd8fc)):
        require(word(a, pc) == 0xe5901000+slot and word(a, pc+4) == 0xe3a00000+arg
                and word(a, pc+8) == 0xe12fff31 and word(d, slot) == 0xe1f00000+routine, hex(pc))
    branch(d, 0x8480, 0x831c)
    branch(d, 0x8484, 0x83ac)
    require(word(d, 0x83e0) == 0xe3a01009, "modifier")
    branch(a, 0x1a728, 0x1a4d4)
    require(word(a, 0x1a208) == 0xc9f50 and word(a, 0x1a4dc) == 0xe5901600
            and word(a, 0x1a4e0) == 0xe3a00050 and word(a, 0x1a4f0) == 0xe3500002,
            "BT source then local status")
    branch(a, 0x1a4f4, 0x1a50c, 0x8a)
    require(word(a, 0x1a500) == 0xe3a00000 and word(a, 0x1a514) == 0xe3a00001, "BT request")
    print("STEER_MUSIC_OK")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("spi", type=Path)
    verify(parser.parse_args().spi.read_bytes())
