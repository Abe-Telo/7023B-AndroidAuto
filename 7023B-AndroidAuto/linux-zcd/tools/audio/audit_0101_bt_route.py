"""Independent factory Bluetooth speaker-route audit. No device I/O."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
import re
import sys

from audit_factory_audio import check, verified, word
from audit_factory_startup import module
from audit_normal_gain import settings_file
from audit_power_pair import load_image
from audit_standby import bl_target, sequence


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
    uart, desk, app = load_image(spi)
    aux, _ = module(spi[0x24400:], 0xA80, b"AuxDevice.drv",
                    "4be5ea6fcd5a7f4f859fb3894e66dc1de9376ede73c0d47ce9ae2818b66904f3")

    sequence(app, 0x12340, 0xE92D40F8, 0xE59F1930, 0xE59106F4, 0xE12FFF30,
             0xE1A05000, 0xE59F1920, 0xE591063C, 0xE12FFF30, 0xE1A04000,
             0xE3540001, 0x1A00000B)
    sequence(app, 0x12370, 0xE590164C, 0xE3A00000, 0xE12FFF31)
    sequence(app, 0x12380, 0xE5901628, 0xE3A00001, 0xE12FFF31)
    sequence(app, 0x12390, 0xE5901600, 0xE3A00050, 0xE12FFF31)
    sequence(app, 0x1878, 0xE5D50008, 0xE3500002, 0x1A000004)
    sequence(app, 0x1888, 0xE5901600, 0xE3A00049)
    sequence(app, 0x189C, 0xE5901600, 0xE3A00050)
    sequence(app, 0x18AC, 0xE5901628, 0xE3A00001)
    sequence(app, 0xB864, 0xE51F016C, 0xE5900000, 0xE3500004, 0x3A000008)
    sequence(app, 0xB878, 0xE59016E4, 0xE3A00001, 0xE12FFF31)
    sequence(app, 0xB888, 0xE5901628, 0xE3A00001)
    sequence(app, 0xB89C, 0xE59016E4, 0xE3A00000)
    sequence(app, 0xB8AC, 0xE5901628, 0xE3A00000)
    sequence(app, 0xB8CC, 0xE5901604)

    check(word(desk, 0x600) == 0xE1F08408, "slot 0x600")
    check(word(desk, 0x604) == 0xE1F084A0, "slot 0x604")
    check(word(desk, 0x61C) == 0xE1F083AC, "slot 0x61C")
    check(word(desk, 0x5FC) == 0xE1F0831C, "slot 0x5FC")
    check(word(desk, 0x6E4) == 0xE1F08C6C, "slot 0x6E4")
    check(word(desk, 0x6E8) == 0xE1F08C7C, "slot 0x6E8")
    sequence(desk, 0x8408, 0xE92D4070)
    sequence(desk, 0x843C, 0xE3540049, 0x13540050, 0x0A000000, 0xE3A04049)
    sequence(desk, 0x8454, 0xE3A01004)
    check(bl_target(0x8478, word(desk, 0x8478)) == 0x8264, "cache source")
    check(bl_target(0x8480, word(desk, 0x8480)) == 0x831C, "read flag")
    check(bl_target(0x8484, word(desk, 0x8484)) == 0x83AC, "apply modifier")
    sequence(desk, 0x831C, 0xE92D4010, 0xE3A0000A)
    sequence(desk, 0x8328, 0xE5D00004)
    sequence(desk, 0x83AC, 0xE92D4038, 0xE1A04000)
    sequence(desk, 0x83E0, 0xE3A01009)
    sequence(desk, 0x8294, 0xE92D4010, 0xE3A0000A)
    check(bl_target(0x82A4, word(desk, 0x82A4)) == 0x8C7C, "volume getter uses alternate")
    sequence(desk, 0x82A8, 0xE3500001, 0x15D40000, 0x05D40001)
    sequence(desk, 0xD8FC, 0xE51F1074, 0xE92D4010, 0xE3500000)
    sequence(desk, 0xD914, 0xE3A00083)
    sequence(desk, 0xD974, 0xE3A00084)

    sequence(aux, 0xA10, 0x15C21003, 0x13A02001, 0x128D1004, 0x1BFFFFC2)
    sequence(aux, 0xE04, 0xE3520000, 0x03811044, 0x13811040)
    # Source-only ioctl 4 and full initialization are distinct paths.
    for site, target in ((0x184, 0x10), (0x14, 0xA00), (4, 0xF20),
                         (0xF40, 0xF50), (0xF4C, 0xA00), (0xF58, 0xA00),
                         (0xF60, 0xD4C), (0xF6C, 0xB84), (0xF78, 0xA28),
                         (0xF88, 0xB84), (0xE10, 0xA00)):
        check(bl_target(site, word(aux, site)) == target, f"Aux branch {site:#x}")
    sequence(aux, 0xF20, 0xE92D4070)
    sequence(aux, 0xF34, 0xE5D40002, 0xE3500000, 0x15C46003, 0x1A000002)
    sequence(aux, 0xF64, 0xE5D41001)
    sequence(aux, 0xF70, 0xE5D41000)
    sequence(aux, 0xF7C, 0xE5D41001)
    sequence(desk, 0x837C, 0xE3A01001)
    sequence(desk, 0x8454, 0xE3A01004)
    flags = [settings_file(spi, base)[0x2474 + 4] for base in (0x7E0000, 0x7F0000)]
    check(flags == [0, 0], "saved modifier flag")
    levels = [settings_file(spi, base)[0x2474:0x2476] for base in (0x7E0000, 0x7F0000)]
    check(levels == [b"\x12\x17", b"\x12\x17"], "saved ordinary/alternate levels")

    cfg = spi[0x27800:0x27800 + 0xD44]
    check(cfg.find(b"bt_volume") == 1216, "bt_volume name")
    check(cfg.find(b"CAR-KIT") > 0, "bt name")
    check(cfg.count(bytes([25])) == 1, "single 25")
    idx25 = cfg.find(bytes([25, 0, 0, 0]))
    check(idx25 > 0 and cfg[idx25 - 4:idx25] == bytes([0x14, 0, 0, 0]), "bt_volume 25 after 20")

    sequence(uart, 0x1608, 0xE51F6F5C, 0xE5DA0003, 0xE5D61003)
    sequence(uart, 0x1638, 0xE5DA0002, 0xE5D61002)
    sequence(uart, 0x16C4, 0xE5DA1002, 0xE5DA0000, 0xE3A07001)
    sequence(app, 0x123D0, 0xE59016F8)
    check(word(desk, 0x6F4) == 0xE1F08754, "ioctl 9 getter slot")
    sequence(desk, 0x87AC, 0xE3A01009)
    print("AUDIT_0101_BT_ROUTE_OK")
    print("factory source setter 0x8408 writes ioctl4 then ioctl9")
    print("desktop 0x8330 uses ioctl 1 first-open; Bluetooth switch-in uses 0x8408 ioctl 4")
    print("F20 writes source twice only when state+2 is zero")
    print("saved flag 0 maps Bluetooth 0x50 to 0x54")
    print("Bluetooth volume getter selects record10 byte1 when alternate=1")
    print("factory bt_volume=25; diagnostic stays at conservative 20")


def replay(folder):
    menu = verified(folder / "menu.log",
                    "3ec79c7e0210a47bada7f42eb893d160012753ecb605fad224d800619d09a33f")
    rx = verified(folder / "mcu-svc-rx.bin",
                  "38a9bab94a202090c2d01c92fd6a03d0d56d05c5a4a10959f6461d5f95e084d2")
    text = menu.decode("latin1")
    frames = parse_frames(rx)
    check(len(frames) == 2798, "frame count")
    p14 = [payload.hex() for cmd, payload in frames if cmd == 0x14]
    check(Counter(p14) == Counter({"0305": 24, "0402": 20, "0403": 20, "0404": 40, "0505": 40}),
          "0x14 pairs")
    rows = re.findall(r"MCU RX time=(\S+ \S+) cmd=0x14 .* ([0-9A-F]{2} [0-9A-F]{2})$",
                      text, re.M)
    check(len(rows) == 144, "menu 0x14 lines")
    first = {}
    last = {}
    for when, pair in rows:
        key = pair.replace(" ", "").lower()
        first.setdefault(key, when)
        last[key] = when
    check(first["0402"].endswith("00:05:01"), "first 0402")
    check(first["0404"].endswith("00:05:16"), "first 0404")
    check(first["0305"].endswith("00:05:45"), "first 0305")
    check(first["0505"].endswith("00:06:51"), "first 0505")
    check(first["0403"].endswith("00:07:30"), "first 0403")
    windows = []
    current = "pre"
    for line in text.splitlines():
        if line.startswith("BT WINDOW "):
            current = line.split()[2]
        if "cmd=0x14 " in line:
            pair = line.split()[-2] + line.split()[-1]
            windows.append((current, pair.lower()))
    by = {}
    for win, pair in windows:
        by.setdefault(win, Counter())[pair] += 1
    check("0403" in by.get("play", {}), "play window has 0403")
    check("0404" in by.get("pause", {}), "pause window has 0404")
    check("0505" in by.get("disconnect", {}) or "0505" in by.get("search", {}),
          "0505 present")
    connect_14 = by.get("connect", Counter())
    check(sum(connect_14.values()) == 0, "connect window 0x14")
    p15 = [payload for cmd, payload in frames if cmd == 0x15]
    check(len(p15) == 242 and all(len(p) == 14 and p[0] == 0x0C for p in p15), "0x15")
    lastb = Counter(p[-1] for p in p15)
    check(lastb[0] == 231 and lastb[1] == 11, "0x15 last")
    print("first last", {k: (first[k], last[k]) for k in sorted(first)})
    print("window counts", {k: dict(v) for k, v in by.items()})
    print("AUDIT_0101_BT_TIMELINE_OK")


if __name__ == "__main__":
    factory(verified(Path(sys.argv[1]),
                     "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"))
    replay(Path(sys.argv[2]))
