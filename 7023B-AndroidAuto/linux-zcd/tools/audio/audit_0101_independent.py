"""Independent 0101 factory and 0100 log checks. No device I/O."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
import sys

from audit_factory_audio import check, verified, word
from audit_factory_startup import module
from audit_power_pair import load_image
from audit_standby import sequence


def b_target(pc, w):
    imm = w & 0xFFFFFF
    if imm & 0x800000:
        imm -= 0x1000000
    return pc + 8 + imm * 4


def parse_frames(data):
    frames = []
    i = 0
    while i + 5 <= len(data):
        if data[i] != 0x55 or data[i + 1] != 0xAA:
            i += 1
            continue
        length = data[i + 2]
        total = length + 5
        if i + total > len(data):
            break
        frame = data[i:i + total]
        chk = ((~sum(frame[2:-1])) + 1) & 0xFF
        if chk != frame[-1]:
            i += 1
            continue
        frames.append((frame[3], frame[4:-1]))
        i += total
    return frames


def factory(spi):
    _, desktop, app = load_image(spi)
    sequence(app, 0x12348, 0xE59106F4)
    sequence(app, 0x12354, 0xE59F1920, 0xE591063C, 0xE12FFF30, 0xE1A04000,
             0xE3540001, 0x1A00000B)
    sequence(app, 0x12370, 0xE590164C, 0xE3A00000)
    sequence(app, 0x12380, 0xE5901628, 0xE3A00001)
    sequence(app, 0x12390, 0xE5901600, 0xE3A00050)
    sequence(desktop, 0x63C, 0xE1F02C70)
    sequence(desktop, 0x2C70, 0xE59F0044, 0xE92D4010, 0xE5900000, 0xE5900004,
             0xE3500000, 0x03E00000, 0x08BD8010, 0xE3A01000,
             0xEF001008, 0xE3500000, 0x03A00001, 0x13A00000)
    check(desktop[0x2CC0:].startswith(b"reverse_det\0key_ic_para\0"), "keys")
    sequence(app, 0x3D70, 0xE591063C, 0xE12FFF30, 0xE3500001)
    sequence(app, 0x94E0, 0xE591063C, 0xE12FFF30, 0xE1A04000, 0xE3740001)
    sequence(app, 0x309BC, 0xE5901600, 0xE3A00042)
    sequence(app, 0x30B90, 0xE5901600, 0xE3A00049)
    sequence(desktop, 0x8408, 0xE92D4070)
    sequence(desktop, 0x8454, 0xE3A01004)
    u, _ = module(spi[316432:316432 + 256000], 0xA14, b"uart_com.drv",
                  "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e")
    check(word(u, 0x1260) == 0x908FF100, "rx jump")
    check(b_target(0x127C, word(u, 0x127C)) == 0x1608, "0x14 handler")
    check(b_target(0x1280, word(u, 0x1280)) == 0x16C4, "0x15 handler")
    sequence(u, 0x16C4, 0xE5DA1002, 0xE5DA0000, 0xE3A07001, 0xE2811002, 0xE1500001)
    print("AUDIT_0101_FACTORY_OK")


def replay(folder):
    menu = verified(folder / "menu.log",
                    "3ec79c7e0210a47bada7f42eb893d160012753ecb605fad224d800619d09a33f")
    rx = verified(folder / "mcu-svc-rx.bin",
                  "38a9bab94a202090c2d01c92fd6a03d0d56d05c5a4a10959f6461d5f95e084d2")
    text = menu.decode("latin1")
    before, bt = text.split("MENU BLUETOOTH START", 1)
    acks = [ln for ln in before.splitlines() if ln.startswith("ack i2c 0x44 cmd ")]
    check(acks[-5:] == [
        "ack i2c 0x44 cmd 0x3f",
        "ack i2c 0x44 cmd 0x9f",
        "ack i2c 0x44 cmd 0xbf",
        "ack i2c 0x44 cmd 0xdf",
        "ack i2c 0x44 cmd 0xff",
    ], "mute acks")
    check(not any(ln.startswith("ack i2c 0x44") for ln in bt.splitlines()), "later ack")
    check("plan-bt" not in bt and "zcd-aux" not in bt, "later aux")
    check("i2c 0x44 cmd 0x50" not in text, "source 0x50 write")
    frames = parse_frames(rx)
    check(len(frames) == 2798, "frame count")
    cmds = Counter(cmd for cmd, _ in frames)
    check(cmds[0x12] == 1717 and cmds[0x13] == 350 and cmds[0x14] == 144, "counts")
    check(cmds[0x15] == 242 and cmds[0x30] == 1 and cmds[0x31] == 1, "counts2")
    check(cmds[0x33] == 172 and cmds[0x34] == 171, "counts3")
    p14 = Counter(payload.hex() for cmd, payload in frames if cmd == 0x14)
    check(p14 == Counter({"0305": 24, "0402": 20, "0403": 20, "0404": 40, "0505": 40}),
          "0x14 pairs")
    p15 = [payload for cmd, payload in frames if cmd == 0x15]
    check(all(len(p) == 14 and p[0] == 0x0C for p in p15), "0x15 shape")
    last = Counter(p[-1] for p in p15)
    check(last[0] == 231 and last[1] == 11, "0x15 last")
    print("AUDIT_0101_REPLAY_OK")


if __name__ == "__main__":
    factory(verified(Path(sys.argv[1]),
                     "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"))
    replay(Path(sys.argv[2]))
