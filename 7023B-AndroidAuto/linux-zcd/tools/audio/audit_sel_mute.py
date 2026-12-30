"""Read-only check of factory SEL / mute paths, independent of physical key identity."""
from pathlib import Path
import sys
from audit_panel_edges import profile
from audit_mcu_progress import APP, DESK, module, require, target, word


def verify(spi):
    keys = profile(spi)
    require(keys[11] == 0x224, "profile mute")
    fs = spi[0x24400:]
    a, _ = module(fs, 0x438, b"app_root.axf", APP)
    desktop, _ = module(fs, 0x1228, b"desktop.mod", DESK)
    entry = spi[0x27ec8:0x27ef0]
    require(entry.startswith(b"SelMuteflag\0") and word(entry, 32) == 0x331, "config entry")
    require(word(spi, 0x27800 + 4 * word(entry, 32)) == 1, "compiled flag")
    require(spi[0x28f8b:].startswith(b"SelMuteflag=1"), "text flag")
    require(a[0xbd3c:].startswith(b"SelMuteflag\0"), "key name")
    require(word(a, 0xbd48) == word(a, 0x67a4) == 0xc9e18, "flag address")
    for pc, expected in {
        0xbbd0: 0xe59f2170, 0xbbdc: 0xef001807,
        0x5e54: 0xe3500000, 0x5e60: 0xe350002e, 0x5e74: 0xe3500029,
        0x5e80: 0xe3500061, 0x5edc: 0xe59f08c0, 0x601c: 0xe59f0780,
        0x6024: 0xe3500001, 0x60a8: 0xe3a00001, 0x60b4: 0xe5901628,
        0x60b8: 0xe3a00000, 0x6120: 0xe3a00000, 0x612c: 0xe5901628,
        0x6130: 0xe3a00001, 0x96888: 0xe350002e, 0x96318: 0xe3500e7d,
    }.items():
        require(word(a, pc) == expected, hex(pc))
    require(target(a, 0x5ee8) == 0x6000 and target(a, 0x6028) == 0x6140, "flag branches")
    require(word(desktop, 0x628) == 0xe1f0d8fc, "desktop audio request")
    verify_cycle(a, spi)
    print("SEL_MUTE_OK physical_input=unknown")


def verify_cycle(a, spi):
    # Check both the selected control and the independent drawing dispatch.
    for pc, op in {
        0x3c3c8: 0xe3500001, 0x3c3d4: 0xe3500061, 0x3c3e0: 0xe3500029,
        0x3c3f8: 0xe3500057, 0x3c404: 0xe3500062, 0x3c40c: 0xe35000a9,
        0x3d7dc: 0xe2810001, 0x3d7e0: 0xe3a0100b, 0x3d7e8: 0xe5c41000,
        0x3d810: 0xe3a00002, 0x3d81c: 0xe5850018, 0x3fc90: 0xe3500018,
        0x3fc98: 0xe3a01018, 0x3c554: 0xe59f2e48, 0x3fec4: 0xc5580,
        0x3e5d4: 0xc5428, 0x3d3a4: 0xc52b0,
    }.items():
        require(word(a, pc) == op, hex(pc))
    for pc, dest in ((0x3c440, 0x3d7bc), (0x3c820, 0x3d7bc), (0x3d7e4, 0xafa88),
                     (0x3fca0, 0x3e1dc)):
        require(target(a, pc) == dest, hex(pc))
    theme = spi[0x277f54:0x277f54+1311536]
    names = {int.from_bytes(theme[i-2:i], "little"): theme[i:i+52].split(b"\0")[0]
             for i in range(0x54, 0x54+707*64, 64)}
    def label(i):
        return names[word(a, 0xc5428 + 4*i)].decode("ascii")
    expected = "BAS TRE BAL FAD EQ_OFF LOUD_OFF VOLUME BRIGHT CONTRAST SATURATION HUE".split()
    for i, name in enumerate(expected):
        renderer = word(a, 0xc5580 + 4*i)
        pc = renderer + (0x2c if i in (4, 5) else 0x24)
        require(target(a, pc) == 0x3e1dc, hex(pc))
        op = word(a, pc-8)
        require(op >> 8 == (0xe28210 if i in (4, 5) else 0xe3a010), hex(pc-8))
        require(label(op & 255) == "CONTROL_" + name + "_BMP", name)
        print(f"{i:02X} {name} handler={word(a, 0xc52b0+4*i):05X}")
    require(label(24) == "CONTROL_MUTE_BMP", "separate mute overlay")


if __name__ == "__main__":
    verify(Path(sys.argv[1]).read_bytes())
