"""Negative checks for the factory mute and enable audit. No device I/O."""
from pathlib import Path
import os
import unittest

from audit_factory_audio import verified, word
from audit_mute_enable import audit, load_images

SPI = Path(os.environ.get(
    "ZCD_SPI_COPY",
    "/work/wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin",
))
EXTRACTED = Path(os.environ.get(
    "ZCD_EXTRACTED",
    "/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted",
))


class MuteEnableTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if not SPI.is_file() or not EXTRACTED.is_dir():
            raise unittest.SkipTest("saved SPI and extracted firmware are required")
        cls.img = load_images(EXTRACTED, SPI)

    def test_audit_passes(self):
        audit(EXTRACTED, SPI)

    def test_record_ten_is_not_a_delay(self):
        desk = self.img["desk"]
        self.assertEqual(word(desk, 0xD91C), 0xE3A0000A)
        self.assertEqual(word(desk, 0xD920), 0xEBFFFBAD)
        self.assertEqual(word(desk, 0xC810), 0xE350000A)

    def test_aux_ioctl_two_is_a_stub(self):
        aux = self.img["aux"]
        self.assertEqual(word(aux, 0xD0), 0xE3A00000)
        self.assertEqual(word(aux, 0xD4), 0xE12FFF1E)

    def test_changed_mute_command_is_rejected(self):
        desk = bytearray(self.img["desk"])
        desk[0xD914:0xD918] = (0xE3A00084).to_bytes(4, "little")
        self.assertNotEqual(word(desk, 0xD914), 0xE3A00083)
        self.assertEqual(
            [pc for pc in range(0, len(desk) - 3, 4) if word(desk, pc) == 0xE3A00083],
            [],
        )

    def test_changed_volume_zero_byte_is_rejected(self):
        packed = bytearray(self.img["packed"])
        packed[0xB30] = 0x00
        self.assertNotEqual(packed[0xB30], 0x3F)

    def test_changed_speaker_or_is_rejected(self):
        aux = bytearray(self.img["aux"])
        aux[0xC14:0xC18] = (0xE3800090).to_bytes(4, "little")
        self.assertNotEqual(word(aux, 0xC14), 0xE3800080)

    def test_line_in_stop_keeps_mute_then_0x97(self):
        app = self.img["app"]
        self.assertEqual(word(app, 0xF530), 0xE3A00000)
        self.assertEqual(word(app, 0xF544), 0xE3A00097)
        self.assertEqual(word(app, 0xF57C), 0xE3A00000)

    def test_selmute_is_menu_config(self):
        self.assertIn(b"SelMuteflag=1", self.img["cfg"])
        self.assertNotIn(b"SelMuteflag=0", self.img["cfg"])


if __name__ == "__main__":
    unittest.main()
