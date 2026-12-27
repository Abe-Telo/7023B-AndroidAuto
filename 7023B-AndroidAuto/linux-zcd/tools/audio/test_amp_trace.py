"""Independent negative checks for the factory volume and mute traces. No device I/O."""
from pathlib import Path
from struct import unpack_from
import unittest

from audit_factory_startup import module
from audit_volume_edges import step
from audit_factory_audio import verified

SPI = Path("/fw/original/spi-original.bin")
if not SPI.is_file():
    SPI = None


def images():
    spi = verified(SPI, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    fs = spi[0x24400:]
    app, _ = module(fs, 0x438, b"app_root.axf",
                    "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    desk, _ = module(fs, 0x1228, b"desktop.mod",
                     "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    init = verified(Path("/fw/extracted/apps/init.axf.sec0.dec"),
                    "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536")
    return app, desk, init


class AmpTraceTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if SPI is None:
            raise unittest.SkipTest("SPI backup is not mounted")
        cls.app, cls.desk, cls.init = images()

    def test_zero_to_one_selects_mute_then_unmute(self):
        _, events = step(self.app, self.desk, 1, [0, 23], 0, 0, 1)
        self.assertEqual(events, [("request", 1, 0x83), ("level", 1), ("request", 1, 0x84)])

    def test_failed_update_keeps_second_request_muted(self):
        _, events = step(self.app, self.desk, 1, [0, 23], 0, 0, 0)
        self.assertEqual(events[-1], ("request", 1, 0x83))

    def test_positive_steps_do_not_request_mute_change(self):
        for old, up, new in ((20, 1, 21), (21, 0, 20)):
            _, events = step(self.app, self.desk, up, [old, 23], 0, 0, 1)
            self.assertEqual(events, [("level", new)])

    def test_changed_zero_compare_is_rejected(self):
        broken = bytearray(self.app)
        broken[0x3DCA4:0x3DCA8] = (0xE3500002).to_bytes(4, "little")
        _, events = step(broken, self.desk, 1, [0, 23], 0, 0, 1)
        self.assertNotEqual(events, [("request", 1, 0x83), ("level", 1), ("request", 1, 0x84)])

    def test_init_requests_enable_when_stored_level_is_nonzero(self):
        # init 0x2A50 sets the stored byte, then requests ON only when that byte is nonzero.
        self.assertEqual(unpack_from("<I", self.init, 0x2A54)[0], 0xE5981604)
        self.assertEqual(unpack_from("<I", self.init, 0x2A64)[0], 0xE5981628)
        self.assertEqual(unpack_from("<I", self.init, 0x2A68)[0], 0xE3500000)
        self.assertEqual(unpack_from("<I", self.init, 0x2A6C)[0], 0x13A00001)
        self.assertEqual(unpack_from("<I", self.init, 0x2A70)[0], 0x03A00000)

    def test_shutdown_requests_mute_before_source_0x43(self):
        self.assertEqual(unpack_from("<I", self.init, 0x9C78)[0], 0xE5971628)
        self.assertEqual(unpack_from("<I", self.init, 0x9C7C)[0], 0xE3A00000)
        self.assertEqual(unpack_from("<I", self.init, 0x9C88)[0], 0xE3A00043)


if __name__ == "__main__":
    unittest.main()
