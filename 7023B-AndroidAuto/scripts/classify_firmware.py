#!/usr/bin/env python3
"""Classify a firmware file without modifying it.

The report separates file type from feature claims. A string hit is not
evidence that Android Auto, CarPlay, or a hidden menu actually runs.
"""

from __future__ import annotations

import argparse
import hashlib
import math
import sys
import tempfile
from collections import Counter
from pathlib import Path

KEYWORDS = (
    "Android Auto",
    "AndroidAuto",
    "CarPlay",
    "Auto Play",
    "D-Play",
    "P-Link",
    "A-Link",
    "MirrorLink",
    "Mirror Link",
    "USB",
    "OTG",
    "FEL",
    "Debug",
    "UART",
    "Factory",
    "Engineer",
    "Password",
    "License",
    "1234",
    "8800",
    "1617",
    "3368",
    "ZCD7106",
    "F1C200",
    "eGON",
    "Melis",
    "minicap",
)

SPI_SIZES = {
    1 * 1024 * 1024: "8 Mbit SPI NOR",
    2 * 1024 * 1024: "16 Mbit SPI NOR",
    4 * 1024 * 1024: "32 Mbit SPI NOR",
    8 * 1024 * 1024: "64 Mbit SPI NOR (the size commonly marked 25Q64 / QH64)",
    16 * 1024 * 1024: "128 Mbit SPI NOR",
}


def shannon_entropy(data: bytes) -> float:
    if not data:
        return 0.0
    counts = Counter(data)
    length = len(data)
    entropy = 0.0
    for count in counts.values():
        probability = count / length
        entropy -= probability * math.log2(probability)
    return entropy


def block_entropies(data: bytes, size: int = 4096) -> list[float]:
    values = []
    for offset in range(0, len(data), size):
        block = data[offset : offset + size]
        if block:
            values.append(shannon_entropy(block))
    return values


def ascii_strings(data: bytes, minimum: int = 5) -> list[tuple[int, str]]:
    found: list[tuple[int, str]] = []
    start = None
    for index, byte in enumerate(data):
        if 32 <= byte < 127:
            if start is None:
                start = index
        elif start is not None:
            if index - start >= minimum:
                found.append((start, data[start:index].decode("ascii")))
            start = None
    if start is not None and len(data) - start >= minimum:
        found.append((start, data[start:].decode("ascii")))
    return found


def utf16_strings(data: bytes, byteorder: str, minimum: int = 5) -> list[tuple[int, str]]:
    found: list[tuple[int, str]] = []
    start = None
    chars: list[str] = []
    step = 2
    for index in range(0, len(data) - 1, step):
        code = int.from_bytes(data[index : index + 2], byteorder)
        if 32 <= code < 127:
            if start is None:
                start = index
                chars = []
            chars.append(chr(code))
        elif start is not None:
            if len(chars) >= minimum:
                found.append((start, "".join(chars)))
            start = None
            chars = []
    if start is not None and len(chars) >= minimum:
        found.append((start, "".join(chars)))
    return found


def keyword_hits(strings: list[tuple[int, str]]) -> dict[str, list[int]]:
    hits: dict[str, list[int]] = {}
    for keyword in KEYWORDS:
        offsets = [offset for offset, text in strings if keyword.lower() in text.lower()]
        if offsets:
            hits[keyword] = offsets[:20]
    return hits


def classify(data: bytes) -> tuple[str, str]:
    """Return a type label and the reason. The reason is evidence, not a guess about menus."""
    head = data[:16]
    egon = data.find(b"eGON.BT0", 0, 64)
    if egon >= 0 and len(data) <= 64 * 1024:
        return (
            "Allwinner BROM boot stub",
            f"eGON.BT0 at offset {egon}, file is {len(data)} bytes. "
            "This is a BootROM payload, not an 8 MB SPI dump and not an MP5 update package.",
        )
    if head.startswith(b"PK\x03\x04"):
        return ("ZIP archive", "Local file header PK\\x03\\x04. Open it before treating the contents as a flash image.")
    if head.startswith(b"Rar!"):
        return ("RAR archive", "RAR signature. The payload is still unidentified.")
    if head.startswith(b"\x1f\x8b"):
        return ("gzip data", "gzip magic. Decompress before classifying the payload.")
    if head.startswith(b"\x7fELF"):
        return ("ELF executable", "ELF magic. This is a program, not a raw SPI image by itself.")
    exact = SPI_SIZES.get(len(data))
    if exact:
        return (
            "Size matches a complete SPI image",
            f"{len(data)} bytes matches {exact}. Confirm the chip ID before calling it this radio's flash.",
        )
    for size, label in SPI_SIZES.items():
        extra = len(data) - size
        if 0 < extra <= 4096:
            return (
                "SPI-sized image plus a short tail",
                f"Body matches {label}; extra {extra} bytes may be a programmer OTP or checksum trailer.",
            )
    entropy = shannon_entropy(data)
    if len(data) > 4096 and entropy > 7.5 and egon < 0:
        return (
            "High-entropy container",
            f"Shannon entropy {entropy:.2f} bits/byte and no eGON header in the first 64 bytes. "
            "Could be compressed or encrypted. Do not flash it on size alone.",
        )
    return (
        "Unclassified binary",
        f"{len(data)} bytes, entropy {entropy:.2f} bits/byte. Not an eGON stub and not a standard SPI size.",
    )


def build_report(path: Path, data: bytes) -> str:
    digest = hashlib.sha256(data).hexdigest()
    label, reason = classify(data)
    ascii_found = ascii_strings(data)
    utf16le = utf16_strings(data, "little")
    utf16be = utf16_strings(data, "big")
    blocks = block_entropies(data)
    lines = [
        f"file: {path}",
        f"size: {len(data)}",
        f"sha256: {digest}",
        f"classification: {label}",
        f"reason: {reason}",
        f"entropy_bits_per_byte: {shannon_entropy(data):.3f}",
        f"max_4k_entropy: {max(blocks):.3f}" if blocks else "max_4k_entropy: n/a",
        f"ascii_strings: {len(ascii_found)}",
        f"utf16le_strings: {len(utf16le)}",
        f"utf16be_strings: {len(utf16be)}",
        "",
        "keyword_hits treat a match as a string occurrence, not as a working feature.",
    ]
    for encoding, strings in (
        ("ascii", ascii_found),
        ("utf-16le", utf16le),
        ("utf-16be", utf16be),
    ):
        hits = keyword_hits(strings)
        if not hits:
            lines.append(f"{encoding}: no keyword hits")
            continue
        lines.append(f"{encoding}:")
        for keyword, offsets in hits.items():
            rendered = ", ".join(hex(offset) for offset in offsets)
            lines.append(f"  {keyword}: {rendered}")
    return "\n".join(lines) + "\n"


def self_test() -> None:
    with tempfile.TemporaryDirectory() as tmp:
        root = Path(tmp)
        stub = b"\x06\x00\x00\xea" + b"eGON.BT0" + b"\x00" * 32
        stub_path = root / "stub.sunxi"
        stub_path.write_bytes(stub)
        stub_report = build_report(stub_path, stub)
        if "Allwinner BROM boot stub" not in stub_report:
            raise SystemExit("stub was not classified as a BROM image")

        text = b"\x00" * 64 + "P-Link password 1234".encode("ascii") + "Android Auto".encode("utf-16le")
        text_path = root / "strings.bin"
        text_path.write_bytes(text)
        text_report = build_report(text_path, text)
        if "P-Link" not in text_report or "Android Auto" not in text_report:
            raise SystemExit("keyword search missed ASCII or UTF-16LE")
        if "working feature" not in text_report:
            raise SystemExit("report lost the string-hit warning")

        gzip_path = root / "wrap.gz"
        gzip_path.write_bytes(b"\x1f\x8b" + b"\x00" * 16)
        if "gzip data" not in build_report(gzip_path, gzip_path.read_bytes()):
            raise SystemExit("gzip magic was missed")

        spi = b"\xff" * (8 * 1024 * 1024)
        spi_path = root / "flash.bin"
        spi_path.write_bytes(spi)
        if "64 Mbit" not in build_report(spi_path, spi):
            raise SystemExit("8 MiB image was not classified as 64 Mbit SPI")
    print("classify_firmware.py self-test passed")


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description="Classify a firmware file in place. Read-only.")
    parser.add_argument("path", nargs="?", type=Path)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--output", type=Path, help="Write the report to this path as well as stdout.")
    args = parser.parse_args(argv)
    if args.self_test:
        self_test()
        return 0
    if args.path is None:
        parser.error("a firmware path is required unless --self-test is set")
    data = args.path.read_bytes()
    report = build_report(args.path, data)
    sys.stdout.write(report)
    if args.output:
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(report, encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))
