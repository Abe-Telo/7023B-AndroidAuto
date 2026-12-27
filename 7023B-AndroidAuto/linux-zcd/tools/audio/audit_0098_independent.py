"""Independent offline audit of factory source modifier and MCU mute callers.

Reads the immutable SPI backup, extracted firmware and saved 0097 logs.
Does not open I2C, UART, GPIO or the SD card.
"""
from collections import Counter
from pathlib import Path
import sys

from audit_factory_audio import calls, check, verified, word
from audit_factory_startup import module
from audit_normal_gain import settings_file
from audit_standby import bl_target, sequence


SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
APP_HASH = "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b"
DESK_HASH = "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce"
AUX_HASH = "4be5ea6fcd5a7f4f859fb3894e66dc1de9376ede73c0d47ce9ae2818b66904f3"
UART_HASH = "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e"
INIT_HASH = "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536"


def decode_orr_imm(ins):
    check((ins & 0x0fe00000) == 0x03800000, f"not ORR immediate {ins:#x}")
    cond = ins >> 28
    rd = (ins >> 12) & 15
    rn = (ins >> 16) & 15
    imm = ins & 255
    rot = ((ins >> 8) & 15) * 2
    if rot:
        imm = ((imm >> rot) | (imm << (32 - rot))) & 0xffffffff
    return cond, rd, rn, imm


def find_imm(blob, imm):
    hits = []
    for pc in range(0, len(blob) - 3, 4):
        ins = word(blob, pc)
        if (ins & 0x0ff00000) in (0x03a00000, 0x03500000) and (ins & 255) == imm:
            hits.append(pc)
    return hits


def audit_source(spi, extracted):
    fs = spi[0x24400:]
    app, _ = module(fs, 0x438, b"app_root.axf", APP_HASH)
    desk, _ = module(fs, 0x1228, b"desktop.mod", DESK_HASH)
    aux, _ = module(fs, 0xa80, b"AuxDevice.drv", AUX_HASH)
    check(app == verified(extracted / "apps/app_root.axf.sec0.dec", APP_HASH), "app")
    check(desk == verified(extracted / "mod/desktop.mod.sec0.dec", DESK_HASH), "desk")
    check(aux == verified(extracted / "drv/AuxDevice.drv.sec0.dec", AUX_HASH), "aux")

    check(word(desk, 0x5fc) == 0xe1f0831c, "slot 0x5fc")
    check(word(desk, 0x600) == 0xe1f08408, "slot 0x600")
    check(word(desk, 0x61c) == 0xe1f083ac, "slot 0x61c")
    sequence(desk, 0x8408, 0xe92d4070)
    sequence(desk, 0x844c, 0xe3a03000, 0xe1a02004, 0xe3a01004, 0xe1a00005, 0xeb001ace)
    sequence(desk, 0x8460, 0xe3500000, 0x1a000002, 0xe3a0000a, 0xeb0010da, 0xe5c04002)
    sequence(desk, 0x8474, 0xe1a00005, 0xebffff79, 0xe1a04000, 0xebffffa5, 0xebffffc8)
    check(bl_target(0x8478, word(desk, 0x8478)) == 0x8264, "close after source")
    check(bl_target(0x8480, word(desk, 0x8480)) == 0x831c, "read flag")
    check(bl_target(0x8484, word(desk, 0x8484)) == 0x83ac, "apply modifier")
    sequence(desk, 0x831c, 0xe92d4010, 0xe3a0000a, 0xeb00112c, 0xe5d00004)
    sequence(desk, 0x83ac, 0xe92d4038, 0xe1a04000)
    sequence(desk, 0x83cc, 0xe5cd4000, 0xebffffaa, 0xe1a02000, 0xe1a00005,
             0xe1a0300d, 0xe3a01009, 0xeb001aec, 0xe3500000, 0x1a000002,
             0xe3a0000a, 0xeb0010f8, 0xe5c04004)
    check(bl_target(0x83bc, word(desk, 0x83bc)) == 0x824c, "reopen AuxDevice")
    check(bl_target(0x83e4, word(desk, 0x83e4)) == 0xef9c, "ioctl wrapper")

    sequence(aux, 0x10c, 0xe3530000, 0xe3a0e000, 0x15d3e000)
    sequence(aux, 0x150, 0xea000035)
    sequence(aux, 0x22c, 0xe3500000, 0x120210ff, 0x11a0200e, 0x1bffff88)
    check(bl_target(0x238, word(aux, 0x238)) == 0x60, "ioctl 9 wrapper")
    sequence(aux, 0x60, 0xe92d4010, 0xeb000366, 0xe3a00000, 0xe8bd8010)
    check(bl_target(0x64, word(aux, 0x64)) == 0xe04, "modifier helper")
    sequence(aux, 0xe04, 0xe3520000, 0x03811044, 0x13811040, 0xeafffefa)
    check(decode_orr_imm(word(aux, 0xe08)) == (0, 1, 1, 0x44), "flag-zero OR")
    check(decode_orr_imm(word(aux, 0xe0c)) == (1, 1, 1, 0x40), "flag-nonzero OR")
    sequence(aux, 0xa00, 0xe92d4013, 0xe3500000, 0x15dd1004, 0x159f257c,
             0x15c21003, 0x13a02001, 0x128d1004, 0x1bffffc2)
    sequence(aux, 0xf44, 0xe1a01006, 0xe1a00005, 0xebfffeab, 0xe1a01006,
             0xe1a00005, 0xebfffea8)
    check(bl_target(0xf4c, word(aux, 0xf4c)) == 0xa00, "first-open raw source")
    check(aux.find(b"PT231") < 0 and aux.find(b"TDA73") < 0 and aux.find(b"loud") < 0,
          "chip strings absent")

    flags = []
    for base in (0x7e0000, 0x7f0000):
        blob = settings_file(spi, base)
        flags.append(blob[0x2478])
        check(tuple(blob[0x2474:0x2479]) == (18, 23, 0x43, 0, 0), "record 10")
    check(flags == [0, 0], "saved modifier flag")

    sequence(app, 0x2f08, 0xe5d50004, 0xe59f226c, 0xe592161c, 0xe12fff31)
    sequence(app, 0x4670, 0xe59f1ed4, 0xe59105fc, 0xe12fff30, 0xe1a04000,
             0xe59f0ec4, 0xe590161c, 0xe1a00004, 0xe12fff31)
    sequence(app, 0x39d90, 0xe59f112c, 0xe59105fc, 0xe12fff30, 0xe1c400ba,
             0xe1d400ba, 0xe3500000, 0x1a000002, 0xe3a00001,
             0xe1c400ba, 0xea000001, 0xe3a00000, 0xe1c400ba,
             0xe1d420ba, 0xe20200ff, 0xe59f20f4, 0xe592161c, 0xe12fff31)
    print("saved flag 0 can be applied at gated 0x2F08; live flag remains mutable")
    print("0x42|0x40=0x42 0x42|0x44=0x46 0x49|0x40=0x49 0x49|0x44=0x4D")
    return app, desk, aux


def audit_linux_acks(folder):
    for filename, digest, src, count in (
        ("menu.log", "011907f497a48f8aa99c5dd2b047cdcae4376affb88ecdc55a827cd4c745c4a7", 0x42, 2),
        ("audio-commands.log", "181aabf9c0fcea739612e9b842b03b64270a0f47b63c3591db927754c9ffc459", 0x49, 3),
    ):
        log = verified(folder / filename, digest)
        ack = bytes(int(line.split()[-1], 16) for line in log.splitlines()
                    if line.startswith(b"ack i2c 0x44 cmd "))
        sources = [v for v in ack if 0x40 <= v < 0x60]
        check(sources == [src] * (count * 2), filename)
        check((src | 0x44) not in sources, "flag-zero source absent")
        print(f"0097 {filename} source ACKs {src:#04x} x{len(sources)}")


def audit_mcu(spi, extracted, app, desk):
    init = verified(extracted / "apps/init.axf.sec0.dec", INIT_HASH)
    fs = spi[316432:316432 + 256000]
    uart, _ = module(fs, 0xa14, b"uart_com.drv", UART_HASH)
    check(uart[0x208c:].startswith(b"V7.33"), "direct version")

    check(word(desk, 0x628) == 0xe1f0d8fc, "slot 0x628")
    sequence(desk, 0xd8fc, 0xe51f1074, 0xe92d4010, 0xe3500000, 0xe5810008,
             0x1a000002, 0xe3a01000, 0xe3a00083, 0xea000016, 0xe3a0000a,
             0xebfffbad)
    sequence(desk, 0xd964, 0xebfff71d, 0xe3500001, 0x0affffe7, 0xe3a01000,
             0xe3a00084, 0xebfffda3, 0xe3a00000, 0xe8bd8010)
    check(bl_target(0xd978, word(desk, 0xd978)) == 0xd00c, "unmute send")
    sequence(desk, 0xd02c, 0xe1a03006, 0xe1a02005, 0xe3a01002, 0xe1a00004)
    check([pc for pc in range(0, len(desk) - 3, 4)
           if word(desk, pc) in (0xe3a00083, 0xe3a00084)] == [0xd914, 0xd974],
          "desktop mute immediates")

    requests = dict(calls(app, 0x628))
    check(Counter(requests.values()) == {0: 43, 1: 30}, "app mute immediates")
    check(dict(calls(app, 0x600))[0x309bc] == 0x42 and requests[0x309d4] == 1, "FM ON")
    check(dict(calls(app, 0x600))[0x65a0c] == 0x49 and requests[0x65a1c] == 1, "media ON")
    sequence(app, 0x309c8, 0xe3a00014, 0xef00010e)
    print("app_root ON requests", sum(1 for arg in requests.values() if arg == 1),
          "OFF requests", sum(1 for arg in requests.values() if arg == 0))

    sequence(init, 0x2a50, 0xe5940010, 0xe5981604, 0xe20000ff, 0xe12fff31,
             0xe5940010, 0xe5981628, 0xe3500000, 0x13a00001, 0x03a00000, 0xe12fff31)
    sequence(init, 0x050c, 0xe5942620, 0xe3a01000, 0xe3a00082, 0xe12fff32)
    sequence(init, 0x9c78, 0xe5971628, 0xe3a00000, 0xe12fff31, 0xe5971600,
             0xe3a00043, 0xe12fff31)
    sequence(init, 0x9d6c, 0xe5972620, 0xe3a01000, 0xe3a0009a, 0xe12fff32,
             0xe5972620, 0xe3a01000, 0xe3a00098, 0xe12fff32)

    sequence(uart, 0x5c, 0xea000016)
    sequence(uart, 0xbc, 0xe3560000, 0xe3a00000, 0xe3a01000, 0x0a000002,
             0xe3550000, 0x15d51000, 0xe20600ff)
    sequence(uart, 0xd8, 0xe350009d, 0x0a000023, 0xca00000a, 0xe3500081,
             0x0a000013, 0xe350008d, 0x0a000017, 0xe3500095, 0x0a000019,
             0xe350009b, 0x1a000023)
    sequence(uart, 0x194, 0xeb000994, 0xeaffffef)
    check(bl_target(0x194, word(uart, 0x194)) == 0x27ec, "generic send")
    sequence(uart, 0x2824, 0xe3a01001, 0xe5c01002, 0xe5c05003, 0xe3a01002, 0xe5c06004)
    sequence(uart, 0x285c, 0xebfffe3a, 0xe8bd4070, 0xeafff6cf)
    check(bl_target(0x285c, word(uart, 0x285c)) == 0x214c, "UART write helper")
    check(find_imm(uart, 0x83) == [] and find_imm(uart, 0x84) == [],
          "V7.33 has no 0x83/0x84 special case")
    print("0x83/0x84 use generic ioctl 2 send; helper does not wait for ACK here")
    print("MCU_AUDIT_OK. Delivery, MCU action and amplifier pins remain unverified.")


def main():
    backup = Path(sys.argv[1])
    extracted = Path(sys.argv[2])
    logs = Path(sys.argv[3])
    spi = verified(backup, SPI_HASH)
    app, desk, aux = audit_source(spi, extracted)
    audit_linux_acks(logs)
    audit_mcu(spi, extracted, app, desk)
    print("INDEPENDENT_0098_OK")


if __name__ == "__main__":
    main()
