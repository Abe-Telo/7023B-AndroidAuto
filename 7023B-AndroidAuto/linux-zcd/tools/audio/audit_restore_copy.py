"""Verify the conditional factory settings copy and model its mute consequences."""
from pathlib import Path
import sys

from audit_factory_audio import check, trace_gate, verified, word
from audit_factory_startup import module
from audit_normal_gain import settings_file
from audit_power_pair import load_image
from audit_standby import sequence


def verify_copy(spi, d, a):
    # app_root obtains two pointers into the SAME body before slot 0x20.
    sequence(a, 0x5848, 0xe59f00b8, 0xe5d00000, 0xe3500080, 0x1a000015,
             0xe51f0314, 0xe590100c, 0xe3a00000, 0xe12fff31, 0xe1a0a000)
    sequence(a, 0x5894, 0xe59a0120, 0xe3500001, 0x1a000002, 0xe1a01005, 0xe1a0000b, 0xebfff546)
    sequence(a, 0x3180, 0xe1f00000)
    sequence(a, 0x2dd4, 0xe59f03a4, 0xe590100c, 0xe3a00000, 0xe12fff31, 0xe1a04000,
             0xe59f0390, 0xe590100c, 0xe3a0000a, 0xe12fff31, 0xe1a05000,
             0xe59f137c, 0xe5910020, 0xe12fff30, 0xe3540000, 0x0a000050)
    sequence(d, 0xc, 0xe1f0c7dc)
    sequence(d, 0xc7dc, 0xe51f1764, 0xe92d4010, 0xe5911040)
    sequence(d, 0xc810, 0xe350000a, 0x908ff100, 0xea000029, 0xea000009)
    sequence(d, 0xc848, 0xe281002c)
    sequence(d, 0xc844, 0xea00001b)
    sequence(d, 0xc8b8, 0xe2810a02, 0xe2800e47, 0xe8bd8010)
    sequence(d, 0x20, 0xe1f0cdac)
    sequence(d, 0xcdac, 0xe51f0d34, 0xe92d4010, 0xe5900040, 0xe3500000, 0x1a000008)
    sequence(d, 0xcde4, 0xe2801b09, 0xe59f21c8, 0xe2811098, 0xe280002c, 0xeb000bcd)
    sequence(d, 0xcfb8, 0x246c)
    sequence(d, 0xfd30, 0xe59f3020, 0xe5933058, 0xe12fff13)
    sequence(d, 0xfd58, 0xe8700000)
    # Resolve the import using the actual ramdisk library, including aligned
    # 32-byte copy loop and 8+4 byte remainder for length 0x246c.
    fs = spi[316432:]
    slib, _ = module(fs, 0xad4, b"slib.mod",
                     "78a2047e8345a1386da2fd2c3ae6739e70f5482ce40c45fb8b405721bf418dda")
    sequence(fs, 0xaf0, 0, 0x1c18, 0x3474, 0x3474, 0xe8700000)
    sequence(slib, 0x58, 0xe8700afc)
    sequence(slib, 0xafc, 0xea0003ea)
    sequence(slib, 0x1aac, 0xe92d4001, 0xeb000004, 0xe8bd8001)
    sequence(slib, 0x1ac8, 0xe3520003, 0x9a0000b0, 0xe210c003, 0x0a000008)
    sequence(slib, 0x1afc, 0xe2113003, 0x0a000090)
    sequence(slib, 0x1d48, 0xe2522020, 0xe92d4010, 0x3a000005, 0x28b15018, 0x28a05018,
             0x28b15018, 0x28a05018, 0x22522020, 0x2afffff9, 0xe1b0ce02, 0x28b15018,
             0x28a05018, 0x48b10018, 0x48a00018, 0xe1b0cf02, 0xe8bd4010, 0x24913004,
             0x24803004, 0x01a0f00e)
    sequence(a, 0x2e68, 0xe594000c, 0xe59f230c, 0xe5921144, 0xe12fff31)
    sequence(a, 0x2eb0, 0xe3550000, 0x0a00001b, 0xe5d50000, 0xe59f22bc, 0xe5921604, 0xe12fff31)
    sequence(a, 0x2f08, 0xe5d50004, 0xe59f226c, 0xe592161c, 0xe12fff31)


def profile(body):
    return word(body, 0x2c + 12), tuple(body[0x2470:0x2473]), body[0x2474]


def model(spi, d):
    for base in (0x7e0000, 0x7f0000):
        body = settings_file(spi, base)[4:]
        check(word(body, 0x2c+0x120) == 0, "saved gate")
        n = word(d, 0xcfb8)
        check(len(body) == 0x2498+n+16 and 0x2c+n == 0x2498, "block boundaries")
        # Hypothetical RAM copy only. Do not alter the gate or write any files.
        copied = body[:0x2c] + body[0x2498:0x2498+n] + body[0x2498:]
        check(profile(body) == (57, (18, 23, 0x43), 0), "primary profile")
        check(profile(copied) == (60, (20, 25, 0x40), 0), "post-copy profile")
        for data in (body, copied):
            for alt in (0, 1):
                for inhibit in (0, 1):
                    for request in (0, 1):
                        result = trace_gate(d, request, inhibit, profile(data)[1][:2], alt)
                        check(result == (0x84 if request and not inhibit else 0x83), "mute decision")
    print("RESTORE_COPY_OK. Gate stored zero. Conditional copy changes PLAY 57->60, levels 18/23->20/25.")
    print("Both flags zero. All 32 modeled gate decisions agree. No live gain or command inferred.")


if __name__ == "__main__":
    image = verified(Path(sys.argv[1]),
                     "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    _, desktop, app = load_image(image)
    verify_copy(image, desktop, app)
    model(image, desktop)
