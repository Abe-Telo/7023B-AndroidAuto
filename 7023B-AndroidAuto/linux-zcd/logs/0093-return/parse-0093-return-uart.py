#!/usr/bin/env python3
from pathlib import Path

root = Path("/src/output/card-read/extract-0093-return/ZCD7106-20261225-0093")
files = sorted(root.glob("bt-*-ttyS2.bin"))
print("file bytes 55AA e324 e366")
for p in files:
    data = p.read_bytes()
    print(f"{p.name} {len(data)} {data.count(bytes([0x55,0xAA]))} {data.count(bytes([0xE3,0x24]))} {data.count(bytes([0xE3,0x66]))}")
    if data:
        print("  head", data[:16].hex())
