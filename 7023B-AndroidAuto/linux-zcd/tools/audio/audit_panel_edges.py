"""Offline only. stdin rows: monotonic_ms RX_command six_payload_bytes (hex bytes).
Supply only checksum-validated RX 10/11 records. No serial or device access.
"""
import sys
from pathlib import Path
from audit_steer_music import section, SPI, KEY, require, sha256, word, target


def profile(spi):
    require(sha256(spi).hexdigest() == SPI, "wrong SPI")
    k, data, base = section(spi[316432:572432], 0x468, b"key_ic.drv", KEY)
    require(word(spi, 0x283d0) == 0 and k[0x1ac0:0x1ac9] == b"panel_key", "profile")
    for offset, value in {
        0x1acc: 0xe0a04868, 0x125c: 0xe59f079c, 0x1a00: 0xe0a04864,
        0x1264: 0xe5903004, 0x1288: 0xe59fe768, 0x1370: 0xe3530000,
        0x1378: 0xe5d20005, 0x137c: 0xe79e0100, 0x1610: 0xe3530000,
        0x1618: 0xe5d20005, 0x161c: 0xe79e0100, 0x11c4: 0xe3a00001,
        0x11f4: 0xe3a00000, 0x1218: 0xe3a00002,
    }.items():
        require(word(k, offset) == value, hex(offset))
    require(target(k, 0x1600) == 0x11b4 and target(k, 0x1840) == 0x11e4, "edges")
    start = word(k, 0x19f8) - base
    table = [word(data, start + 4*i) for i in range(32)]
    require(table[3:5] == table[0x13:0x15] == [0x215, 0x216], "track indices")
    return table


def decode(rows, table):
    held = {}
    last = -1
    for row in rows:
        timestamp, *fields = row.split()
        ms = int(timestamp)
        packet = bytes.fromhex(" ".join(fields))
        if ms < last or len(packet) != 7 or packet[0] not in (16, 17):
            raise ValueError("expected ordered RX 10/11 with six payload bytes")
        last = ms
        cmd, kind, index = packet[0], packet[1], packet[-1]
        if kind > 1 or index >= len(table) or not table[index]:
            yield f"{ms} unclassified kind={kind:02X} index={index:02X}"
            continue
        key = kind, index
        if cmd == 16:
            state = "duplicate-down" if key in held else "down"
            held.setdefault(key, ms)
        elif key in held:
            state = f"up elapsed_ms={ms-held.pop(key)}"
        else:
            state = "unmatched-up"
        yield f"{ms} kind={kind:02X} index={index:02X} host={table[index]:03X} {state}"
    for kind, index in held:
        yield f"missing-up kind={kind:02X} index={index:02X}"


if __name__ == "__main__":
    keys = profile(Path(sys.argv[1]).read_bytes())
    print("profile 0", " ".join(f"{x:03X}" for x in keys))
    for event in decode(sys.stdin, keys):
        print(event)
