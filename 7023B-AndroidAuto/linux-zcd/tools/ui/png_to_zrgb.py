#!/usr/bin/env python3
"""Convert a local PNG into the production ZRGB raster. Artwork stays out of git."""
import struct
import sys
import zlib
from pathlib import Path


def paeth(a, b, c):
    p = a + b - c
    pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
    if pa <= pb and pa <= pc:
        return a
    return b if pb <= pc else c


def read_png(path):
    data = Path(path).read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit("not a PNG")
    pos = 8
    w = h = None
    raw = b""
    color = None
    while pos < len(data):
        n = struct.unpack(">I", data[pos:pos + 4])[0]
        tag = data[pos + 4:pos + 8]
        chunk = data[pos + 8:pos + 8 + n]
        pos += 12 + n
        if tag == b"IHDR":
            w, h, depth, color, *_ = struct.unpack(">IIBBBBB", chunk)
            if depth != 8 or color not in (2, 6):
                raise SystemExit("need 8-bit RGB or RGBA PNG")
        elif tag == b"IDAT":
            raw += chunk
        elif tag == b"IEND":
            break
    rows = zlib.decompress(raw)
    bpp = 3 if color == 2 else 4
    stride = w * bpp
    out = bytearray()
    prev = bytearray(stride)
    i = 0
    for _ in range(h):
        filt = rows[i]
        i += 1
        row = bytearray(rows[i:i + stride])
        i += stride
        for x in range(stride):
            a = row[x - bpp] if x >= bpp else 0
            b = prev[x]
            c = prev[x - bpp] if x >= bpp else 0
            if filt == 1:
                row[x] = (row[x] + a) & 255
            elif filt == 2:
                row[x] = (row[x] + b) & 255
            elif filt == 3:
                row[x] = (row[x] + (a + b) // 2) & 255
            elif filt == 4:
                row[x] = (row[x] + paeth(a, b, c)) & 255
        prev = row
        for x in range(w):
            out += row[x * bpp:x * bpp + 3]
    return w, h, bytes(out)


def crop_car(w, h, rgb):
    """Keep the left vehicle region when the local PNG still holds preview chrome."""
    if w < 900:
        return w, h, rgb
    x0, x1 = int(w * 0.04), int(w * 0.37)
    y0, y1 = int(h * 0.02), int(h * 0.74)
    cw, ch = x1 - x0, y1 - y0
    out = bytearray()
    for y in range(y0, y1):
        row = (y * w + x0) * 3
        out += rgb[row:row + cw * 3]
    return cw, ch, bytes(out)


def neutralize_arrows(w, h, rgb):
    """Remove decorative turn arrows. Steering is unverified, so the car stays neutral."""
    pix = bytearray(rgb)
    bg = (18, 20, 24)
    for y in range(h):
        for x in range(w):
            i = (y * w + x) * 3
            r, g, b = pix[i], pix[i + 1], pix[i + 2]
            cyan = r < 90 and g > 130 and b > 140
            if cyan:
                pix[i:i + 3] = bytes(bg)
    return w, h, bytes(pix)


def main():
    src, dst = sys.argv[1], sys.argv[2]
    w, h, rgb = read_png(src)
    w, h, rgb = crop_car(w, h, rgb)
    w, h, rgb = neutralize_arrows(w, h, rgb)
    Path(dst).write_bytes(b"ZRGB" + struct.pack("<HH", w, h) + b"\0" * 8 + rgb)
    print(f"ZRGB {w}x{h} {dst}")


if __name__ == "__main__":
    main()
