"""Offline only. Run with SPI backup and saved 0097 return directory."""
from pathlib import Path
import sys

from audit_factory_audio import check, verified, word
from audit_factory_startup import module
from audit_normal_gain import settings_file
from audit_shared_mute import audit
from audit_standby import sequence


def source_modifier(spi):
    audit(spi)  # includes FM/media source calls, ioctl 4 and request gate
    fs = spi[0x24400:]
    app, _ = module(fs, 0x438, b"app_root.axf",
                    "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    # A cached flag is mutable. One caller re-applies it and another toggles
    # it independently of the desktop 0x628 enable request.
    for literal in (0x3180, 0x554c, 0x39ec4):
        sequence(app, literal, 0xe1f00000)
    sequence(app, 0x2f08, 0xe5d50004, 0xe59f226c, 0xe592161c, 0xe12fff31)
    sequence(app, 0x4670, 0xe59f1ed4, 0xe59105fc, 0xe12fff30, 0xe1a04000,
             0xe59f0ec4, 0xe590161c, 0xe1a00004, 0xe12fff31)
    sequence(app, 0x39d90, 0xe59f112c, 0xe59105fc, 0xe12fff30, 0xe1c400ba,
             0xe1d400ba, 0xe3500000, 0x1a000002, 0xe3a00001,
             0xe1c400ba, 0xea000001, 0xe3a00000, 0xe1c400ba,
             0xe1d420ba, 0xe20200ff, 0xe59f20f4, 0xe592161c, 0xe12fff31)
    d, _ = module(fs, 0x1228, b"desktop.mod",
                  "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    a, _ = module(fs, 0xa80, b"AuxDevice.drv",
                  "4be5ea6fcd5a7f4f859fb3894e66dc1de9376ede73c0d47ce9ae2818b66904f3")
    sequence(d, 0x5fc, 0xe1f0831c, 0xe1f08408)
    sequence(d, 0x61c, 0xe1f083ac)
    sequence(d, 0x844c, 0xe3a03000, 0xe1a02004, 0xe3a01004, 0xe1a00005, 0xeb001ace)
    # After source cache update, read record 10 byte 4 and re-open for ioctl 9.
    sequence(d, 0x8474, 0xe1a00005, 0xebffff79, 0xe1a04000, 0xebffffa5, 0xebffffc8)
    sequence(d, 0x8320, 0xe3a0000a, 0xeb00112c, 0xe5d00004)
    sequence(d, 0x83b0, 0xe1a04000)
    sequence(d, 0x83cc, 0xe5cd4000, 0xebffffaa, 0xe1a02000, 0xe1a00005,
             0xe1a0300d, 0xe3a01009, 0xeb001aec, 0xe3500000, 0x1a000002,
             0xe3a0000a, 0xeb0010f8, 0xe5c04004)
    sequence(d, 0x8284, 0xe3a0000a, 0xeb001153, 0xe5d00002)
    sequence(a, 0x10c, 0xe3530000, 0xe3a0e000, 0x15d3e000)
    sequence(a, 0x150, 0xea000035)
    sequence(a, 0x22c, 0xe3500000, 0x120210ff, 0x11a0200e, 0x1bffff88)
    sequence(a, 0x64, 0xeb000366)
    sequence(a, 0xe04, 0xe3520000, 0x03811044, 0x13811040, 0xeafffefa)
    sequence(a, 0xa10, 0x15c21003, 0x13a02001, 0x128d1004, 0x1bffffc2)
    flags = [settings_file(spi, base)[0x2474+4] for base in (0x7e0000, 0x7f0000)]
    check(flags == [0, 0], "record 10 modifier changed")
    return [word(a, pc) & 255 for pc in (0xe08, 0xe0c)]


def compare(folder, masks):
    for filename, digest, src, count in (
        ("menu.log", "011907f497a48f8aa99c5dd2b047cdcae4376affb88ecdc55a827cd4c745c4a7", 0x42, 2),
        ("audio-commands.log", "181aabf9c0fcea739612e9b842b03b64270a0f47b63c3591db927754c9ffc459", 0x49, 3),
    ):
        log = verified(folder / filename, digest)
        ack = bytes(int(line.split()[-1], 16) for line in log.splitlines()
                    if line.startswith(b"ack i2c 0x44 cmd "))
        check(ack.count(bytes([src, src, 0x80, 0xc0, 0xa0, 0xe0])) == count, filename)
        check([v for v in ack if 0x40 <= v < 0x60] == [src] * (count * 2), "input ACKs")
        zero, nonzero = (src | mask for mask in masks)
        check(zero ^ src == 4 and nonzero == src, "source delta")
        print(f"0097 ACK {src:#04x}, factory conditional zero={zero:#04x} nonzero={nonzero:#04x}")
    print("SOURCE_AUDIT_OK. Live flag, bus delivery on factory boot and amplifier state unknown.")


if __name__ == "__main__":
    backup = verified(Path(sys.argv[1]),
                      "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    compare(Path(sys.argv[2]), source_modifier(backup))
