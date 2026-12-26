"""Read-only checks for the direct V7.33 driver and KEY_IC in this radio's SPI file."""
import argparse
from pathlib import Path

from audit_factory_audio import check, verified
from audit_factory_startup import module
from audit_standby import sequence


def inspect(spi):
    fs = spi[316432:316432 + 256000]
    u, _ = module(fs, 0xa14, b"uart_com.drv",
                  "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e")
    k, _ = module(fs, 0x468, b"key_ic.drv",
                  "d9b830883d15ce3993b9c0918558e5ddcbefe7217ca74975eefee5371de65268")
    check(u[0x208c:].startswith(b"V7.33"), "direct version")
    sequence(u, 0xc24, 0xe2805f18)
    sequence(u, 0x1010, 0xe51f53f4)
    sequence(u, 0x1024, 0xe2854c02)
    sequence(u, 0x2b88, 0xe2806118)
    # RX 30..32. The count byte is also the first byte copied.
    for pc, dest in ((0x1ae4, 0xe2850050), (0x1b28, 0xe2850f46), (0x12e4, 0xe2850e1e)):
        sequence(u, pc + 12, 0xe5da6002, 0xe3a010c8, dest, 0xe35600c8, 0x83a060c8)
        sequence(u, pc + 36, 0xe1a02006, 0xe28a1002, dest)
        sequence(u, pc + 60, 0xef000f07)
    sequence(u, 0x1b80, 0xe0800401, 0xe1c504bc)
    sequence(u, 0x1bb0, 0xe1c504be)
    sequence(u, 0x1df0, 0x02000008, 0x02000009, 0x0200000b, 0x0200000c)
    sequence(u, 0x145c, 0x0200000a)
    print("30..34 counted buffers, two word stores and notification IDs verified")

    # RX 40 takes the greater-than branch and misses both KEY_IC cases.
    sequence(u, 0x1380, 0xe1c40bb0, 0xe3a00040, 0xe5c80000, 0xea0001a5)
    sequence(k, 0x1248, 0xe35c001a)
    sequence(k, 0x1258, 0xca000030)
    sequence(k, 0x1320, 0xe35c001b)
    sequence(k, 0x1338, 0xe35c001c, 0x1a0000b0)
    sequence(k, 0x1604, 0xe8bd8ff8)
    sequence(u, 0x1bd4, 0xe1c41bb2)
    check(u[0x1e00:].startswith(b"kadc_max=%d %d %d %d"), "ADC label")
    sequence(u, 0x1c24, 0xeb00018d)
    sequence(u, 0x2298, 0xe3a010a9)
    sequence(u, 0x22a0, 0xe59f18e0, 0xe1d12bb2)
    sequence(u, 0x230c, 0xebffff8e)
    print("40 callback fall-through, 41 kadc_max and A9 writer path verified")

    sequence(u, 0x1390, 0xe3500042, 0x0a000224, 0xe3500050)
    sequence(u, 0x1c34, 0xe5c502bf)
    sequence(u, 0x1c4c, 0xe3a01018, 0xe5ca02c0, 0xe5d70004, 0xeb0009af,
             0xe5ca12de, 0xe5d70005, 0xe3a0103c, 0xeb0009ab)
    sequence(u, 0x1c74, 0xe356001e, 0xe5ca12fc, 0x3affffed)
    sequence(u, 0x118, 0xe35000aa, 0x0a000019)
    sequence(u, 0x18c, 0xeb000971)
    sequence(u, 0x27ac, 0xe350005b, 0xe5c21004, 0x3afffff8)
    print("42 prefix + 30 triples, AA 91-byte loop verified")

    sequence(u, 0x13ac, 0xe1c40bbc, 0xe5d502be, 0xe5da1004, 0xe3c00001,
             0xe2011001, 0xe1800001, 0xe5c502be)
    sequence(u, 0x1520, 0xe5da0003)
    sequence(u, 0x156c, 0xe5d522be, 0xe2000080, 0xe3c22002, 0xe1820320, 0xe5c502be)
    sequence(u, 0x2510, 0xe59f0670, 0xe3a01000, 0xe1c01bbc)
    sequence(u, 0x252c, 0xe1c01bba, 0xe2400c02, 0xe5d012be)
    sequence(u, 0x253c, 0xe3c11001, 0xe5c012be)
    sequence(u, 0x256c, 0xe3a010d0)
    sequence(u, 0x25f4, 0xe3a010d2)
    sequence(u, 0xe4, 0xe3500081, 0x0a000013)
    sequence(u, 0x140, 0xeb000874)
    sequence(u, 0x2354, 0xe3a00081, 0xe5c50003, 0xe1a00006, 0xe3a01009, 0xeb0007ec)
    sequence(u, 0x2394, 0xebffff6c)
    print("50/D0 shared state, 13 neighboring bit, D2 and 81 paths verified")
    print("AUDIT_V733_EXTENDED_OK")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("backup", type=Path)
    inspect(verified(parser.parse_args().backup,
                     "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"))
