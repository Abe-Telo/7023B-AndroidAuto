"""Run with the original SPI file. No device access."""
import sys
from pathlib import Path
from audit_panel_edges import profile
from audit_steer_music import section, KEY, word, require

spi = Path(sys.argv[1]).read_bytes()
profile(spi)  # validates SPI hash and profile-zero dispatch
k, data, base = section(spi[316432:572432], 0x468, b"key_ic.drv", KEY)
for pc, instruction in {
    0x1360: 0xea00006e, 0x136c: 0xea0000a5,
    0x1520: 0xe5d20005, 0x1524: 0xe59f14d8, 0x1528: 0xe200000f,
    0x152c: 0xeaffffbc, 0x1424: 0xe7910100,
    0x12b8: 0x059f1744, 0x12bc: 0x0200000f, 0x12c0: 0x0a0000ff,
    0x16c4: 0xe7910100, 0x1608: 0xe59f0468, 0x160c: 0xeafffffb,
    0x1a78: 0x22a, 0x1a04: 0xe0a04340,
}.items():
    require(word(k, pc) == instruction, hex(pc))
table = [word(data, 0xe0a04340 - base + 4*i) for i in range(16)]
require(table == [0x215,0x224,0x216,0x20d,0x26d,0x20c,0x218,0x217,
                  0x223,0,0x20d,0x20c,0x224,0x237,0x228,0x202], "type 2")
print("PANEL_EXTRA_OK")
