"""Redacted 0100 MCU replay. Does not print 0x15/0x19 payload bodies."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import sys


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


def main():
    path = Path(sys.argv[1])
    data = path.read_bytes()
    digest = sha256(data).hexdigest()
    frames = parse_frames(data)
    cmds = Counter(cmd for cmd, _ in frames)
    print("sha", digest, "frames", len(frames))
    print("cmds", " ".join("0x%02x=%d" % (k, cmds[k]) for k in sorted(cmds)))
    p14 = Counter(payload.hex() for cmd, payload in frames if cmd == 0x14)
    print("0x14", " ".join("%s=%d" % item for item in sorted(p14.items())))
    p15 = [payload for cmd, payload in frames if cmd == 0x15]
    print("0x15 count", len(p15),
          "lens", dict(Counter(len(p) for p in p15)),
          "first", dict(Counter(p[0] for p in p15 if p)),
          "last", dict(Counter(p[-1] for p in p15 if p)))
    print("REPLAY_0100_BT_OK")


if __name__ == "__main__":
    main()
