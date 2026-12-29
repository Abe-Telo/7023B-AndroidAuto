"""Offline dump of KEY_IC down/up/repeat helpers. No device access."""
from pathlib import Path
import sys
from audit_steer_music import section, KEY, word, target

spi = Path(sys.argv[1]).read_bytes()
k, data, base = section(spi[316432:572432], 0x468, b"key_ic.drv", KEY)
print("KEY_IC 0x11B4-0x1234")
for pc in range(0x11B4, 0x1238, 4):
    ins = word(k, pc)
    extra = ""
    t = target(k, pc)
    if t is not None:
        extra = f" -> {t:04X}"
    print(f"{pc:04X} {ins:08X}{extra}")
print("dispatch 1600", hex(target(k, 0x1600) or 0), "1840", hex(target(k, 0x1840) or 0))
print("RX 0x1C path 1338-1344", hex(word(k, 0x1338)), hex(word(k, 0x1340)), hex(target(k, 0x1344) or 0))
