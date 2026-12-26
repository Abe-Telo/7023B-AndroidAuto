"""Identify two distinct factory UART_COM builds. Static checks only, no serial I/O."""
import argparse
from hashlib import sha256
import lzma
from pathlib import Path
from struct import unpack_from
from zlib import crc32

from audit_factory_audio import check, verified, word
from audit_standby import sequence


def identify(spi, archive_elf):
    # Fixed directory offsets for the hash-checked radio only.
    fs = spi[316432:]
    check(fs.startswith(b"MINFS"), "MINFS")
    direct, n = unpack_from("<II", fs, 0xa14)
    rar, m = unpack_from("<II", fs, 0xab4)
    check(fs[0xa28:0xa34] == b"uart_com.drv", "driver name")
    check(fs[0xac8:0xad4] == b"uart_com.rar", "archive name")
    header = fs[rar:rar+m]
    check(header.startswith(b"Rar!") and header[52:64] == b"uart_com.drv", "RAR member")
    check(word(header, 31) == len(archive_elf) and word(header, 36) == crc32(archive_elf),
          "archive member size or CRC")
    sequence(archive_elf, 0x34+0x67c, 0xe3500005, 0x2a000007)
    print("Archived ELF matches RAR size and CRC, clock retry comparison 5")
    off, size, raw, span, base, kind, attr, codec = unpack_from("<8I", fs, 0xa34)
    check((off, size, raw, span, base, kind, attr, codec) ==
          (0, 8324, 18068, 18068, 0xe2800000, 1, 6, 2), "section metadata")
    packed = fs[direct:direct+size]
    check(packed[0] == 0x5d, "LZMA properties")
    filt = dict(id=lzma.FILTER_LZMA1, dict_size=word(packed, 1), lc=3, lp=0, pb=2)
    decoder = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[filt])
    code = decoder.decompress(packed[5:], max_length=raw)
    check(sha256(code).hexdigest() ==
          "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e", "direct code")
    check(code[0x208c:0x2091] == b"V7.33", "driver version")
    check(fs[direct+n-52:direct+n-44] == b"ePDK.mod", "descriptor")
    check(word(fs, direct+n-4) == base+0x1f2c, "plugin entry")
    print("Direct driver V7.33, module descriptor and code SHA verified")
    return code


def inspect(code):
    # Ioctl 2, generic branch, return path. Do not construct or send frames.
    sequence(code, 0x5c, 0xea000016)
    sequence(code, 0xbc, 0xe3560000, 0xe3a00000, 0xe3a01000, 0x0a000002,
             0xe3550000, 0x15d51000, 0xe20600ff)
    sequence(code, 0x194, 0xeb000994, 0xeaffffef)
    sequence(code, 0x15c, 0xe3a04000)
    sequence(code, 0x285c, 0xebfffe3a)
    sequence(code, 0x2154, 0xe5913010, 0xe3530000)
    # Clock, key and Bluetooth dispatch.
    sequence(code, 0x1258, 0xe240000f, 0xe350000c, 0x908ff100)
    sequence(code, 0x1274, 0xea000082, 0xea0000a6, 0xea0000e1)
    sequence(code, 0x1484, 0xebfffed6)
    sequence(code, 0x14a0, 0xe3500064, 0x9a00000a, 0xe5960020, 0xe3500014, 0x2a000007)
    sequence(code, 0x14c4, 0xe2800001, 0xe5860020, 0xe3a0000f, 0xeb0004c5)
    sequence(code, 0x13f0, 3000)
    sequence(code, 0xff0, 0xe150000c, 0x251f0948, 0x25d00005, 0x23500000)
    sequence(code, 0x15ec, 0xe3510004, 0xe5c20009, 0x0350001f,
             0xe5c502a8, 0x03a00001, 0x05c20005)
    sequence(code, 0x1598, 0x0a0001de, 0xe3a0001a, 0xe3510001, 0xe5c80000, 0x03a00080)
    sequence(code, 0x160c, 0xe5da0003, 0xe5d61003, 0xe1500001, 0x0a000006)
    sequence(code, 0x1638, 0xe5da0002, 0xe5d61002, 0xe1500001, 0x0a0001b3)
    sequence(code, 0x1668, 0xe3500003, 0x3a000009, 0xe5d60002, 0xe3500003, 0x2a000003)
    sequence(code, 0x2d4, 0xe28046ae, 0xe28046af)
    check(code[0x1970:].startswith(b"call state=%d") and
          code[0x1984:].startswith(b"bt state=%d"), "Bluetooth labels")
    print("V7.33 clock limit 20, key event guard, BT state and call state checks passed")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("spi_backup", type=Path)
    p.add_argument("archive_elf", type=Path)
    args = p.parse_args()
    inspect(identify(
        verified(args.spi_backup, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"),
        verified(args.archive_elf, "41130dfd8a4cb8b485d21608c72c8f3ec4175b392564c47366c11994988fa79b")))
