"""Offline dump of KEY_IC panel_key profile tables. No device access.

0x1424 is the panel_key profile 1 lookup and 0x16C4 is the payload type 2
release lookup. Payload types 0 and 1 share the panel_key profile table.
"""
from pathlib import Path
import sys
from audit_steer_music import section, KEY, word, target

spi = Path(sys.argv[1]).read_bytes()
k, data, base = section(spi[316432:572432], 0x468, b"key_ic.drv", KEY)
print("profile1 lookup 1424")
for pc in range(0x1424, 0x1480, 4):
    ins = word(k, pc)
    extra = ""
    t = target(k, pc)
    if t is not None:
        extra = f" -> {t:04X}"
    print(f"{pc:04X} {ins:08X}{extra}")
print("payload type 2 up 16C4")
for pc in range(0x16C4, 0x1720, 4):
    ins = word(k, pc)
    extra = ""
    t = target(k, pc)
    if t is not None:
        extra = f" -> {t:04X}"
    print(f"{pc:04X} {ins:08X}{extra}")
for pc in (0x127C, 0x1288, 0x138C, 0x162C):
    ins = word(k, pc)
    imm = ins & 0xFFF
    lit = pc + 8 + imm
    val = word(k, lit)
    print(f"load {pc:04X} lit {lit:04X} val {val:08X}")
    if 0xE0000000 <= val <= 0xF0000000:
        off = val - base
        words = [word(data, off + 4 * i) for i in range(32)]
        print(" table", " ".join(f"{x:03X}" for x in words))
