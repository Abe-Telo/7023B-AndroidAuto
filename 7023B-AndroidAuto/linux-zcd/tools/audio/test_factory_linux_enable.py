"""Negative checks for the factory-versus-Linux enable audit. No device I/O."""
from pathlib import Path
import os
import unittest

from audit_factory_audio import word
from audit_factory_linux_enable import audit, audit_factory, branch_target
from audit_mute_enable import load_images

SPI = Path(os.environ.get(
    "ZCD_SPI_COPY",
    "/work/wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin",
))
EXTRACTED = Path(os.environ.get(
    "ZCD_EXTRACTED",
    "/work/wt-drm29-da59/7023B-AndroidAuto/firmware/extracted",
))
UART = Path(os.environ.get(
    "ZCD_UART_ELF",
    "/work/f1c200s-linux-zcd/output/mcu-re/uart_com/uart_com.drv",
))
LOG93 = Path(os.environ.get(
    "ZCD_LOG93",
    "/work/f1c200s-linux-zcd/output/card-read/extract-0093-return/ZCD7106-20261225-0093",
))
LOG96 = Path(os.environ.get(
    "ZCD_LOG96",
    "/work/f1c200s-linux-zcd/output/card-read/extract-0096-return/ZCD7106-20261225-0096",
))


class FactoryLinuxEnableTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        needed = (SPI.is_file(), EXTRACTED.is_dir(), UART.is_file(),
                  LOG93.is_dir(), LOG96.is_dir())
        if not all(needed):
            raise unittest.SkipTest("saved firmware, UART_COM ELF and 0093/0096 logs are required")
        cls.img = load_images(EXTRACTED, SPI)

    def test_audit_passes(self):
        audit(EXTRACTED, SPI, UART, LOG93, LOG96)

    def test_source_lookup_is_not_a_delay(self):
        desk = self.img["desk"]
        self.assertEqual(word(desk, 0x8390), 0xE3A0000A)
        self.assertEqual(branch_target(0x8394, word(desk, 0x8394)), 0xC7DC)
        self.assertEqual(word(desk, 0xC810), 0xE350000A)
        self.assertEqual(word(desk, 0x8398), 0xE5C04002)

    def test_ioctl_one_reaches_first_open(self):
        aux = self.img["aux"]
        self.assertEqual(branch_target(0x130, word(aux, 0x130)), 0x16C)
        self.assertEqual(branch_target(0x174, word(aux, 0x174)), 0x0)
        self.assertEqual(branch_target(0x4, word(aux, 0x4)), 0xF20)

    def test_changed_first_open_call_is_rejected(self):
        aux = bytearray(self.img["aux"])
        aux[0x4:0x8] = (0xEB000000).to_bytes(4, "little")
        self.assertNotEqual(branch_target(0x4, word(aux, 0x4)), 0xF20)

    def test_changed_update_compare_is_rejected(self):
        extracted, spi = EXTRACTED, SPI
        _img, code = audit_factory(extracted, spi, UART)
        mutated = bytearray(code)
        mutated[0x110:0x114] = (0xE350009E).to_bytes(4, "little")
        self.assertNotEqual(word(mutated, 0x110), 0xE350009F)

    def test_line_in_uart_sites_stay_unique(self):
        app = self.img["app"]
        self.assertEqual(word(app, 0xF478), 0xE3A00096)
        self.assertEqual(word(app, 0xF544), 0xE3A00097)
        self.assertEqual(word(self.img["init"], 0xA4C8), 0xE3A0009F)

    def test_saved_hearing_marks_stay_fail(self):
        heard = (LOG93 / "audio-factory-startup.heard").read_text(encoding="utf-8")
        menu96 = (LOG96 / "menu.log").read_text(encoding="utf-8", errors="replace")
        self.assertEqual(heard.strip(), "NOT HEARD")
        self.assertIn("HARDWARE audio FAIL", menu96)


if __name__ == "__main__":
    unittest.main()
