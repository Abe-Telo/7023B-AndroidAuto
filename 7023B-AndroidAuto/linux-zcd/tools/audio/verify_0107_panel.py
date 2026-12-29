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
    table = [word(data, start + 4 * i) for i in range(32)]
    print("KEY_IC table VA", hex(word(k, 0x19F8)))
    print("profile0", " ".join(f"{x:03X}" for x in table))
    expect = [0x223, 0x22F, 0x212, 0x215, 0x216, 0, 0, 0x20C,
              0x20D, 0x229, 0x217, 0x224, 0x223, 0x22B, 0, 0,
              0, 0x22F, 0x202, 0x215, 0x216, 0x206, 0x207, 0x229,
              0x225, 0x223, 0x218, 0x211, 0x211, 0, 0, 0x22A]
    require(table == expect, "table")
    header = (Path(__file__).resolve().parents[1] / "ui/zcd_panel_table.h").read_text()
    body = header.split("zcd_factory_map[ZCD_PANEL_INDEX_N]", 1)[1].split("{", 1)[1].split("}", 1)[0]
    require([int(v, 0) for v in body.split(",")] == table, "linux table")
    require(word(k, 0x1370) == 0xE3530000 and word(k, 0x1378) == 0xE5D20005, "rx10")
    require(word(k, 0x1610) == 0xE3530000 and word(k, 0x1618) == 0xE5D20005, "rx11")
    # r3 holds key_para.panel_key, loaded at 0x1938 into 0xE0A04868.
    require(word(k, 0x1264) == 0xE5903004 and word(k, 0x1A00) + 4 == word(k, 0x1ACC), "panel_key load")
    require(word(k, 0x1358) == 0xEA000004 and word(k, 0x135C) == 0xEA000003, "rx10 types 0 and 1")
    require(word(k, 0x12A4) == 0xE35C0000 and word(k, 0x12A8) == 0x135C0001 and
            word(k, 0x12AC) == 0x0A0000D7, "rx11 types 0 and 1")
    require(word(k, 0x1384) == 0xE3530001 and word(k, 0x1624) == 0xE3530001, "profile1")
    t1 = word(k, 0x1A10)
    t1_words = [word(data, t1 - base + 4 * i) for i in range(32)]
    print("profile1 table VA", hex(t1))
    print("profile1", " ".join(f"{x:03X}" for x in t1_words))
    require(t1 == 0xE0A03940 and word(k, 0x19F4) - t1 == 0x80, "profile1 spacing")
    require(t1_words == [0, 0x223, 0, 0, 0, 0x20D, 0, 0x20C, 0, 0x229] + [0] * 21 + [0x22A],
            "profile1 table")
    print("RX10/11 payload types 0 and 1 use the panel_key profile table; 0xE0A03940 is profile 1")
    require(word(k, 0x1338) == 0xE35C001C and word(k, 0x1344) == 0xEA00013F and
            word(k, 0x1850) == 0xE352000B and word(k, 0x1A7C) == 0xE0A0490C, "rx1c")
    print("RX1C stores a byte and four 16-bit fields at 0xE0A0490C")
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
