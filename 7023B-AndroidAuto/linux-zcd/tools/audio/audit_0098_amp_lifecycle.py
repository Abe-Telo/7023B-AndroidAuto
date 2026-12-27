"""Independent offline audit of factory boot mute, headbar events and restore gates.

Reads the immutable SPI backup and extracted firmware only.
Does not open UART, I2C, GPIO or the SD card.
"""
from pathlib import Path
import sys

from audit_factory_audio import calls, check, trace_gate, verified, word
from audit_factory_startup import module
from audit_normal_gain import settings_file
from audit_power_pair import load_image
from audit_standby import bl_target, sequence


SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
INIT_HASH = "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536"
SLIB_HASH = "78a2047e8345a1386da2fd2c3ae6739e70f5482ce40c45fb8b405721bf418dda"


def ldr_imm(blob, imm):
    return [pc for pc in range(0, len(blob) - 3, 4)
            if (word(blob, pc) & 0x0FF00000) == 0x05900000 and (word(blob, pc) & 0xFFF) == imm]


def bl_callers(blob, target):
    return [pc for pc in range(0, len(blob) - 3, 4)
            if word(blob, pc) >> 24 == 0xEB and bl_target(pc, word(blob, pc)) == target]


def branches_to(blob, target):
    hits = []
    for pc in range(0, len(blob) - 3, 4):
        ins = word(blob, pc)
        if (ins >> 25 & 7) == 5:
            delta = (ins & 0x7FFFFF) - (ins & 0x800000)
            if pc + 8 + 4 * delta == target:
                hits.append(pc)
    return hits


def audit(spi, extracted):
    init = verified(extracted / "apps/init.axf.sec0.dec", INIT_HASH)
    _, desk, app = load_image(spi)
    fs = spi[316432:]

    sequence(init, 0x4B0, 0xEB00007D, 0xE3A03001, 0xE3A02000, 0xE3A01000,
             0xE28F0F65, 0xEF000E00)
    check(init[0x65C:].startswith(b"\\drv\\audio.drv\0"), "audio.drv after PE2")
    sequence(init, 0x50C, 0xE5942620, 0xE3A01000, 0xE3A00082, 0xE12FFF32)
    check(bl_target(0x51C, word(init, 0x51C)) == 0xA704, "resource setup")
    sequence(init, 0xA760, 0xE3500000, 0xE59F7208, 0xE5870000, 0x1A000002,
             0xE5960350, 0xE12FFF30, 0xE5870000, 0xE5951628, 0xE3A00000, 0xE12FFF31)
    sequence(init, 0xA77C, 0xE5951628, 0xE3A00000, 0xE12FFF31)
    sequence(init, 0x548, 0xEB00007B)
    check(init[0x7D0:].startswith(b"application://app_root\0"), "app_root launch")
    check(ldr_imm(init, 0x628) == [0x2A64, 0x9C78, 0xA23C, 0xA77C], "init mute slots")
    check(bl_callers(init, 0x2A50) == [], "0x2A50 is not a direct boot call")

    sequence(init, 0x26CC, 0xE92D4FF0, 0xE1A04000, 0xE5900000)
    sequence(init, 0x26E8, 0xE3500007)
    check(0x26F4 + 8 + 0x5E * 4 == 0x2874, "event 7 target")
    sequence(init, 0x2874, 0xE5940008, 0xE12FFF31, 0xE1A05000, 0xE594000C,
             0xE1A01800, 0xE1A01841, 0xE59F8238, 0xE3510001, 0x0A000019,
             0xE59FB278, 0xE3510002, 0x0A00005C)
    check(0x28A0 + 8 + 0x5C * 4 == 0x2A18, "low half 2 target")
    sequence(init, 0x2A18, 0xE1B00840, 0x0A000047, 0xE3500001, 0x1A000061)
    sequence(init, 0x2A50, 0xE5940010, 0xE5981604, 0xE20000FF, 0xE12FFF31,
             0xE5940010, 0xE5981628, 0xE3500000, 0x13A00001, 0x03A00000, 0xE12FFF31)
    check(word(init, 0x2EC0) == 0xE17026CC, "headbar callback literal")
    check(init[0x2EC4:].startswith(b"headbar\0"), "headbar name")
    print("Init: PE2 high, audio.drv, host 0x82, then mute request at 0xA77C.")
    print("0x2A50 is headbar event 7 with +12=0x10002, not a boot unmute.")

    req = dict(calls(app, 0x628))
    check(req[0x97F50] == 1 and req[0x97F64] == 0, "video first decision")
    check(req[0x98144] == 1 and req[0x98168] == 0, "video second decision")
    sequence(app, 0x97F3C, 0xE59F00C4, 0xE5900000, 0xE3500004, 0x3A000004)
    sequence(app, 0x98120, 0xE51F0120, 0xE5900000, 0xE3500004, 0x3A000008)
    check(app[0x97FA8:].startswith(b"app_videoin\0"), "video-in name")
    check(bl_callers(app, 0x418B8) == [0x93A58], "PE2 low helper callers")
    check(bl_callers(app, 0x4196C) == [0x93CF0], "PE2 high helper callers")
    print("Video-in samples a Bluetooth-derived state twice. Known PE2 BL sites stay in standby/wake.")

    sequence(fs, 0x5A4, 0x11E7C, 0xB4, 0x1CC, 0x600A0, 0x800009)
    check(fs[0x5B8:0x5C1] == b"power.drv", "power module")
    power = fs[0x11E7C:0x11E7C + 0x64]
    sequence(power, 0, 0xE59F0020, 0xE12FFF1E, 0xE3A00000, 0xE12FFF1E,
             0xE3A00000, 0xE12FFF1E, 0xE0000192, 0xE12FFF1E)
    for pc in range(0, len(power) - 3, 4):
        ins = word(power, pc)
        check(ins >> 24 != 0xEB, "power.drv BL")
        check((ins & 0x0C000000) != 0x04000000 or (ins >> 20) & 1, "power.drv store")
        check((ins & 0x0F000000) != 0x0F000000, "power.drv SWI")
    print("Ramdisk power.drv text has no store, SWI or BL.")

    sequence(app, 0x5848, 0xE59F00B8, 0xE5D00000, 0xE3500080, 0x1A000015)
    sequence(app, 0x5894, 0xE59A0120, 0xE3500001, 0x1A000002, 0xE1A01005,
             0xE1A0000B, 0xEBFFF546)
    check(bl_target(0x58A8, word(app, 0x58A8)) == 0x2DC8, "gated restore call")
    check(branches_to(app, 0x2DC8) == [0x58A8], "0x2DC8 only gated caller")
    sequence(app, 0x2DF0, 0xE3A0000A, 0xE12FFF31, 0xE1A05000, 0xE59F137C,
             0xE5910020, 0xE12FFF30)
    sequence(app, 0x2F08, 0xE5D50004, 0xE59F226C, 0xE592161C, 0xE12FFF31)
    sequence(desk, 0x20, 0xE1F0CDAC)
    sequence(desk, 0xCDAC, 0xE51F0D34, 0xE92D4010, 0xE5900040, 0xE3500000, 0x1A000008)
    sequence(desk, 0xCDE4, 0xE2801B09, 0xE59F21C8, 0xE2811098, 0xE280002C, 0xEB000BCD)
    check(word(desk, 0xCFB8) == 0x246C, "copy length")
    slib, _ = module(fs, 0xAD4, b"slib.mod", SLIB_HASH)
    check(word(slib, 0x58) == 0xE8700AFC, "slib memcpy slot")
    sequence(slib, 0xAFC, 0xEA0003EA)
    sequence(slib, 0x1AAC, 0xE92D4001, 0xEB000004, 0xE8BD8001)

    for base in (0x7E0000, 0x7F0000):
        body = settings_file(spi, base)[4:]
        check(word(body, 0x2C + 0x120) == 0, "saved copy gate")
        check(word(body, 0x2C + 12) == 57, "saved PLAY")
        check(tuple(body[0x2470:0x2475]) == (18, 23, 0x43, 0, 0), "saved record 10")
        check(word(body, 0x2498 + 12) == 60, "copy-source PLAY")
        check(tuple(body[0x2498 + 0x2470 - 0x2C:0x2498 + 0x2475 - 0x2C]) ==
              (20, 25, 0x40, 0, 0), "copy-source record 10")
        for levels in ((18, 23), (20, 25)):
            for alt in (0, 1):
                for inhibit in (0, 1):
                    check(trace_gate(desk, 1, inhibit, levels, alt) ==
                          (0x84 if not inhibit else 0x83), "ON decision")
                    check(trace_gate(desk, 0, inhibit, levels, alt) == 0x83, "OFF decision")
    print("Saved copy gate is zero. 0x2F08 sits inside that gated restore.")
    print("Both saved profiles keep modifier 0 and select 0x84 for ON with inhibit clear.")

    sequence(app, 0x4670, 0xE59F1ED4, 0xE59105FC, 0xE12FFF30, 0xE1A04000,
             0xE59F0EC4, 0xE590161C, 0xE1A00004, 0xE12FFF31)
    sequence(app, 0x6E3DC, 0xE92D4070, 0xE1A04000, 0xE3A05000)
    sequence(app, 0x6E3F8, 0xE51F1CF4, 0xE59105FC, 0xE12FFF30, 0xE1A05000)
    sequence(app, 0x6E450, 0xE5C40031, 0xE3A05000, 0xE1A00000, 0xE1A00000,
             0xE51F0D5C, 0xE590161C, 0xE1A00005, 0xE12FFF31)
    sequence(app, 0x80774, 0xE92D41FC)
    sequence(app, 0x809B4, 0xE12FFF31, 0xE5D50004, 0xE59F28E0, 0xE592161C, 0xE12FFF31)
    sequence(app, 0x858A0, 0xE92D41FC)
    sequence(app, 0x85A70, 0xE12FFF31, 0xE5D60004, 0xE59F28B4, 0xE592161C, 0xE12FFF31)
    check(0x85A7C in ldr_imm(app, 0x61C), "second restore modifier")
    print("Additional modifier apply sites exist at 0x4670, 0x6E3F8, 0x6E450, 0x809B8 and 0x85A74.")
    print("AMP_LIFECYCLE_INDEPENDENT_OK. No electrical enable, delivery or A5 ownership inferred.")


def main():
    spi = verified(Path(sys.argv[1]), SPI_HASH)
    extracted = Path(sys.argv[2])
    audit(spi, extracted)


if __name__ == "__main__":
    main()
