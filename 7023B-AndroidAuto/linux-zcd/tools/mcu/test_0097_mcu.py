"""Replay the saved 0096 MCU capture without publishing personal payloads."""
from collections import Counter
from hashlib import sha256
from pathlib import Path
import unittest

EXPECT = "98f5e398f4986385a6753b210e113c641b8e777f395cff98833f99729cf4ed94"


def capture_path():
    here = Path(__file__).resolve()
    candidates = [
        here.parents[2] / "output/card-read/extract-0096-return/ZCD7106-20261225-0096/mcu-svc-rx.bin",
        Path("/src/output/card-read/extract-0096-return/ZCD7106-20261225-0096/mcu-svc-rx.bin"),
    ]
    for path in candidates:
        if path.is_file():
            return path
    return None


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
        total = sum(blob[i + 2:i + length + 4]) & 0xFF
        if ((~total + 1) & 0xFF) == blob[i + length + 4]:
            out.append((blob[i + 3], blob[i + 4:i + 4 + length]))
        else:
            bad += 1
        i = end
    return out, bad, len(blob) - i


class Mcu0096Replay(unittest.TestCase):
    def test_saved_capture(self):
        path = capture_path()
        if path is None:
            self.skipTest("0096 MCU capture is not present")
        blob = path.read_bytes()
        self.assertEqual(sha256(blob).hexdigest(), EXPECT)
        self.assertEqual(len(blob), 48604)
        parsed, bad, tail = frames(blob)
        self.assertEqual(bad, 0)
        self.assertEqual(tail, 0)
        self.assertEqual(len(parsed), 4955)
        counts = Counter(cmd for cmd, _ in parsed)
        self.assertEqual(counts[0x12], 1548)
        self.assertEqual(counts[0x13], 1541)
        self.assertEqual(counts[0x14], 75)
        self.assertEqual(counts[0x19], 2)
        self.assertEqual(counts[0x33], 894)
        self.assertEqual(counts[0x34], 895)
        self.assertTrue(all(len(p) == 5 for c, p in parsed if c == 0x13))
        clocks = [p for c, p in parsed if c == 0x12 and len(p) >= 8]
        self.assertEqual(((clocks[0][0] << 8) | clocks[0][1], clocks[0][2], clocks[0][3]),
                         (2020, 1, 5))
        self.assertEqual((clocks[0][5], clocks[0][6], clocks[0][7]), (3, 18, 55))
        self.assertEqual((clocks[-1][5], clocks[-1][6], clocks[-1][7]), (3, 26, 39))
        lengths = sorted(len(p) for c, p in parsed if c == 0x19)
        self.assertEqual(lengths, [1, 11])


if __name__ == "__main__":
    unittest.main()
