"""Offline regression tests for the ZCD7106 audio and Bluetooth models."""
import unittest
from audit_factory_audio import bt_state, codec_db, gate_request


class AudioTest(unittest.TestCase):
    def test_historical_readbacks(self):
        for dpc, om, expected in [(0x80000000, 0xCCE0803A, -5),
                                  (0x8002B000, 0xCC068614, -92.88),
                                  (0x80021000, 0xCCE6861E, -71.28)]:
            self.assertAlmostEqual(sum(codec_db(dpc, om)), expected)

    def test_reject_muted_or_inactive_path(self):
        for dpc, om in [(0x80021000, 0xC0E68600), (0x0002B000, 0xCCE68614),
                        (0x80021000, 0xCF068614), (0x80021000, 0xCC068600)]:
            with self.assertRaises(ValueError):
                codec_db(dpc, om)

    def test_gate(self):
        self.assertEqual(gate_request(0, 0, (20, 20), 0), 0x83)
        self.assertEqual(gate_request(1, 1, (20, 20), 0), 0x83)
        self.assertEqual(gate_request(1, 0, (0, 20), 0), 0x83)
        self.assertEqual(gate_request(1, 0, (0, 20), 1), 0x84)
        self.assertEqual(gate_request(1, 0, (20, 0), 1), 0x83)
        self.assertEqual(gate_request(1, 0, None, 1), 0x84)

    def test_bt_state(self):
        self.assertEqual([bt_state(i, 0) for i in range(6)], [0, 0, 0, 2, 2, 3])
        self.assertEqual([bt_state(4, i) for i in range(7)], [2, 2, None, 5, 6, 2, 5])
        self.assertEqual(bt_state(4, 2, 3, 0), 7)
        self.assertEqual(bt_state(4, 2, 3, -1), 4)
        self.assertEqual(bt_state(4, 2, 6, 0), 6)
        self.assertIsNone(bt_state(4, 2, 3))
        self.assertEqual(bt_state(99, 2, 1), 1)


if __name__ == "__main__":
    unittest.main()
