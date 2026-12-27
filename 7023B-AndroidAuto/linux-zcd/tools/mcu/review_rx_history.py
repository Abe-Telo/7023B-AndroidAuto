"""Offline adjacent-frame and candidate timer checks on a copied mcu-svc-rx.bin."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import argparse
import json

from analyze_0096_mcu import checksum_ok


def review(blob):
    # Never infer a predecessor across corruption, truncation or skipped bytes.
    i = count = missing = invalid_time = 0
    prev = None
    matches, misses, steps, totals, commands = (Counter() for _ in range(5))
    last = None
    while i < len(blob):
        if blob[i:i+2] != b"\x55\xaa" or i + 5 > len(blob):
            raise ValueError(f"bad header or short capture at {i}")
        n = blob[i+2] + 5
        raw = blob[i:i+n]
        if len(raw) != n or not checksum_ok(raw):
            raise ValueError(f"truncated or invalid frame at {i}")
        cmd, data = raw[3], raw[4:-1]
        commands[hex(cmd)] += 1
        if cmd == 0x13:
            if len(data) < 3 or prev is None or len(prev) < 7:
                missing += 1
            else:
                # Index 6 is checksum for two-byte payloads, payload[2] for longer ones.
                key = f"{prev[3]:02X}/len{prev[2]}"
                bucket = matches if data[2] == prev[6] else misses
                bucket[key] += 1
        if cmd in (0x33, 0x34):
            if len(data) != 2 or data[1] >= 60:
                invalid_time += 1
                last = None
            elif cmd == 0x33:
                totals[f"{data[0]}:{data[1]:02}"] += 1
            else:
                current = data[0]*60 + data[1]
                if last is not None:
                    steps[current-last] += 1
                last = current
        prev = raw
        i += n
        count += 1
    if not count:
        raise ValueError("empty capture")
    return dict(sha256=sha256(blob).hexdigest(), frames=count, commands=commands,
                matching_predecessors=matches, mismatching_predecessors=misses,
                untestable_13=missing, candidate_33_mm_ss=totals,
                candidate_34_step_seconds=steps, invalid_time_fields=invalid_time)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("copy", type=Path)
    path = parser.parse_args().copy
    if not path.is_file():
        parser.error("expected a copied regular file")
    try:
        print(json.dumps(review(path.read_bytes()), indent=2))
    except ValueError as exc:
        parser.error(str(exc))
