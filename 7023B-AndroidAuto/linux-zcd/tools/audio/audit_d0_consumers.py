"""Bounded ARM audit of factory D0/50, 9B, A4 and FM/PLAY ioctl paths.

Inputs are saved files only. No device I/O, GPIO write or UART transmit.
Offsets are hexadecimal section offsets for the pinned 7023B build.
"""
import argparse
from collections import Counter
from pathlib import Path

from audit_factory_audio import check, verified, word
from audit_factory_startup import module
from audit_standby import sequence
from audit_v733_extended import inspect


def words(data):
    for pc in range(0, len(data) - 3, 4):
        yield pc, word(data, pc)


def checksum(body):
    return (-sum(body)) & 255


def capture_path():
    here = Path(__file__).resolve()
    candidates = [
        here.parents[2] / "logs/0095-return/mcu-ttyS2-460800.bin",
        Path("/work/wt-main-publish/7023B-AndroidAuto/linux-zcd/logs/0095-return/mcu-ttyS2-460800.bin"),
        Path("/src/logs/0095-return/mcu-ttyS2-460800.bin"),
        here.parents[2] / "output/card-read/extract-0095-return/ZCD7106-20261225-0095/mcu-ttyS2-460800.bin",
        Path("/src/output/card-read/extract-0095-return/ZCD7106-20261225-0095/mcu-ttyS2-460800.bin"),
    ]
    for path in candidates:
        if path.is_file():
            return path
    raise FileNotFoundError("0095 MCU capture is missing")


def commands(data, expected):
    # LDR r2,[Rn,#0x620], optional MOV r1,#0, MOV r0,#cmd, BLX r2.
    # Fail on unfamiliar shapes rather than silently discarding call sites.
    sites = {}
    for pc, ins in words(data):
        if (ins & 0xFFF00FFF) != 0xE5900620 or ((ins >> 16) & 15) == 15:
            continue
        check(((ins >> 12) & 15) == 2, f"unresolved slot destination {pc:x}")
        arg = pc + (8 if word(data, pc + 4) == 0xE3A01000 else 4)
        check(word(data, arg) >> 8 == 0xE3A000, f"dynamic command {pc:x}")
        sequence(data, arg + 4, 0xE12FFF32)
        sites[pc] = word(data, arg) & 255
    check(list(sites.values()) == list(bytes.fromhex(expected)), "slot command list")
    print("slot 620", " ".join(f"{pc:x}={cmd:02x}" for pc, cmd in sites.items()))
    return sites


def state_reads(app, desktop, uart):
    sequence(desktop, 0x704, 0xE1F08D24)
    sequence(desktop, 0x8D28, 0xE59F0078)
    sequence(desktop, 0x8DA8, 0xE1F088F8)
    check(desktop[0x88F8:].startswith(b"b:\\USER\\UART_COM\0"), "desktop device")
    sequence(desktop, 0x8D44, 0xE3A0100D, 0xE1A00004, 0xEB001892)
    sequence(uart, 0x88, 0xEA000074)
    sequence(uart, 0x260, 0xE59F4074, 0xEA00000E)
    sequence(uart, 0x2A4, 0xE1A00004)
    sequence(uart, 0x2DC, 0xE2805F18)
    sequence(app, 0xB9F0, 0xE51F12F0, 0xE5910704, 0xE12FFF30, 0xE1A04000)
    sequence(app, 0xB708, 0xE1F00000)
    sequence(app, 0xBA3C, 0xE59F028C, 0xE5804000)
    slot = word(app, 0xBCD0)
    check(slot == 0xC9E64, "shared pointer")
    literals = {pc for pc, value in words(app) if value == slot}
    uses = Counter()
    for pc, ins in words(app):
        if ins & 0xFF7F0000 != 0xE51F0000:
            continue
        delta = ins & 4095
        if pc + 8 + (delta if ins & (1 << 23) else -delta) not in literals:
            continue
        if pc == 0xBA3C:
            uses["store"] += 1
            continue
        r = (ins >> 12) & 15
        sequence(app, pc + 4, 0xE5900000 | r << 16 | r << 12)
        use = word(app, pc + 8) & 0xFFF00FFF
        check((word(app, pc + 8) >> 16) & 15 == r, "unexpected base")
        kind = {0xE2800008: "address +8", 0xE1D002BE: "halfword +46",
                0xE3500000: "null check"}.get(use)
        check(kind is not None, f"inspect state use at {pc:x}")
        uses[kind] += 1
    check(len(literals) == 4 and uses == {"store": 1, "address +8": 11,
          "halfword +46": 3, "null check": 2}, "direct state references")
    print("app_root direct state references", dict(uses))


def uart_d0(u):
    sequence(u, 0x40, 0xE1A06002, 0xE1A05003)
    sequence(u, 0xFC, 0xE350009B, 0x1A000023, 0xE1A00005, 0xEB00094C, 0xEA000012)
    sequence(u, 0x120, 0xE35000D0, 0x0A000014)
    sequence(u, 0x17C, 0xE1A00005, 0xEB0008DE, 0xEAFFFFF4)
    sequence(u, 0x15C, 0xE3A04000, 0xEA00004F)
    sequence(u, 0x194, 0xEB000994, 0xEAFFFFEF)
    sequence(u, 0x2B88, 0xE2806118)
    sequence(u, 0x2500, 0xE92D4070, 0xE1A06000, 0xE3A04000, 0xEBFFF797)
    sequence(u, 0x2510, 0xE59F0670, 0xE3A01000, 0xE1C01BBC)
    sequence(u, 0x251C, 0xE5D51001, 0xE5D52000, 0xE1A05006, 0xE0811402, 0xE1C01BBA)
    sequence(u, 0x2530, 0xE2400C02, 0xE5D012BE, 0xE59F263C, 0xE3C11001, 0xE5C012BE)
    sequence(u, 0x2564, 0xE3A01002, 0xE5C01002, 0xE3A010D0)
    sequence(u, 0x25AC, 0xEBFFFEE6, 0xE8BD4070, 0xEAFFF77B)
    sequence(u, 0x214C, 0xE59F1A20, 0xE3E00000, 0xE5913010, 0xE3530000)
    sequence(u, 0x13A0, 0xE5DA0003, 0xE5DA1002, 0xE0800401, 0xE1C40BBC)
    sequence(u, 0x13B0, 0xE5D502BE, 0xE5DA1004, 0xE3C00001, 0xE2011001,
             0xE1800001, 0xE5C502BE, 0xEA000252)
    sequence(u, 0x156C, 0xE5D522BE, 0xE2000080, 0xE3C22002, 0xE1820320, 0xE5C502BE)
    sequence(u, 0x1D18, 0xEBFFF9BC, 0xE3500001, 0x0AFFFD47, 0xEAFFFCBF)
    stores = []
    loads = []
    for pc, ins in words(u):
        if (ins & 0x0E000090) == 0x00000090 and (ins & 0x60) == 0x20:
            imm = ((ins >> 4) & 0xF0) | (ins & 0xF)
            if imm in (0xBA, 0xBC):
                (loads if ins & (1 << 20) else stores).append((pc, imm))
    check(stores == [(0x13AC, 0xBC), (0x2518, 0xBC), (0x252C, 0xBA)], "D0/50 halfword stores")
    check(loads == [], "UART halfword load of D0/50 fields")
    print("UART D0/50 stores only; no UART halfword load of +0x2BA or +0x2BC")


def startup_9b_a4(app, init, desktop, u):
    sequence(app, 0xC080, 0xE3500000, 0x0A000068)
    sequence(app, 0xC254, 0x1A000002)
    sequence(app, 0xC264, 0xE3A00001, 0xEBFFFF3B)
    sequence(app, 0xC274, 0xE5902620, 0xE3A00099, 0xE12FFF32)
    sequence(app, 0xC288, 0xE5902620, 0xE3A00082, 0xE12FFF32)
    sequence(app, 0xC294, 0xEBFFFDD4, 0xE28F0FC5, 0xE5900000, 0xE58D0018)
    sequence(app, 0xC2AC, 0xE5902620, 0xE3A0009B, 0xE12FFF32)
    sequence(app, 0xC5B4, 0x10B)
    payload = app[0xC5B4:0xC5B6]
    check(payload == b"\x0b\x01", "9B little-endian payload")
    sequence(u, 0x2640, 0xE92D4070, 0xE1A05000)
    sequence(u, 0x2674, 0xE3A01002, 0xE5C01002, 0xE3A0109B)
    sequence(u, 0x2684, 0xE5D51000, 0xE5C01004, 0xE5D51001, 0xE5C01005)
    sequence(u, 0x26BC, 0xEBFFFEA2)
    frame = bytes([0x02, 0x9B, 0x0B, 0x01])
    check(checksum(frame) == 0x57, "9B checksum")
    print("computed unsent 9B frame 55 AA 02 9B 0B 01 57")

    sequence(app, 0xC0AC, 0xE3500013, 0x0A00019A)
    sequence(app, 0xC760, 0xE3550000, 0x1A000001)
    sequence(app, 0xC770, 0xE594000C, 0xE1A00800, 0xE1A00820, 0xE3500037, 0x1A000126)
    sequence(app, 0xC784, 0xEBFFFCB0, 0xE3500000, 0x1A00000E)
    sequence(app, 0xC794, 0xE5910708, 0xE12FFF30)
    sequence(app, 0xC7A4, 0xE5902620, 0xE3A00082, 0xE12FFF32)
    sequence(app, 0xC7B0, 0xE3A00005, 0xEF00010E)
    sequence(app, 0xC7C0, 0xE5902620, 0xE3A000A4, 0xE12FFF32)
    sequence(app, 0xBA4C, 0xE92D4010, 0xE59F027C, 0xE1D000B0, 0xE3500000, 0x1A000012)
    sequence(app, 0xBA80, 0xE3A01013, 0xE1A00004, 0xEB0232CF)
    sequence(app, 0xBCD4, 0x000C9E50)
    check(b"app root mcu_ver=0x%x\n" in app, "mcu_ver string")
    check(b"b:\\INPUT\\KEY_IC\0" in app, "KEY_IC path")
    sequence(desktop, 0x708, 0xE1F08D64)
    sequence(desktop, 0x8D84, 0xE3A0100F, 0xE1A00004, 0xEB001882)
    sequence(u, 0x90, 0xEA00007C)
    sequence(u, 0x288, 0xEB0006C8, 0xEAFFFFB2)
    sequence(u, 0x1DB0, 0xE92D4010, 0xE59F4074, 0xE5940010, 0xE3500000, 0x08BD8010)
    sequence(u, 0x1DE0, 0xE3A01003, 0xEA0004CE)
    sequence(u, 0x27EC, 0xE92D4070, 0xE1A06001, 0xE1A05000)
    sequence(u, 0x2824, 0xE3A01001, 0xE5C01002, 0xE5C05003, 0xE3A01002, 0xE5C06004)
    frame = bytes([0x01, 0xA4, 0x00])
    check(checksum(frame) == 0x5B, "A4 checksum")
    print("computed unsent A4 frame 55 AA 01 A4 00 5B")

    check(word(init, 0x1888) == 0x10B, "init 10B is a line number")
    sequence(init, 0x1720, 0xE59F1160)
    sequence(init, 0x8C8C, 0xE5900704, 0xE12FFF30)
    sequence(init, 0x8C9C, 0x151F1550, 0x15810070)
    sequence(init, 0x8754, 0xE1712500)
    print("init stores ioctl 13 pointer at object +0x70; 0x10B there is a display line number")


def other_callers(app, init, desktop):
    found = []
    for name, data in (("app", app), ("init", init), ("desktop", desktop)):
        for pc, ins in words(data):
            if (ins & 0x0FFFF000) == 0x03A00000 and (ins & 0xFF) in (0x9B, 0xA4) and ((ins >> 12) & 15) == 0:
                found.append((name, pc, ins & 0xFF))
    check(found == [("app", 0xC2B0, 0x9B), ("app", 0xC7C4, 0xA4)], "9B/A4 command sites")
    sequence(app, 0xA161C, 0xE3A010D3, 0xE28F0F66, 0xEBFFDEAA)
    print("only app_root slot-620 sites request 0x9B and 0xA4; second app D3 immediate is a printf line")


def fm_play(app, audio):
    sequence(app, 0xBF6C, 0xE28F0098, 0xEB023170)
    check(app[0xC00C:].startswith(b"b:\\AUDIO\\FM\0"), "FM path")
    sequence(app, 0xBFAC, 0xE3A010D3, 0xE1A00004, 0xEB023184)
    sequence(app, 0xC26C, 0xE51F0B6C)
    sequence(app, 0x985CC, 0xE92D4010, 0xEF000310, 0xE8BD8010)
    sequence(audio, 0x2D0, 0xE2802088)
    sequence(audio, 0x2E0, 0xEF000E02)
    sequence(audio, 0x318, 0xE2802074)
    sequence(audio, 0x324, 0xEF000E02)
    sequence(audio, 0x35C, 0xE2802088)
    sequence(audio, 0x3C0, 0xE28120B0, 0xE28F1F4A, 0xE28F0074, 0xEF000E02)
    check(audio[0x444:].startswith(b"AUDIO\0"), "AUDIO class")
    check(audio[0x43C:].startswith(b"PLAY\0") and audio[0x490:].startswith(b"CTRL\0"), "PLAY/CTRL names")
    check(audio[0x4C0:].startswith(b"PLAY0\0") and audio[0x4F4:].startswith(b"FM\0"), "PLAY0/FM names")
    sequence(audio, 0x1A4, 0xE59F0264, 0xE5810098)
    sequence(audio, 0x410, 0xE060345C)
    sequence(audio, 0x224, 0xE59F220C, 0xE58020C0)
    sequence(audio, 0x438, 0xE0602480)
    sequence(audio, 0x2480, 0xE3510001, 0xE92D4010, 0x0A000006, 0xE3510002,
             0x13E00000, 0x18BD8010)
    sequence(audio, 0x345C, 0xE92D4FF0)
    sequence(audio, 0x3464, 0xE1A06001)
    sequence(audio, 0x34AC, 0xE1A02006)
    sequence(audio, 0x3570, 0xE35200D3, 0x0A000144)
    sequence(audio, 0x3A8C, 0xE3500000, 0x158050D8, 0xEAFFFF41)
    sequence(audio, 0x3EB4, 0xE59CC0D8)
    sequence(audio, 0x3EE8, 0xE59CC0D8)
    sequence(audio, 0x3F2C, 0xE59CC0D8)
    sequence(audio, 0x2020, 0xE1B0C000)
    sequence(app, 0xE7C0, 0xE3A01001, 0xE1A00004, 0xEB02277F)
    sequence(app, 0xE838, 0xE3A01002, 0xE1A00004, 0xEB022761)
    sequence(app, 0xF3E8, 0xE3A01001, 0xE1A00004, 0xEB022475)
    sequence(app, 0xF4D4, 0xE3A01002, 0xE1A00004, 0xEB02243A)
    print("FM ioctl accepts 1/2 only. PLAY/PLAY0 ioctl 0x345C stores D3 at +0xD8.")


def capture():
    path = capture_path()
    data = verified(path, "8e022b16b09794fc838eba990badd4d38eb47140ad69eaa505701904ae950d60")
    counts = Counter()
    pos = 0
    while pos < len(data):
        check(data[pos:pos + 2] == b"\x55\xaa" and pos + 5 <= len(data), "capture header")
        end = pos + 5 + data[pos + 2]
        check(end <= len(data) and sum(data[pos + 2:end]) % 256 == 0, "capture checksum")
        counts[data[pos + 3]] += 1
        pos = end
    check(len(data) == 429 and counts == {0x12: 33}, "0095 capture")
    print("0095 RX only, 33 clock reports, no RX 50. Cannot establish host traffic.")


def negative(app):
    expected = "99 82 9b 82 a4 96 97 92 92 9e 9e 9c 9c 9e 9c 9c 9c 9a 99"
    cases = (
        (0xC278, 0xE3A00098, "altered command"),
        (0xC278, 0xE1A00001, "dynamic argument"),
        (0xC27C, 0xE12FFF31, "broken call"),
    )
    for offset, value, name in cases:
        mutated = bytearray(app)
        mutated[offset:offset + 4] = value.to_bytes(4, "little")
        try:
            commands(bytes(mutated), expected)
        except ValueError:
            print("negative check rejected", name)
            continue
        raise ValueError(f"negative check failed to reject {name}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("spi", type=Path)
    parser.add_argument("extracted", type=Path)
    args = parser.parse_args()
    root = args.extracted
    spi = verified(args.spi, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    inspect(spi)
    uart, _ = module(spi[316432:316432 + 256000], 0xa14, b"uart_com.drv",
                     "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e")
    app = verified(root / "apps/app_root.axf.sec0.dec",
                   "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    init = verified(root / "apps/init.axf.sec0.dec",
                    "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536")
    desktop = verified(root / "mod/desktop.mod.sec0.dec",
                       "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    audio = verified(root / "drv/audio.drv.sec0.dec",
                     "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550")
    state_reads(app, desktop, uart)
    commands(app, "99 82 9b 82 a4 96 97 92 92 9e 9e 9c 9c 9e 9c 9c 9c 9a 99")
    commands(init, "82 9a 98 9f 98")
    sequence(app, 0xA04, 0xE28F0FCB, 0xEB025ECA)
    check(app[0xD38:].startswith(b"b:\\USER\\UART_COM\0"), "app device")
    sequence(app, 0xA44, 0xE3A01010, 0xE1A00004, 0xEB025EDE)
    sequence(uart, 0x94, 0xEA00007D)
    sequence(uart, 0x2B4, 0xEB00096B)
    sequence(uart, 0x28A8, 0xE3A010A8)
    uart_d0(uart)
    startup_9b_a4(app, init, desktop, uart)
    other_callers(app, init, desktop)
    fm_play(app, audio)
    capture()
    negative(app)
    print("AUDIT_D0_CONSUMERS_OK")
    print("AUDIT_9B_A4_OK")
