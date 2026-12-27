"""Regression checks on local copies only. Set ZCD_SPI_COPY for a custom location."""
from contextlib import redirect_stdout
from io import StringIO
import os
from pathlib import Path
import unittest

from audit_factory_audio import verified
from audit_normal_gain import saved_settings
from audit_power_pair import lifecycle, load_image, restore_paths, transport


class PowerPairTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = Path(os.environ.get("ZCD_SPI_COPY", "/fw/original/spi-original.bin"))
        if not path.is_file():
            raise unittest.SkipTest("set ZCD_SPI_COPY to the saved backup")
        cls.spi = verified(path, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
        cls.u, cls.d, cls.a = load_image(cls.spi)

    def test_reference(self):
        with redirect_stdout(StringIO()):
            transport(self.u, self.d, self.a)
            lifecycle(self.spi, self.d, self.a)

    def test_source_check_precedes_window_check(self):
        for base in (0x7e0000, 0x7f0000):
            self.assertEqual(saved_settings(self.spi, base), (57, 60, (18, 23, 0x43)))
        for src, window, expected in ((0x43, 0x9700, (False, False)),
                                      (0x49, 0x3001, (True, False)),
                                      (0x49, 0x9700, (True, True)),
                                      (0x42, 0x9700, (True, True))):
            self.assertEqual(restore_paths(self.a, src, window), expected)

    def test_transport_mutations(self):
        for pc in (0xfc, 0x2824, 0x139c, 0x1294, 0x1980, 0x2e4):
            altered = bytearray(self.u)
            altered[pc] ^= 1
            with self.subTest(site=hex(pc)), redirect_stdout(StringIO()), self.assertRaises(ValueError):
                transport(altered, self.d, self.a)

    def test_lifecycle_mutations(self):
        for pc in (0xc278, 0x93a98, 0x93cd0, 0x93ce0, 0x93cf0, 0x93fdc, 0x93d58, 0x93e28):
            altered = bytearray(self.a)
            altered[pc] ^= 1
            with self.subTest(site=hex(pc)), redirect_stdout(StringIO()), self.assertRaises(ValueError):
                lifecycle(self.spi, self.d, altered)


if __name__ == "__main__":
    unittest.main()
