"""Offline UART inventory audit. Reads saved files only. No device I/O or TX."""
import argparse
from collections import Counter
from hashlib import sha256
from pathlib import Path

from audit_factory_startup import module

SPI = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
UART = "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e"
EXPECTED = {
    "0096": 4955,
    "0097": 2339,
    "0098": 2446,
    "0099": 972,
    "0100": 2798,
    "0102": 9755,
}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def word(buf, pc):
    return int.from_bytes(buf[pc:pc + 4], "little")


def audit(path):
    require(path.is_file(), "expected SPI file")
    data = path.read_bytes()
    require(sha256(data).hexdigest() == SPI, "wrong SPI")
    uart, _ = module(data[316432:572432], 0xa14, b"uart_com.drv", UART)
    for pc, expected in {
        0x3c: 0xe3510011, 0x4c: 0x908ff101, 0x98: 0xea000087,
        0x2bc: 0xe1a00005, 0x2c0: 0xeb000990, 0x293c: 0xe3a0000e,
        0x2944: 0xe3a000b9, 0x294c: 0xe5c30003, 0x2954: 0xe3500014,
        0x2958: 0x8a000007, 0x296c: 0xe351000e, 0x2970: 0x3afffff6,
        0x29ac: 0xe2640000, 0x29b0: 0xe5c30012, 0x29b4: 0xebfffde4,
        0x1244: 0xe51fab7c, 0x124c: 0xe350001c, 0x1250: 0x0a0001ec,
        0x1c84: 0xe28f0e19, 0x1d00: 0xe5da1007,
    }.items():
        actual = word(uart, pc)
        require(actual == expected, f"{pc:x} got {actual:08x}")
    require(uart[0x2b8c:].startswith(b"eq gain err@%d"), "EQ label")
    require(uart.count(b"\xb9") >= 1, "B9 missing")
    print("V7.33 ioctl 17 -> B9 builder OK")
    print("V7.33 RX 0F keyed check OK")


def counts(data):
    i = skipped = 0
    seen = Counter()
    while i < len(data):
        if data[i:i + 2] == b"\x55\xaa" and i + 5 <= len(data):
            end = i + 5 + data[i + 2]
            if end <= len(data) and sum(data[i + 2:end]) % 256 == 0:
                seen[data[i + 3]] += 1
                i = end
                continue
        skipped += 1
        i += 1
    return seen, skipped


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("spi", type=Path)
    parser.add_argument("saved", type=Path)
    args = parser.parse_args()
    audit(args.spi)
    total = skipped_total = 0
    for rev, expected in EXPECTED.items():
        found, = args.saved.glob(f"ZCD7106-*-{rev}/mcu-svc-rx.bin")
        require(found.is_file(), rev)
        data = found.read_bytes()
        seen, skipped = counts(data)
        frames = sum(seen.values())
        require(frames == expected, f"{rev} frames {frames}")
        require(skipped == 0, f"{rev} skipped {skipped}")
        total += frames
        skipped_total += skipped
        print(rev, frames, "skipped", skipped,
              " ".join(f"{k:02X}={v}" for k, v in sorted(seen.items())))
        if rev == "0102":
            print(sha256(data).hexdigest())
            tx = Counter()
            history = found.with_name("mcu-tx-history.txt").read_text().splitlines()
            for line in history:
                label, raw = line.split(maxsplit=1)
                frame = bytes.fromhex(raw)
                require(len(frame) == 6 and frame[2] == 1 and
                        counts(frame) == (Counter({int(label, 16): 1}), 0),
                        "TX history")
                tx[label] += 1
            require(tx["0x83"] == 11 and tx["0x84"] == 3, "TX counts")
            print("TX history", dict(tx))
    require(total == 23265 and skipped_total == 0, "capture totals")
    print("UART_INVENTORY_OK", total)
