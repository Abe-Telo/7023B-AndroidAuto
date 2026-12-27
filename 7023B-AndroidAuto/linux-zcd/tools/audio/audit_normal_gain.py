"""Static 7023B factory gain audit. Reads saved files only. No device interface."""
from argparse import ArgumentParser
from pathlib import Path
from struct import unpack_from

from audit_factory_audio import check, codec_db, verified, word
from audit_factory_startup import expand
from audit_standby import sequence


def default_mapping(request):
    """0x59c and 0x608 with pinned limits, no custom 31-entry table."""
    if not 0 <= request <= 60:
        raise ValueError("outside desktop setter range")
    level = min(30, request)
    quotient, remainder = divmod(59, 30)
    spacing = 30 // remainder
    offset = 30 - spacing * remainder
    extra = 1
    while extra * spacing <= level - offset:
        extra += 1
    return level * quotient + extra - 1


def settings_file(spi, base):
    """Follow the live directory entry, ignoring stale REG1 signatures in free space."""
    bps, spc, reserved, copies, entries, sectors, _, fatsz = unpack_from(
        "<HBHBHHBH", spi, base+11)
    check((bps, spc, reserved, copies, entries, sectors, fatsz) ==
          (512, 1, 1, 2, 64, 126, 1), "unexpected BPB")
    fat = spi[base+bps:base+2*bps]
    check(fat == spi[base+2*bps:base+3*bps], "FAT copies disagree")
    directory = base + (reserved + copies*fatsz)*bps
    data = directory + 32*entries
    check(spi[directory:directory+11] == b"SETTING BIN", "root entry")
    cluster, size = unpack_from("<HI", spi, directory+26)
    check(size == 4+0x4914, "settings length")
    # Cluster count establishes FAT12 despite the FAT16 label.
    seen, blob = set(), bytearray()
    while cluster < 0xff8:
        pos = data+(cluster-2)*bps
        check(cluster >= 2 and cluster not in seen and pos+bps <= base+sectors*bps,
              "bad settings chain")
        seen.add(cluster)
        blob.extend(spi[pos:pos+bps])
        pair = unpack_from("<H", fat, 3*cluster//2)[0]
        cluster = (pair >> (4*(cluster & 1))) & 0xfff
    check(len(blob)-bps < size <= len(blob) and blob[:4] == b"REG1", "settings header")
    return bytes(blob[:size])


def saved_settings(spi, base):
    blob = settings_file(spi, base)
    body = blob[4:]
    # Record zero is relative to the body after REG1. File +0x14C is 1.
    check(word(blob, 0x150) == 0 and word(body, 0x2c+0x120) == 0, "saved startup restore condition")
    check(word(body, 0x2498+0x120) == 0, "secondary restore field")
    check(word(blob, 0x14C) == 1, "misleading word before the restore field")
    return word(body, 0x2c+12), word(body, 0x2498+12), tuple(body[0x2470:0x2473])


def factory(spi, root):
    # Raw MINFS directory and the initialized DATA section, not just .text.
    pos, length, _, size, _, _, extra = unpack_from("<III4H", spi, 0x24de0)
    check((pos, length, size, extra) == (3751684, 27420, 160, 128), "audio entry")
    check(spi[0x24df4:].startswith(b"audio.drv"), "audio name")
    packed = spi[148480+pos:148480+pos+length]
    check(packed == (root / "drv/audio.drv").read_bytes(), "packed audio mismatch")
    a = expand(packed[:0x6963], 0xff7c,
               "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550")
    sequence(spi, 0x24de0+64, 0x6964, 0x184, 0x184, 0x184, 0xe060ff7c, 1, 3, 0)
    sequence(packed, 0x6964+4, 0, 0, 30, 59)
    sequence(a, 0x98c, 0xe060ff80, 0xe0610100, 0xe060ff7c)
    sequence(a, 0x794, 0xe3a01000, 0xe59f21ec)
    sequence(a, 0x7b8, 0xe5c21000)
    sequence(a, 0x108, 0xe3a0000f, 0xe5810014)
    sequence(a, 0x3e8, 0xe060ff7c)
    # PLAY start and resume restore the shared cache, not necessarily 59.
    sequence(a, 0x3f6c, 0xe59fad9c)
    sequence(a, 0x4d10, 0xe060ff7c)
    for pc, branch in ((0x4334, 0xebfff39f), (0x4680, 0xebfff2cc)):
        sequence(a, pc, 0xe59a0000, 0xe5901014, 0xe3a00001, branch)
    # PLAY ioctl 25 can replace that cache on success.
    sequence(a, 0x34b4, 0xe3520019)
    sequence(a, 0x34c4, 0x0a000106)
    sequence(a, 0x38e4, 0xe1a01005, 0xe3a00001, 0xebfff634)
    sequence(a, 0x3904, 0x05815014)
    sequence(a, 0x3918, 0xe060ff7c)
    sequence(a, 0x122c, 0xe5902060, 0xe1a00005, 0xe1a01006, 0xe12fff32)
    sequence(a, 0xb6c, 0xe59f0e30, 0xe5810060)
    sequence(a, 0x19a4, 0xe0600814)
    sequence(a, 0x858, 0xe5d60000, 0xe3500001, 0x1a000007)
    sequence(a, 0x884, 0xe5b62008, 0xe5961004, 0xe1a00004, 0xebffff5c)
    sequence(a, 0x640, 0x81a04000, 0xe28d200c, 0xebffffd3)
    sequence(a, 0x668, 0xe0010490, 0xe0443002, 0xe59d2008, 0xe3a00001,
             0xe00c0092, 0xe15c0003, 0xd2800001, 0xdafffffb, 0xe0810000, 0xe2400001)
    sequence(a, 0x8c4, 0xea001c57)
    sequence(a, 0x7b50, 0xbafffff0)
    sequence(a, 0x7b90, 0xcafffff0)
    # CTRL 110,112 can replace limits and 117 can supply a custom table.
    sequence(a, 0x214c, 0xe352006e)
    sequence(a, 0x2160, 0xe3520070)
    sequence(a, 0x219c, 0xe3520075)
    sequence(a, 0x1758, 0xeafffca5)
    sequence(a, 0x1760, 0xeafffcad)
    sequence(a, 0x1768, 0xeafffcb7)
    d = verified(root / "mod/desktop.mod.sec0.dec",
                 "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    sequence(d, 0xc2c0, 0xe3a0003c, 0xe584000c)
    check(d[0xc78c:].lower().startswith(b"e:\\setting.bin\0") and
          d[0xc7a4:].startswith(b"REG1\0"), "settings names")
    sequence(d, 0xc5ac, 0xe28f0f76, 0xeb000a54)
    sequence(d, 0xc5fc, 0xe28f0e1a)
    sequence(d, 0xc604, 0xe2800b12, 0xe2800f45)
    sequence(d, 0xc680, 0xe5960040, 0xe1a03004, 0xe1a02007, 0xe3a01001, 0xeb000a25)
    sequence(d, 0xc6d4, 0xe280002c, 0xebfffeea)
    sequence(d, 0xc, 0xe1f0c7dc)
    sequence(d, 0xc81c, 0xea000009)
    sequence(d, 0xc848, 0xe281002c)
    sequence(d, 0xc844, 0xea00001b)
    sequence(d, 0xc8b8, 0xe2810a02, 0xe2800e47)
    sequence(d, 0xd938, 0xe5d40000)
    sequence(d, 0xd958, 0xe5d40001)
    sequence(d, 0x144, 0xe1f0d6a8)
    # Desktop DATA section, decoded from the MINFS directory record.
    sequence(spi, 0x25628+64, 0xc8f8, 0x205, 0x590, 0x590, 0xe1f22118, 1, 3, 2)
    check(spi[0x25628+20:].startswith(b"desktop.mod"), "desktop entry")
    start = 148480 + word(spi, 0x25628) + 0xc8f8
    data = expand(spi[start:start+0x205], 0x590,
                  "f54d252156838180d97bfdd510134c7fb452cea3ceeb4a882176a034b0b92499")
    sequence(d, 0xd6ac, 0xe59f61dc, 0xe1a04000, 0xe5d60000, 0xe3500000,
             0x03e00000, 0x08bd8070)
    sequence(d, 0xd890, 0xe1f22268)
    check(data[word(d, 0xd890) - 0xe1f22118] == 1, "desktop enable init")
    sequence(d, 0x154, 0xe1f0d8c4, 0xe1f0d898)
    sequence(d, 0xd8b4, 0xe3a00001, 0xe5c40000)
    sequence(d, 0xd8e0, 0xe3a00000, 0xe5c40000)
    sequence(d, 0xc69c, 0xe1a00004, 0xeb000a1b, 0xebfffef1)
    sequence(d, 0xc270, 0xe51f11f8)
    sequence(d, 0xc080, 0xe1f2221c)
    sequence(d, 0xc274, 0xe3a00001, 0xe5911040, 0xe581007c)
    # Success returns after C270 and leaves the file record in the buffer.
    sequence(d, 0xc6a8, 0xea000033)
    sequence(d, 0xc6d4, 0xe280002c, 0xebfffeea)
    sequence(d, 0xc37c, 0xe5840120)
    sequence(d, 0xc40c, 0xe5856120)
    sequence(d, 0xc848, 0xe281002c)
    sequence(d, 0xd6c4, 0xe1a00004, 0xebffffd5)
    sequence(d, 0xd628, 0xe350003d, 0xe1a05000)
    check(d[0xd834:].startswith(b"b:\\AUDIO\\PLAY\0"), "PLAY device")
    sequence(d, 0xd674, 0xe1a02005, 0xe3a01019, 0xe1a00004, 0xeb000645)
    app = verified(root / "apps/app_root.axf.sec0.dec",
                   "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    check(app[0x58f8:0x5908].startswith(b"b:\\input\\key_ic\0"), "key device")
    sequence(app, 0x582c, 0xe3a01012, 0xe1a00009, 0xeb024b64, 0xe59f10c8, 0xe5c10000)
    sequence(app, 0x554c, 0xe1f00000)
    sequence(app, 0x5848, 0xe59f00b8, 0xe5d00000, 0xe3500080, 0x1a000015,
             0xe51f0314, 0xe590100c, 0xe3a00000, 0xe12fff31, 0xe1a0a000)
    sequence(app, 0x5894, 0xe59a0120, 0xe3500001, 0x1a000002)
    sequence(app, 0x58a8, 0xebfff546)
    sequence(app, 0x3180, 0xe1f00000)
    sequence(app, 0x2dd4, 0xe59f03a4, 0xe590100c, 0xe3a00000, 0xe12fff31, 0xe1a04000)
    sequence(app, 0x2e6c, 0xe59f230c)
    for base in (0x7e0000, 0x7f0000):
        fields = saved_settings(spi, base)
        check(fields == (57, 60, (18, 23, 0x43)), "saved settings differ")
        print(f"{base:#x} stored restore gate=0 (requires 1), "
              f"stored PLAY={fields[0]}, second record={fields[1]}, "
              f"record 10 levels={fields[2][:2]} source={fields[2][2]:#x}")
    print("desktop DATA enable init=1; slots 0x154/0x158 can change it")
    print("successful load keeps the saved record; 0xC270 writes a different field")
    print("saved PLAY 57 alone does not establish normal playback gain")
    for pc, arg in ((0xe800, 60), (0xe850, 57), (0xf484, 60), (0xf588, 57)):
        ins = word(app, pc-4)
        check(ins >> 12 in (0xe59f0, 0xe51f0), "desktop literal")
        delta = (ins & 4095) * (1 if ins & 0x800000 else -1)
        sequence(app, pc+4+delta, 0xe1f00000)
        sequence(app, pc, 0xe5901144, 0xe3a00000+arg, 0xe12fff31)
    for pc, load in ((0x2e68, 0xe594000c), (0x808d4, 0xe592000c), (0x859a8, 0xe595000c)):
        sequence(app, pc, load)
        sequence(app, pc+8, 0xe5921144, 0xe12fff31)
    check([default_mapping(i) for i in range(61)] ==
          [0] + list(range(1, 60, 2)) + [59]*30, "default mapping")
    for value in (15, 20, 30, 57, 60):
        hp = default_mapping(value)
        print(f"PLAY {value} -> HPVOL {hp}, nominal {hp-63} dB if DVOL remains 0")


if __name__ == "__main__":
    p = ArgumentParser(description=__doc__)
    p.add_argument("spi", type=Path)
    p.add_argument("extracted", type=Path)
    p.add_argument("saved_audio_log", type=Path)
    args = p.parse_args()
    factory(verified(args.spi, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"),
            args.extracted)
    log = verified(args.saved_audio_log, "99410ed82dc655aec6730002a4c421d8f4886cea17b646de7390b73a2db32fff")
    check(b"state=RUNNING hw_ptr=292" in log and b"state=closed->closed" in log,
          "0096 sampling interval")
    check(b"REGISTER during-playback DAC_DPC=0x8002B000 OM_DACA=0xCCE68614" in log, "0096 read")
    print("0096 after close, nominal codec dB", sum(codec_db(0x8002b000, 0xcce68614)))
