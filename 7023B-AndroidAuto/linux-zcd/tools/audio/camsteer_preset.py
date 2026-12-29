"""Validate the 0105R2 CAMERA & STEERING display and diagnostic preset.

usage: camsteer_preset.py PRESET.json
       camsteer_preset.py PRESET.json --kit DIR --spi SPI.bin

The optional kit check compares a local logo PNG with this radio's SPI
artwork. No artwork is read from or written to the repository.
"""
import argparse
import filecmp
import json
import zlib
from pathlib import Path
from struct import unpack_from

import extract_toyota_splash as splash
from audit_mcu_progress import require

EXPECTED = {
    "schema": "highlander-preview-v1",
    "platform": "ZCD7106-6925C-V2.0",
}
DIAGNOSTICS = {
    "menu": "Camera & Steering",
    "manual_preview": True,
    "modes": ["park", "reverse"],
    "prompts": ["center", "left", "center", "right", "center"],
    "repetitions": 2,
    "angle_source": None,
    "overlay": False,
    "save_images": False,
    "mcu_tx": False,
}
FIELDS = "system,mode,automatic_preview,video_visible,lines_visible,lines_changed_left," \
         "lines_changed_right,returned_to_center,notes"


def check(path):
    raw = Path(path).read_bytes()
    require(len(raw) < 2048 and raw.isascii(), "preset size")
    data = json.loads(raw)
    require(set(data) == {"schema", "vehicle", "platform", "splash", "diagnostics"}, "preset keys")
    for k, v in EXPECTED.items():
        require(data[k] == v, k)
    vehicle = data["vehicle"]
    require(isinstance(vehicle, str) and 0 < len(vehicle) <= 32 and
            all(c.isalnum() or c in " -" for c in vehicle), "vehicle")
    s = data["splash"]
    require(set(s) == {"image", "width", "height", "delay_ms"}, "splash keys")
    require(Path(s["image"]).name == s["image"] and s["image"].endswith(".png"), "splash name")
    require((s["width"], s["height"], s["delay_ms"]) == (splash.W, splash.H, 0), "splash geometry")
    d = data["diagnostics"]
    require(d == DIAGNOSTICS and all(type(d[k]) is type(v) for k, v in DIAGNOSTICS.items()),
            "diagnostics must keep the safe repeated-window settings")
    return data


def gray_png(blob):
    require(blob[:8] == b"\x89PNG\r\n\x1a\n", "PNG signature")
    at, body, head = 8, b"", None
    while at < len(blob):
        n = unpack_from(">I", blob, at)[0]
        kind, part = blob[at + 4:at + 8], blob[at + 8:at + 8 + n]
        if kind == b"IHDR":
            head = unpack_from(">IIBBBBB", part)
        elif kind == b"IDAT":
            body += part
        at += 12 + n
    require(head is not None and head == (splash.W, splash.H, 8, 0, 0, 0, 0), "PNG format")
    raw = zlib.decompress(body)
    w, h = splash.W, splash.H
    require(len(raw) == (w + 1) * h, "PNG length")
    out, prev = bytearray(), bytearray(w)
    for y in range(h):
        f, row = raw[y * (w + 1)], bytearray(raw[y * (w + 1) + 1:(y + 1) * (w + 1)])
        require(f <= 4, "PNG filter")
        for x in range(w):
            a = row[x - 1] if x else 0
            b = prev[x]
            c = prev[x - 1] if x else 0
            if f == 1:
                row[x] = (row[x] + a) & 255
            elif f == 2:
                row[x] = (row[x] + b) & 255
            elif f == 3:
                row[x] = (row[x] + (a + b) // 2) & 255
            elif f == 4:
                p = a + b - c
                pa, pb, pc = abs(p - a), abs(p - b), abs(p - c)
                row[x] = (row[x] + (a if pa <= pb and pa <= pc else b if pb <= pc else c)) & 255
        out += row
        prev = row
    return bytes(out)


def check_kit(kit, spi, preset):
    custom, ref = kit / "custom", kit / "factory-reference"
    data = check(custom / "toyota-highlander.json")
    require(data == preset, "packaged preset differs from the kit")
    y = splash.extract(spi.read_bytes())[0]
    spi_bytes = spi.read_bytes()
    bgd = (ref / "bg_default6.bgd").read_bytes()
    require(bgd == spi_bytes[splash.OFFSET:splash.OFFSET + splash.PACKED], "kit bg_default6")
    png = custom / data["splash"]["image"]
    require(png.is_file(), "missing kit image")
    require(gray_png(png.read_bytes()) == y, "kit PNG differs from bg_default6 luma")
    require((kit / "observations.csv").read_text().splitlines()[0] == FIELDS, "observation columns")
    nested = kit / "Toyota-camera-kit"
    if nested.is_dir():
        names = sorted(p.relative_to(nested) for p in nested.rglob("*") if p.is_file())
        outer = sorted(p.relative_to(kit) for p in kit.rglob("*")
                       if p.is_file() and nested not in p.parents)
        require(names == outer and all(filecmp.cmp(kit / n, nested / n, shallow=False) for n in names),
                "nested kit differs")
        print(f"KIT_NESTED_IDENTICAL files={len(names)}")
    print("KIT_OK logo_matches_spi=1 png_matches_luma=1 preset_matches=1")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("preset", type=Path)
    parser.add_argument("--kit", type=Path)
    parser.add_argument("--spi", type=Path)
    args = parser.parse_args()
    preset = check(args.preset)
    print(f"PRESET_OK schema={preset['schema']} repetitions=2 angle_source=none")
    if args.kit:
        require(args.spi is not None, "--spi required with --kit")
        check_kit(args.kit, args.spi, preset)


if __name__ == "__main__":
    main()
