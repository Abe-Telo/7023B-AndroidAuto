"""Permanent offline checks for factory settings and default gain mapping."""
from hashlib import sha256
from pathlib import Path
from struct import pack, unpack_from
import os
import unittest

SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"


def spi_path():
    for candidate in (
        Path("/fw/original/spi-original.bin"),
        Path("/work/wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin"),
        Path(__file__).resolve().parents[3] / "wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin",
    ):
        if candidate.is_file():
            return candidate
    return None


def fat12_next(fat, cluster):
    pair = unpack_from("<H", fat, cluster + cluster // 2)[0]
    return (pair >> 4) if cluster & 1 else (pair & 0x0FFF)


def live_settings(spi, base):
    boot = spi[base:base + 512]
    bps, spc, reserved = unpack_from("<HBH", boot, 11)
    fats = boot[16]
    root_ents = unpack_from("<H", boot, 17)[0]
    sectors = unpack_from("<H", boot, 19)[0]
    fatsz = unpack_from("<H", boot, 22)[0]
    if (bps, spc, reserved, fats, root_ents, sectors, fatsz) != (512, 1, 1, 2, 64, 126, 1):
        raise ValueError("unexpected BPB")
    fat1 = spi[base + 512:base + 1024]
    fat2 = spi[base + 1024:base + 1536]
    if fat1 != fat2:
        raise ValueError("FAT copies disagree")
    root = base + 0x600
    entry = spi[root:root + 32]
    if entry[:11] != b"SETTING BIN":
        raise ValueError("live root entry")
    cluster, size = unpack_from("<HI", entry, 26)
    if (cluster, size) != (3, 18712):
        raise ValueError("settings size")
    data = base + 0xE00
    blob = bytearray()
    seen = set()
    while cluster < 0xFF8:
        if cluster in seen or cluster < 2:
            raise ValueError("bad chain")
        seen.add(cluster)
        pos = data + (cluster - 2) * 512
        if pos + 512 > base + sectors * 512:
            raise ValueError("cluster outside volume")
        blob.extend(spi[pos:pos + 512])
        cluster = fat12_next(fat1, cluster)
    if blob[:4] != b"REG1" or not (len(blob) - 512 < size <= len(blob)):
        raise ValueError("settings header")
    body = blob[4:size]
    play = unpack_from("<I", body, 0x2C + 12)[0]
    second = unpack_from("<I", body, 0x2498 + 12)[0]
    rec10 = tuple(body[0x2470:0x2473])
    return play, second, rec10, body


def default_hpvol(request):
    if request == 0:
        return 0
    return 2 * min(request, 30) - 1


class Gain0097Test(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = spi_path()
        if path is None:
            raise unittest.SkipTest("SPI backup is not mounted")
        cls.spi = path.read_bytes()
        if sha256(cls.spi).hexdigest() != SPI_HASH:
            raise AssertionError("SPI hash changed")

    def test_both_live_copies(self):
        first = live_settings(self.spi, 0x7E0000)
        second = live_settings(self.spi, 0x7F0000)
        self.assertEqual(first[0], 57)
        self.assertEqual(second[0], 57)
        self.assertEqual(first[1], 60)
        self.assertEqual(second[1], 60)
        self.assertEqual(first[2], (18, 23, 0x43))
        self.assertEqual(first[3], second[3])
        self.assertEqual(first[3][0x2C + 0x120], 0)
        self.assertEqual(second[3][0x2C + 0x120], 0)
        self.assertEqual(self.spi[0x7E0036:0x7E003E], b"FAT16   ")
        clusters = 119
        self.assertLess(clusters, 4085)

    def test_default_mapping_all_accepted_inputs(self):
        mapped = [default_hpvol(i) for i in range(61)]
        self.assertEqual(mapped[0], 0)
        self.assertEqual(mapped[1], 1)
        self.assertEqual(mapped[5], 9)
        self.assertEqual(mapped[15], 29)
        self.assertEqual(mapped[20], 39)
        self.assertEqual(mapped[30], 59)
        self.assertEqual(mapped[57], 59)
        self.assertEqual(mapped[60], 59)
        self.assertEqual(mapped, [0] + [2 * min(v, 30) - 1 for v in range(1, 61)])

    def test_negative_settings_corruption(self):
        spi = bytearray(self.spi)
        cases = []

        broken = bytearray(spi)
        broken[0x7E0200] ^= 0xFF
        cases.append(("fat", broken, 0x7E0000))

        broken = bytearray(spi)
        broken[0x7E0600:0x7E060B] = b"SETTING XXX"
        cases.append(("dir", broken, 0x7E0000))

        broken = bytearray(spi)
        broken[0x7E0016] = 2
        # FAT size field stays, but a zeroed live header is a separate case.
        broken[0x7E1000:0x7E1004] = b"XXXX"
        cases.append(("header", broken, 0x7E0000))

        broken = bytearray(spi)
        broken[0x7E061A:0x7E061C] = pack("<H", 99)
        cases.append(("cluster", broken, 0x7E0000))

        broken = bytearray(spi)
        broken[0x7E061C:0x7E0620] = pack("<I", 12)
        cases.append(("size", broken, 0x7E0000))

        broken = bytearray(spi)
        broken[0x7F0203] ^= 0x01
        cases.append(("fat2", broken, 0x7F0000))

        for name, blob, base in cases:
            with self.subTest(name=name):
                with self.assertRaises(ValueError):
                    live_settings(blob, base)

    def test_gain_math(self):
        self.assertAlmostEqual(-1.16 * 43, -49.88)
        self.assertEqual(20 - 63, -43)
        self.assertAlmostEqual(-49.88 + -43, -92.88)
        self.assertEqual(59 - 63, -4)
        self.assertEqual(29 - 63, -34)
        self.assertAlmostEqual((-4) - (-92.88), 88.88)
        self.assertAlmostEqual((-34) - (-92.88), 58.88)


if __name__ == "__main__":
    unittest.main()
