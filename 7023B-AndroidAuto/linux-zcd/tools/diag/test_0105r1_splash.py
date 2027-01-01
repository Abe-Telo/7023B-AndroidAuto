"""Offline checks for the 0105R1 startup splash and its fallback."""
import statistics
import struct
import subprocess
import sys
import tempfile
import time
import unittest
import zlib
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SPI = Path(sys.argv.pop(1)) if len(sys.argv) > 1 else None
sys.path.insert(0, str(ROOT / "tools/audio"))
import extract_toyota_splash as ex  # noqa: E402

FB = HERE / "zcd-fb-menu"


def rewrap(body, w=800, h=480, magic=b"ZSP1"):
    return struct.pack("<4sHHII", magic, w, h, len(body), zlib.crc32(body)) + body


def synthetic():
    px = [b"\0\0\0"] * ex.PLANE
    for i in range(1000, 1400):
        px[i] = bytes((i & 255, (i * 3) & 255, 200))
    px[-1] = b"\xff\0\0"
    return px


def ppm(path):
    data = Path(path).read_bytes()
    head = b"P6\n800 480\n255\n"
    assert data.startswith(head)
    return data[len(head):]


class Splash(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        cls.dir = Path(cls.tmp.name)
        cls.px = synthetic()
        cls.blob = ex.encode(cls.px)
        cls.good = cls.dir / "good.zsp"
        cls.good.write_bytes(cls.blob)
        cls.init = cls.dir / "init-test"
        subprocess.run(["gcc", "-std=c99", "-Wall", "-Wextra", "-Werror", "-O2", "-o", str(cls.init),
                        str(ROOT / "tools/ram/test_splash_init.c")], check=True)
        cls.helper = cls.dir / "helper"
        cls.helper.write_text(f'#!/bin/sh\nexec "{FB}" --host "$@"\n')
        cls.helper.chmod(0o755)

    @classmethod
    def tearDownClass(cls):
        cls.tmp.cleanup()

    def fb(self, path, mode="--host", out=None):
        args = [str(FB), mode] + (["--ppm", str(out)] if out else []) + ["--splash", str(path)]
        return subprocess.run(args, capture_output=True, text=True, timeout=10)

    def bad_assets(self):
        body = self.blob[16:]
        return {
            "empty": b"",
            "magic": rewrap(body, magic=b"ZSP2"),
            "width": rewrap(body, w=1024),
            "height": rewrap(body, h=600),
            "crc": self.blob[:-1] + bytes([self.blob[-1] ^ 1]),
            "truncated": self.blob[:-4],
            "trailing": self.blob + b"\0",
            "short": rewrap(body[:4]),
            "long": rewrap(body + body[:4]),
            "cut_run": rewrap(body + b"\x05\0"),
            "oversized": rewrap(b"\0" * (ex.MAX_PAYLOAD + 1)),
        }

    def test_render_32(self):
        out = self.dir / "a.ppm"
        r = self.fb(self.good, out=out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("SPLASH drawn 800x480 bpp=32 stride=3200 smem=1536000", r.stdout)
        self.assertEqual(ppm(out), b"".join(self.px))

    def test_render_16(self):
        out = self.dir / "b.ppm"
        r = self.fb(self.good, "--host16", out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("bpp=16 stride=1600", r.stdout)
        got = ppm(out)
        i = 1200 * 3
        want = self.px[1200]
        self.assertEqual(tuple(got[i:i + 3]), (want[0] & 0xf8, want[1] & 0xfc, want[2] & 0xf8))

    def test_rejects_bad_assets(self):
        missing = self.fb(self.dir / "none.zsp")
        self.assertEqual(missing.returncode, 2)
        self.assertEqual(self.fb(self.dir).returncode, 2)
        for name, blob in self.bad_assets().items():
            p = self.dir / f"{name}.zsp"
            p.write_bytes(blob)
            out = self.dir / f"{name}.ppm"
            r = self.fb(p, out=out)
            self.assertEqual(r.returncode, 2, name)
            self.assertFalse(out.exists(), name)
            with self.assertRaises(BaseException, msg=name):
                ex.check(blob)

    def init_run(self, helper, asset, limit=2000, *extra):
        return subprocess.run([str(self.init), str(helper), str(asset), str(self.dir / "out"), str(limit), *extra],
                              capture_output=True, text=True, timeout=10)

    def test_init_fallback(self):
        r = self.init_run(self.helper, self.good)
        self.assertIn("result=1 splash=1 SPLASH drawn", r.stdout)
        self.assertFalse((self.dir / "out").exists())
        r = self.init_run(self.helper, self.dir / "none.zsp")
        self.assertIn("result=0 splash=0", r.stdout)
        bad = self.dir / "corrupt.zsp"
        bad.write_bytes(self.blob[:100])
        self.assertIn("result=0 splash=0 SPLASH rejected", self.init_run(self.helper, bad).stdout)
        self.assertIn("result=0 splash=0", self.init_run(self.dir / "no-helper", self.good).stdout)
        slow = self.dir / "slow"
        slow.write_text("#!/bin/sh\nexec sleep 5\n")
        slow.chmod(0o755)
        t = time.monotonic()
        self.assertIn("result=0 splash=0 SPLASH timeout", self.init_run(slow, self.good, 50).stdout)
        self.assertLess(time.monotonic() - t, 3)
        self.assertEqual(self.init_run(self.helper, self.good, 50, "fail").returncode, 0)
        src = (ROOT / "tools/ram/zcd-ram-init.c").read_text()
        self.assertIn("if (!g_0103 || g_fail_op[0] || g_splash)", src)

    def test_boot_path_has_no_delay(self):
        src = (ROOT / "tools/ram/zcd-ram-init.c").read_text()
        body = src[src.index("static int splash_draw"):src.index("static void wait_reboot_hold")]
        self.assertNotRegex(body, r"(?<!u)sleep\(")
        main = src[src.index("\nint main"):src.index("run_menu();\n")]
        self.assertIn("splash_stage(SPLASH_IMAGE)", main)
        self.assertIn("splash_stage(SPLASH_FAT)", main)
        self.assertIn("if (!g_splash)", main)
        self.assertIn("SPLASH skip path=", src)
        self.assertIn("wait_fb0", src)
        build = (ROOT / "tools/build-0103-initramfs.sh").read_text()
        self.assertIn("SPLASH=${ZCD_SPLASH_ASSET:-}", build)

    def test_artwork_stays_out_of_tree(self):
        self.assertEqual(list(ROOT.rglob("*.zsp")), [])
        with self.assertRaises(SystemExit):
            ex.outside_checkout(ROOT / "tools/x.zsp")

    def test_factory_artwork(self):
        if SPI is None:
            self.skipTest("SPI backup not given")
        planes = ex.extract(SPI.read_bytes())
        px = ex.rgb_pixels(planes)
        self.assertEqual(px[0], b"\0\0\0")
        blob = ex.check(ex.encode(px))
        asset = self.dir / "toyota.zsp"
        asset.write_bytes(blob)
        out = self.dir / "toyota.ppm"
        r = self.fb(asset, out=out)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(ppm(out), b"".join(px))
        r = self.init_run(self.helper, asset)
        self.assertIn("result=1 splash=1", r.stdout)
        times, menu = [], []
        for _ in range(7):
            t = time.perf_counter()
            self.fb(asset)
            times.append((time.perf_counter() - t) * 1000)
            t = time.perf_counter()
            subprocess.run([str(FB), "--host", "--menu-0103", "X"], check=True)
            menu.append((time.perf_counter() - t) * 1000)
        print(f"SPLASH_TEST bytes={len(blob)} host_ms={statistics.median(times):.1f} "
              f"menu_ms={statistics.median(menu):.1f}", file=sys.stderr, flush=True)


if __name__ == "__main__":
    unittest.main()
