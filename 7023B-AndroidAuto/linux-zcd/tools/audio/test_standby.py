"""Negative controls for the closed PE2 model. No firmware needed."""
from struct import pack
import unittest

from audit_standby import PE, simulate


class StandbyTest(unittest.TestCase):
    def test_literal_read_modify_store(self):
        block = pack("<5I", 0xe59f1008, 0xe5910000, 0xe3c00004, 0xe5810000, PE+16)
        self.assertEqual(simulate(block, 0, 16, 0x1004), [(PE+16, 0x1000)])

    def test_unknown_store_fails(self):
        block = pack("<3I", 0xe59f1000, 0xe5811000, PE+4)
        with self.assertRaisesRegex(ValueError, "unexpected store"):
            simulate(block, 0, 8, 0)

    def test_external_call_fails(self):
        with self.assertRaisesRegex(ValueError, "unsupported"):
            simulate(pack("<I", 0xeb000000), 0, 4, 0)

    def test_wrong_pin_fails(self):
        with self.assertRaisesRegex(ValueError, "unexpected ARM"):
            simulate(pack("<3I", 0xe3a01003, 0xe3a00005, 0xeb000000), 16, 16, 0, 8)

    def test_saved_mux_is_seven(self):
        self.assertEqual((0x37707755 >> 8) & 7, 7)
        self.assertEqual((0x37777755 >> 8) & 7, 7)
        self.assertEqual((0x1000 >> 2) & 1, 0)


if __name__ == "__main__":
    unittest.main()
