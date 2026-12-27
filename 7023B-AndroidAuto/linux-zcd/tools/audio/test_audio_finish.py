"""Negative checks for the offline audio-finish audit. No device I/O."""
from pathlib import Path
import os
import unittest

from audit_audio_finish import om_fields, script_key
from audit_factory_audio import verified

SPI = Path(os.environ.get("ZCD_SPI_COPY", "/fw/original/spi-original.bin"))


class AudioFinishTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not SPI.is_file():
            raise unittest.SkipTest("set ZCD_SPI_COPY to the saved backup")
        cls.spi = verified(SPI, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")

    def test_method_is_one(self):
        self.assertEqual(script_key(self.spi, "audio_para", "method"), (1, 0x9F7C))

    def test_switch_bits_are_not_mute_when_set(self):
        during = om_fields(0xCCE68614)
        self.assertEqual((during["lhp"], during["rhp"]), (1, 1))
        stopped = om_fields(0xC0E68614)
        self.assertEqual((stopped["lhp"], stopped["rhp"]), (0, 0))

    def test_cleared_switch_is_rejected_by_unmuted_mask(self):
        self.assertNotEqual(0xC0E68614 & 0xFF008000, 0xCC008000)

    def test_changed_method_value_is_rejected(self):
        blob = bytearray(self.spi)
        blob[0x9F7C] = 0
        value, _ = script_key(blob, "audio_para", "method")
        self.assertNotEqual(value, 1)


if __name__ == "__main__":
    unittest.main()
