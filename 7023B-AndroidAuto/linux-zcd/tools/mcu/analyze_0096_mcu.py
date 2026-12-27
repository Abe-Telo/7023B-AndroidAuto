"""Sanitize and summarize the saved 0096 MCU capture. No transmit."""
from collections import Counter, defaultdict
from hashlib import sha256
from pathlib import Path
import sys

EXPECT = "98f5e398f4986385a6753b210e113c641b8e777f395cff98833f99729cf4ed94"


def checksum_ok(frame):
    length = frame[2]
    total = sum(frame[2:length + 4]) & 0xFF
    return ((~total + 1) & 0xFF) == frame[length + 4]


def frames(blob):
    i = 0
    out = []
    bad = 0
    while i + 5 <= len(blob):
        if blob[i] != 0x55 or blob[i + 1] != 0xAA:
            i += 1
            continue
        length = blob[i + 2]
        end = i + length + 5
        if end > len(blob):
            break
        if checksum_ok(blob[i:end]):
            out.append((blob[i + 3], blob[i + 4:i + 4 + length]))
        else:
            bad += 1
        i = end
    return out, bad, len(blob) - i


def main():
    path = Path(sys.argv[1])
    blob = path.read_bytes()
    digest = sha256(blob).hexdigest()
    if digest != EXPECT:
        raise SystemExit(f"hash mismatch {digest}")
    parsed, bad, tail = frames(blob)
    print("bytes", len(blob), "frames", len(parsed), "bad", bad, "tail", tail)
    print("counts", {hex(k): v for k, v in sorted(Counter(cmd for cmd, _ in parsed).items())})

    keys = Counter()
    flags = Counter()
    third = Counter()
    for cmd, payload in parsed:
        if cmd == 0x13 and len(payload) >= 5:
            keys[payload[0]] += 1
            flags[payload[1]] += 1
            third[payload[2]] += 1
    print("0x13 key", {hex(k): v for k, v in keys.most_common(8)})
    print("0x13 flags", {hex(k): v for k, v in flags.most_common(8)})
    print("0x13 byte2 unique", len(third), "top", {hex(k): v for k, v in third.most_common(8)})
    print("0x13 len", Counter(len(p) for c, p in parsed if c == 0x13))

    bt = Counter()
    for cmd, payload in parsed:
        if cmd == 0x14 and len(payload) >= 2:
            bt[(payload[0], payload[1])] += 1
    print("0x14 pairs", {f"{a}/{b}": n for (a, b), n in bt.most_common()})

    for cmd, payload in parsed:
        if cmd == 0x19:
            print("0x19 len", len(payload), "nonzero", sum(1 for b in payload if b),
                  "prefix", payload[:4].hex())

    w33 = Counter()
    w34 = Counter()
    seq34 = []
    for cmd, payload in parsed:
        if cmd == 0x33 and len(payload) >= 2:
            w33[(payload[0] << 8) | payload[1]] += 1
        if cmd == 0x34 and len(payload) >= 2:
            word = (payload[0] << 8) | payload[1]
            w34[word] += 1
            seq34.append(word)
    print("0x33", {hex(k): v for k, v in w33.most_common()})
    print("0x34 unique", len(w34), "min", hex(min(w34)), "max", hex(max(w34)))
    deltas = Counter((b - a) & 0xFFFF for a, b in zip(seq34, seq34[1:]))
    print("0x34 delta top", {hex(k): v for k, v in deltas.most_common(8)})

    clocks = []
    for cmd, payload in parsed:
        if cmd == 0x12 and len(payload) >= 7:
            clocks.append(tuple(payload[:7]))
    print("0x12 unique", len(set(clocks)), "first", clocks[0], "last", clocks[-1])
    repeats = sum(1 for a, b in zip(clocks, clocks[1:]) if a == b)
    print("0x12 adjacent repeats", repeats)
    print("MCU_OK")


if __name__ == "__main__":
    main()
