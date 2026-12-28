"""Read-only audit of factory EQ presets, loudness and the call route.

Compares the compiled zcd-aux helper with the factory tables. No I2C write.
"""
import argparse
import subprocess
from hashlib import sha256
from pathlib import Path
from struct import unpack_from

from audit_0104_reverse import walk
from audit_mcu_progress import APP, DESK, SPI, module, require, target, word

AUX = Path(__file__).resolve().parent / "zcd-aux"


def plan(*args):
    out = subprocess.check_output([str(AUX), *map(str, args)], text=True)
    require("dry-run: no I2C bytes sent" in out, args)
    return [int(l.split()[-1], 16) for l in out.splitlines() if l.startswith("  i2c ")]


def refused(*args):
    r = subprocess.run([str(AUX), *map(str, args)], capture_output=True, text=True)
    require(r.returncode == 2 and "i2c" not in r.stdout, args)


def pins(buf, table):
    for pc, want in table.items():
        require(word(buf, pc) == want, hex(pc))


def verify(spi):
    require(sha256(spi).hexdigest() == SPI, "wrong backup")
    fs = spi[0x24400:]
    a, _ = module(fs, 0x438, b"app_root.axf", APP)
    d, _ = module(fs, 0x1228, b"desktop.mod", DESK)
    files = dict(walk(fs, word(fs, 8), word(fs, 12)))
    x, x1 = files["drv/AuxDevice.drv#0"], files["drv/AuxDevice.drv#1"]
    lang = files["apps/lang.bin"]

    # Volume, tone and EQ tables.
    require(word(x, 0xa3c) == 0xe3510027 and word(x, 0xf98) == 0xe0e01ea4, "volume clamp")
    vol = x1[0x24:0x24 + 40]
    for i, v in enumerate(vol):
        require(plan("plan-vol-only", "--vol", i) == [v], ("volume", i))
    require(word(x, 0xf9c) == 0xe0e01e50 and word(x, 0xae4) == 0xe3811060 and word(x, 0xb30) == 0xe3811070, "tone")
    tone = x[0x1e50:0x1e50 + 15]
    for s in range(-7, 8):
        require(plan("plan-bass", "--step", s) == [0x60 | tone[s + 7]], ("bass", s))
        require(plan("plan-treble", "--step", s) == [0x70 | tone[s + 7]], ("treble", s))
    refused("plan-bass", "--step", 8)
    refused("plan-treble", "--step", -8)
    pins(x, {0xb94: 0xe3540004, 0xb9c: 0x23a04003, 0xbac: 0xe7d61084, 0xbb8: 0xe5d01001, 0xfa0: 0xe0e01e48})
    require(target(x, 0x12c + 4 * 6) == 0x19c and target(x, 0x1a4) == 0x30 and target(x, 0x34) == 0xb84, "ioctl 6")
    require(target(x, 0xbb0) == 0xaac and target(x, 0xbc4) == 0xaf8, "EQ writes")
    eq = [tuple(x[0x1e48 + 2 * i:0x1e4a + 2 * i]) for i in range(4)]
    require(eq == [(0, 0), (3, 1), (4, 6), (0, 4)], eq)
    for i, (b, t) in enumerate(eq):
        require(plan("plan-eq", "--preset", i) == [0x60 | tone[b + 7], 0x70 | tone[t + 7]], ("eq", i))
    refused("plan-eq", "--preset", 4)
    refused("plan-eq")

    # Preset and loudness labels.
    labels = {}
    for o in range(0x61ac, 0x6240, 12):
        lid, p, n = unpack_from("<HII", lang, o - 2)
        labels[lid] = lang[p:p + n].rstrip(b"\0").decode()
    names = [labels[word(a, 0xc5284 + 4 * i)] for i in range(4, 10)]
    require(names == ["User", "Classic", "Rock", "Pop", "Loud Off", "Loud On"], names)
    require(word(a, 0x3a1d0) == 0xc5284 and word(a, 0x3a188) == 0xe7920104, "label table")
    for i in range(4):
        pc = 0x3afbc + 0x28 * i
        pins(a, {pc: 0xe1d000b8, pc + 4: 0xe3500000 | i, pc + 0x14: 0xe3a01004 + i})
        require(target(a, pc + 0x1c) == 0x3a150, ("preset label", i))
    pins(a, {0x3b0c0: 0xe1d000ba, 0x3b0d4: 0xe3a01008, 0x3b0ec: 0xe3a01009,
             0x3977c: 0xe2851fca, 0x38904: 0xe2840fca, 0x39d54: 0xe1c400b8, 0x39d78: 0xe5921608,
             0x39dcc: 0xe592161c})
    require(target(a, 0x39784) == 0x3a1d8 and target(a, 0x38908) == 0x39d34, "EQ state")
    require(word(d, 0x608) == 0xe1f00000 + 0x8504 and word(d, 0x8524) == 0xe3a01006, "EQ setter")

    # Loudness always starts from the cached base source.
    pins(x, {0xe04: 0xe3520000, 0xe08: 0x03811044, 0xe0c: 0x13811040})
    require(word(d, 0x61c) == 0xe1f00000 + 0x83ac and target(d, 0x83d0) == 0x8280 and word(d, 0x83e0) == 0xe3a01009,
            "loudness setter")
    pins(d, {0x8420: 0xe3540043, 0x842c: 0xe3540041, 0x8430: 0x13540042, 0x843c: 0xe3540049, 0x8440: 0x13540050})
    for src in (0x41, 0x42, 0x43, 0x49, 0x50):
        require(plan("plan-mod", "--src", hex(src), "--loudness", 0) == [src | 0x44], ("off", src))
        require(plan("plan-mod", "--src", hex(src), "--loudness", 1) == [src | 0x40], ("on", src))
        refused("plan-mod", "--src", hex(src | 0x44), "--loudness", 1)

    # Factory Bluetooth app opens 0x50 and unmutes during calls.
    pins(a, {0x1a4dc: 0xe5901600, 0x1a4e0: 0xe3a00050, 0x1a4f0: 0xe3500002, 0x1a510: 0xe5901628,
             0x1a514: 0xe3a00001, 0x1a530: 0xe3500004, 0x1a618: 0xe59016e4, 0x1a638: 0xe5901604,
             0x196bc: 0xe3500004, 0x196cc: 0xe3500007, 0x196dc: 0xe3500005, 0x196ec: 0xe3500006,
             0x19700: 0xe5901628, 0x19704: 0xe3a00001})
    require(target(a, 0x1a728) == 0x1a4d4 and word(d, 0x628) == 0xe1f00000 + 0xd8fc, "call route")

    # Speaker corners and pairs.
    for bal, fad, want in ((0, 0, "9f c0 bf ff"), (0, 30, "80 df bf ff"), (30, 0, "9f df bf e0"),
                           (30, 30, "9f df a0 ff"), (0, 15, "80 c0 bf ff"), (30, 15, "9f df a0 e0"),
                           (15, 0, "9f c0 bf e0"), (15, 30, "80 df a0 ff"), (15, 15, "80 c0 a0 e0")):
        require(plan("plan-speakers", "--bal", bal, "--fad", fad) == list(bytes.fromhex(want)), (bal, fad))
    print("EQ_0104_OK volume=40 bass=15 treble=15 presets=4 loudness=5 call_route=0x50")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("spi", type=Path)
    verify(parser.parse_args().spi.read_bytes())
