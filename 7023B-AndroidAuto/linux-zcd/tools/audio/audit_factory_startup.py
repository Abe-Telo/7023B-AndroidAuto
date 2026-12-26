"""Offline, hash-pinned startup and status audit for the 7023B backup."""
import argparse
from collections import Counter
from hashlib import sha256
import lzma
from pathlib import Path
from struct import unpack_from

from audit_factory_audio import check, verified, word
from audit_standby import sequence
from audit_uart_variants import identify


def expand(blob, size, digest):
    check(blob[0] == 0x5d, "unexpected LZMA properties")
    options = dict(id=lzma.FILTER_LZMA1, dict_size=word(blob, 1), lc=3, lp=0, pb=2)
    data = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[options]).decompress(
        blob[5:], max_length=size)
    check(len(data) == size and sha256(data).hexdigest() == digest, "section mismatch")
    return data


def module(fs, offset, name, digest):
    pos, length, _, entry, flags, nlen, extra = unpack_from("<III4H", fs, offset)
    check(fs[offset+20:offset+20+nlen] == name and flags == 6, "MINFS directory")
    start, n, size = unpack_from("<III", fs, offset+entry-extra)
    data = expand(fs[pos+start:pos+start+n], size, digest)
    return data, fs[pos:pos+length]


def shell_config(fs):
    shell, packed = module(fs, 0x26c, b"shell.zgj",
        "34694164295e97cd62e9ff9d6814ed69e76ecfd4fc5282b1887c01cf48bc291a")
    check(packed[-36:-28] == b"ePDK.exf" and word(packed, len(packed)-12) == 0xabc,
          "shell executable entry")
    sequence(shell, 0xabc, 0xe92d40f8, 0xe3a03001, 0xe3a02000, 0xe3a01000)
    for pc, name in ((0xacc, b"uart"), (0xae8, b"uart_com"), (0xb04, b"key_ic"),
                     (0xcbc, b"AuxDevice"), (0xcd8, b"fm")):
        ins = word(shell, pc)
        check(ins >> 12 == 0xe28f0, "expected ADD r0, pc")
        shift = 2*((ins >> 8) & 15)
        delta = ((ins & 255) * 0x100000001 >> shift) & 0xffffffff
        check(shell[pc+8+delta:].startswith(b"\\drv\\" + name + b".drv\0"), "driver path")
        sequence(shell, pc+4, 0xef000e00)
    sequence(shell, 0xadc, 0xe3a03001, 0xe3a01002, 0xe59f211c)
    sequence(shell, 0xc08, 460800)
    sequence(shell, 0xd88, 0xebfffd00)
    sequence(shell, 0xdac, 0xebfffd16)
    check(shell[0x290:].startswith(b"C:\\startup.esh\0"), "startup path")
    check(b"startx" in fs[26528:26528+1184].splitlines(), "startup script")
    print("Shell entry ABC requests UART, UART_COM(port=2, baud=460800), KEY_IC before startx")


def kernel_dispatch(spi, uart):
    k = expand(spi[169560:169560+144082], 394672,
        "06e708421ef6292d5e493a64fdb84f89fbae0e74e351abbd4ec3f578055319c1")
    sequence(k, 0x5d65c, 0xe59f211c, 0xe2013cff, 0xe7922323, 0xe20130ff, 0xe7922103)
    base = 0xc2000000
    table = word(k, 0x5d780)-base
    group = word(k, table+4*0xe)-base
    check(word(k, group)-base == 0x159ac, "SVC E00")
    sequence(k, 0x159bc, 0xe1a07002, 0xe1a06001)
    sequence(k, 0x15a08, 0xe24f10ac, 0xe9840101, 0xe584100c, 0xe5845010, 0xe5c50000)
    sequence(k, 0x15a28, 0xe5856084, 0xe1a00004, 0xe5857088)
    sequence(k, 0x1598c, 0xe5941084, 0xe5942088, 0xe2840001, 0xebffff29)
    sequence(k, 0x1564c, 0xe1a0a002, 0xe1a09001)
    sequence(k, 0x157d4, 0xe59f12f8, 0xe1a0300a, 0xe1a02009, 0xe1a00004, 0xebfff0de)
    sequence(k, 0x15ad4, 0xffff0000)
    sequence(k, 0x11b70, 0xe1a06002, 0xe1a07003)
    for pc in (0x11b90, 0x11bc4):
        sequence(k, pc, 0xe1a03007, 0xe1a02006, 0xe1a01005, 0xe590c050, 0xe1a00004, 0xe12fff3c)
    sequence(uart, 0x1f34, 0xe3710801, 0xe1a07003, 0xe3a06000, 0xe1a05002, 0x0a000009)
    sequence(uart, 0x1fbc, 0xe3550002, 0x1a000003, 0xe28f10f4, 0xe28f0f45, 0xeb00042f)
    check(uart[0x20e4:].startswith(b"b:\\BUS\\UART2\0"), "port 2")
    sequence(uart, 0x2038, 0x051f020c, 0x0584081c, 0x1584781c, 0xebffff3b)
    sequence(uart, 0x1d64, 0xe594381c, 0xe5940010, 0xe3530000, 0x059f30bc,
             0xe3a02000, 0xe3a01000, 0xeb0004e8)
    sequence(uart, 0x1e34, 115200, 0xe280100c)
    print("SVC E00 -> 159AC -> 15964 -> 15644 -> 11B64 -> V7.33 UART2 nonzero baud path")


def status(fs, uart, app):
    key, packed = module(fs, 0x468, b"key_ic.drv",
        "d9b830883d15ce3993b9c0918558e5ddcbefe7217ca74975eefee5371de65268")
    check(word(packed, len(packed)-28) == 0xe0a00aa4, "KEY_IC init")
    sequence(key, 0xac8, 0xea000380)
    sequence(key, 0x18ec, 0xe59f31a4, 0xe3a02000, 0xe3a01001, 0xe1a00004, 0xeb0001a2)
    sequence(key, 0x1a98, 0xe0a01238)
    sequence(uart, 0x29c4, 0xe5810818)
    sequence(uart, 0x1298, 0xea0000c6)
    sequence(uart, 0x15b8, 0xe3a00001, 0xe7da1000, 0xe0882000, 0xe2800001,
             0xe20000ff, 0xe3500007, 0xe5421001, 0x9afffff8)
    sequence(uart, 0x1604, 0xea000107)
    sequence(uart, 0x1a28, 0xe5991818, 0xe3510000, 0x151f0644, 0x112fff31)
    sequence(key, 0x1320, 0xe35c001b, 0x05d02001, 0x05c12004, 0x05d00002, 0x05c10005)
    check(word(key, 0x19d4) == word(key, 0x2c0) == 0xe0a04898, "shared key state")
    sequence(key, 0xc0, 0xe3510013, 0x05d40005, 0x05d41004, 0x01800401)
    sequence(app, 0xbcdc, 0x58f8)
    check(app[0x58f8:].lower().startswith(b"b:\\input\\key_ic\0"), "app key device")
    sequence(app, 0xba80, 0xe3a01013, 0xe1a00004, 0xeb0232cf)
    check(app[0xbce0:].startswith(b"app root mcu_ver"), "version label")
    sequence(uart, 0x1588, 0xe5da0006, 0xe5da2005, 0xe1800402, 0xe1c502be)
    sequence(app, 0x8a81c, 0xe1d012be, 0xe28f0e37, 0xeb003a2a)
    check(b"paired_key_map" in app[0x8ab98:0x8abc0], "steering label")
    print("RX 1B -> KEY_IC ioctl 19 -> mcu_ver; RX 13 -> +46 -> paired_key_map")


def captures(root):
    counts = Counter()
    seen = set()
    for file in sorted(root.rglob("*.bin")):
        if not any(tag in file.name.lower() for tag in ("uart", "ttys", "mcu")):
            continue
        data = file.read_bytes()
        if data in seen:
            continue
        seen.add(data)
        for i in range(len(data)-4):
            if data[i:i+2] != b"\x55\xaa":
                continue
            end = i+5+data[i+2]
            if end <= len(data) and sum(data[i+2:end]) % 256 == 0:
                counts[hex(data[i+3])] += 1
    print(len(seen), "unique saved binary inputs, checksum-valid candidates", dict(counts))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for arg in ("spi", "archive_elf", "app_root_section"):
        parser.add_argument(arg, type=Path)
    args = parser.parse_args()
    backup = verified(args.spi, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    driver = identify(backup, verified(args.archive_elf,
        "41130dfd8a4cb8b485d21608c72c8f3ec4175b392564c47366c11994988fa79b"))
    fs = backup[316432:316432+256000]
    shell_config(fs)
    kernel_dispatch(backup, driver)
    status(fs, driver, verified(args.app_root_section,
        "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b"))
    roots = [
        Path(__file__).resolve().parents[2] / "logs",
        Path("/src/output/card-read"),
        Path(__file__).resolve().parents[2] / "output/card-read",
    ]
    ran = False
    for root in roots:
        if root.is_dir():
            captures(root)
            ran = True
    if not ran:
        print("0 unique saved binary inputs, checksum-valid candidates {}")
