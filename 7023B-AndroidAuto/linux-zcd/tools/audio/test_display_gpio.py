"""Synthetic checks for ARM GPIO caller recovery."""
from struct import pack
import unittest

from audit_display_gpio import calls, pins, display


class DisplayTest(unittest.TestCase):
    def test_forward_args(self):
        data = pack("<3I", 0xe3a0100c, 0xe3a00005, 0xeb000629)
        self.assertEqual(list(pins(data)), [(0x18b4, 5, 12)])

    def test_backward_conditional_branch(self):
        self.assertEqual(list(calls(pack("<I", 0x1afffffe), [0])), [(0, 0)])

    def test_no_inference_from_register(self):
        data = pack("<3I", 0xe1a01002, 0xe3a00005, 0xeb000629)
        with self.assertRaises(ValueError):
            list(pins(data))

    def test_refuse_unknown_image(self):
        with self.assertRaisesRegex(ValueError, "ramdisk"):
            display(b"MINFS")


if __name__ == "__main__":
    unittest.main()

