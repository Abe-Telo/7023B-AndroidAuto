#!/usr/bin/env python3
"""Convert a P6 PPM written by the production UI into a PNG."""
import struct
import sys
import zlib
from pathlib import Path


def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    data = Path(src).read_bytes()
    if not data.startswith(b"P6"):
        raise SystemExit("need P6 PPM")
    parts = data.split(b"\n", 3)
    w, h = map(int, parts[1].split())
    raw = parts[3]
    rows = b"".join(b"\x00" + raw[y * w * 3:(y + 1) * w * 3] for y in range(h))
    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(rows, 9))
    png += chunk(b"IEND", b"")
    Path(dst).write_bytes(png)
    print(dst, w, h)


if __name__ == "__main__":
    main()
