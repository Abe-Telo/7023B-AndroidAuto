"""Scale the packaged ZRGB with the same sampling as zcd_load_rgb."""
from pathlib import Path
import struct
import sys

raw = Path(sys.argv[1]).read_bytes()
magic, w, h = struct.unpack_from("<4sHH", raw)
if magic != b"ZRGB" or not (0 < w <= 2048 and 0 < h <= 2048) or len(raw) != 16 + w * h * 3:
    raise ValueError("Invalid Highlander artwork")
print("static const unsigned char home_art[] = {")
for y in range(360):
    for x in range(296):
        offset = 16 + 3 * ((y * h // 360) * w + x * w // 296)
        print(*raw[offset:offset + 3], sep=",", end=",")
    print()
print("};")
