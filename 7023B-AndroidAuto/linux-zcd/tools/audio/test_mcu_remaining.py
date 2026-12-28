"""Negative checks for the remaining MCU/audio audit."""
import os
import unittest
from pathlib import Path

from audit_mcu_remaining import firmware
from audit_uart_inventory import require


def spi_path():
    here = Path(__file__).resolve()
    candidates = [
        Path(os.environ["SPI"]) if os.environ.get("SPI") else None,
        here.parents[3] / "backups/spi-original.bin",
        Path("/spi.bin"),
    ]
    for path in candidates:
        if path and path.is_file():
            return path
    return None


class McuRemainingTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        path = spi_path()
        if path is None:
            raise unittest.SkipTest("SPI backup is not in this checkout")
        cls.spi = path.read_bytes()

    def test_firmware_pins(self):
        firmware(self.spi)

    def test_wrong_spi_rejected(self):
        bad = bytearray(self.spi)
        bad[0] ^= 0xFF
        with self.assertRaises(ValueError):
            firmware(bytes(bad))

    def test_require_helper(self):
        with self.assertRaises(ValueError):
            require(False, "forced")


if __name__ == "__main__":
    unittest.main()
