#!/usr/bin/env python3
"""Independent read-only check of factory panel, SEL and headlight tables.

Reads the SPI backup only. Does not open UART, I2C, SPI devices or the SD card.
"""
from hashlib import sha256
from pathlib import Path
import sys

from audit_steer_music import KEY, SPI, section, require, word
from audit_mcu_progress import APP, firmware


def lights(adc):
    return adc <= 35 or (46 <= adc <= 57)


def main():
    spi = Path(sys.argv[1]).read_bytes()
    require(sha256(spi).hexdigest() == SPI, "wrong SPI")
    print("SPI", SPI)
    print("panel_key compiled", word(spi, 0x27800 + 0xBD0), "byte", spi[0x283D0])
    require(word(spi, 0x27800 + 0xBD0) == 0, "profile")
    k, data, base = section(spi[316432:572432], 0x468, b"key_ic.drv", KEY)
    start = word(k, 0x19F8) - base
    table = [word(data, start + 4 * i) for i in range(16)]
    print("KEY_IC table VA", hex(word(k, 0x19F8)))
    print("profile0", " ".join(f"{x:03X}" for x in table))
    expect = [0x223, 0x22F, 0x212, 0x215, 0x216, 0, 0, 0x20C,
              0x20D, 0x229, 0x217, 0x224, 0x223, 0x22B, 0, 0]
    require(table == expect, "table")
    require(word(k, 0x1370) == 0xE3530000 and word(k, 0x1378) == 0xE5D20005, "rx10")
    require(word(k, 0x1610) == 0xE3530000 and word(k, 0x1618) == 0xE5D20005, "rx11")
    require(word(k, 0x1384) == 0xE3530001 and word(k, 0x1624) == 0xE3530001, "rx type1")
    t1 = word(k, 0x1A10)
    t1_words = [word(data, t1 - base + 4 * i) for i in range(16)]
    print("type1 table VA", hex(t1))
    print("type1", " ".join(f"{x:03X}" for x in t1_words))
    require(t1_words == [0, 0x223, 0, 0, 0, 0x20D, 0, 0x20C, 0, 0x229, 0, 0, 0, 0, 0, 0],
            "type1 table")
    print("RX10/11 type 0 uses profile-zero table; type 1 uses 0xE0A03940")
    print("SelMuteflag text", spi[0x28F8B:0x28F8B + 14])
    print("SelMuteflag compiled", word(spi, 0x284C4))
    require(spi[0x28F8B:].startswith(b"SelMuteflag=1"), "text flag")
    require(word(spi, 0x284C4) == 1, "compiled flag")
    app, _, _ = firmware(spi)
    print("app_root 0xBAB8 words:")
    for pc in range(0xBAB8, 0xBB40, 4):
        print(f"  {pc:04X} {word(app, pc):08X}")
    print("headlight class 32", "ON" if lights(32) else "OFF")
    print("headlight class 39", "ON" if lights(39) else "OFF")
    require(lights(32) and not lights(39), "39/32")
    for adc in (0, 35, 36, 45, 46, 57, 58, 63):
        print(f"adc {adc} {'ON' if lights(adc) else 'OFF'}")
    print("VERIFY_0107_PANEL_OK")


if __name__ == "__main__":
    main()
