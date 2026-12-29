"""Extract the factory Toyota startup artwork from this radio's SPI backup.

Reads the backup and writes one compact splash file outside the Git checkout.
The artwork itself is never stored in the repository.
"""
import argparse
import lzma
import zlib
from hashlib import sha256
from pathlib import Path
from struct import pack, unpack_from

from audit_0104_reverse import walk
from audit_mcu_progress import SPI, require, word

BGD = "apps/bg_default6.bgd"
OFFSET = 0x1EF91C
PACKED = 28802
PACKED_SHA = "f10326ad96110d7d325b32b832c9ce7767fbd0938884b703530532fd3955c0d0"
W, H = 800, 480
PLANE = W * H
HEADER = 84
MAGIC = b"ZSP1"
MAX_PAYLOAD = 256 * 1024
# Version, flags, height, width, YUV, pixel format, colour space, swap, planar,
# three plane sizes and three plane offsets.
BGD_HEADER = (0x100, 0, H, W, 1, 2, 0x10, 0xff, 1, PLANE, PLANE, PLANE,
              HEADER, HEADER + PLANE, HEADER + 2 * PLANE) + (0,) * 6


def decode_bgd(raw):
    require(raw[:4] == b"AZ10" and word(raw, 4) == HEADER + 3 * PLANE, "AZ10 header")
    require(raw[8] == 0x5d and word(raw, 9) == 0x10000, "LZMA properties")
    opts = dict(id=lzma.FILTER_LZMA1, dict_size=word(raw, 9), lc=3, lp=0, pb=2)
    data = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[opts]).decompress(
        raw[13:], max_length=word(raw, 4) + 1)
    require(len(data) == word(raw, 4), "decoded length")
    require(unpack_from("<21I", data) == BGD_HEADER, "BGD header")
    return tuple(data[o:o + PLANE] for o in BGD_HEADER[12:15])


def yuv_to_rgb(y, u, v):
    """BT.601 limited range to full-range RGB."""
    c, u, v = (y - 16) * 298, u - 128, v - 128
    return bytes(max(0, min(255, (q + 128) >> 8)) for q in (c + 409 * v, c - 100 * u - 208 * v, c + 516 * u))


def rgb_pixels(planes):
    cache = {}
    out = []
    for k in zip(*planes):
        px = cache.get(k)
        if px is None:
            px = cache[k] = yuv_to_rgb(*k)
        out.append(px)
    return out


def encode(pixels):
    require(len(pixels) == PLANE, "pixel count")
    body = bytearray()
    i = 0
    while i < PLANE:
        j = i + 1
        while j < PLANE and j - i < 129 and pixels[j] == pixels[i]:
            j += 1
        if j - i > 1:
            body.append(0x80 | (j - i - 2))
            body += pixels[i]
            i = j
            continue
        k = i + 1
        while k < PLANE and k - i < 128 and not (k + 1 < PLANE and pixels[k] == pixels[k + 1]):
            k += 1
        body.append(k - i - 1)
        body += b"".join(pixels[i:k])
        i = k
    body = bytes(body)
    require(len(body) <= MAX_PAYLOAD, "splash payload too large")
    return pack("<4sHHII", MAGIC, W, H, len(body), zlib.crc32(body)) + body


def check(blob):
    require(len(blob) > 16, "splash length")
    magic, w, h, n, crc = unpack_from("<4sHHII", blob)
    require((magic, w, h) == (MAGIC, W, H), "splash header")
    body = blob[16:]
    require(n == len(body) and n <= MAX_PAYLOAD and zlib.crc32(body) == crc, "splash checksum")
    at = count = 0
    while at < n:
        c = body[at]
        at += 1
        if c & 0x80:
            count += (c & 0x7f) + 2
            at += 3
        else:
            count += c + 1
            at += 3 * (c + 1)
        require(at <= n and count <= PLANE, "splash run")
    require(count == PLANE, "splash pixel count")
    return blob


def extract(spi):
    require(sha256(spi).hexdigest() == SPI, "wrong backup")
    raw = spi[OFFSET:OFFSET + PACKED]
    require(sha256(raw).hexdigest() == PACKED_SHA, "bg_default6 hash")
    fs = spi[0x24400:]
    found = next((data for path, data in walk(fs, word(fs, 8), word(fs, 12)) if path == BGD), None)
    require(found == raw, "bg_default6 directory entry")
    return decode_bgd(raw)


def outside_checkout(path):
    path = path.resolve()
    tree = Path(__file__).resolve().parents[2]
    checkout = {tree, tree.parent} if tree.name == "linux-zcd" else {tree}
    for parent in path.parents:
        if parent in checkout or (parent / ".git").exists():
            raise SystemExit(f"refusing to write factory artwork inside a Git checkout: {path}")
    return path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path, nargs="?")
    parser.add_argument("--check", action="store_true", help="validate an existing splash file")
    parser.add_argument("--outside", type=Path, help="refuse a destination inside a Git checkout")
    args = parser.parse_args()
    if args.outside is not None:
        outside_checkout(args.outside / "splash.zsp")
    if args.check:
        blob = check(args.source.read_bytes())
    else:
        if args.output is None:
            parser.error("output path required")
        out = outside_checkout(args.output)
        blob = check(encode(rgb_pixels(extract(args.source.read_bytes()))))
        out.write_bytes(blob)
    print(f"SPLASH_OK bytes={len(blob)} sha256={sha256(blob).hexdigest()}")


if __name__ == "__main__":
    main()
