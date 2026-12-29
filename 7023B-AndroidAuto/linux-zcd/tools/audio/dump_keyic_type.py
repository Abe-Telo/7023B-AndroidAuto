"""Offline dump of KEY_IC RX 0x10/0x11 type handling. No device access."""
from pathlib import Path
import sys
from audit_steer_music import section, KEY, word, target

spi = Path(sys.argv[1]).read_bytes()
k, data, base = section(spi[316432:572432], 0x468, b"key_ic.drv", KEY)
print("KEY_IC around RX 0x10")
for pc in range(0x1238, 0x13A0, 4):
    ins = word(k, pc)
    extra = ""
    t = target(k, pc)
    if t is not None:
        extra = f" -> {t:04X}"
    print(f"{pc:04X} {ins:08X}{extra}")
print("--- RX 0x11 ---")
for pc in range(0x15E0, 0x1660, 4):
    ins = word(k, pc)
    extra = ""
    t = target(k, pc)
    if t is not None:
        extra = f" -> {t:04X}"
    print(f"{pc:04X} {ins:08X}{extra}")
print("type words", hex(word(k, 0x1370)), hex(word(k, 0x1374)), hex(word(k, 0x1378)),
      hex(word(k, 0x1610)), hex(word(k, 0x1614)), hex(word(k, 0x1618)))
