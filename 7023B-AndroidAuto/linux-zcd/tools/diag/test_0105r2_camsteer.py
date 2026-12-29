"""Offline checks for the 0105R2 CAMERA & STEERING menu and comparison."""
import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
SPI = Path(sys.argv.pop(1)) if len(sys.argv) > 1 else None
sys.path.insert(0, str(ROOT / "tools/audio"))
import camsteer_preset as preset  # noqa: E402
import extract_toyota_splash as splash  # noqa: E402
from audit_0104_reverse import callers, config, walk  # noqa: E402
from audit_factory_config import app_config  # noqa: E402
from audit_mcu_progress import word  # noqa: E402

IW, CAM, FB = HERE / "zcd-input-watch", HERE / "zcd-cam-preview", HERE / "zcd-fb-menu"
PRESET = HERE / "toyota-highlander.json"
GUIDE = (HERE / "zcd-0103.sh").read_text(encoding="utf-8")
PROMPTS = ["center", "left", "center", "right", "center"]
VALUE = {"still": 100, "center": 100, "left": 20, "right": 180}


def stages(name):
    out = []
    if name in ("park", "combined"):
        out += [(1, "park", "still")] + [(2 + i, "park", PROMPTS[i % 5]) for i in range(10)]
    if name in ("reverse", "combined"):
        out += [(12, "reverse", "still"), (13, "reverse", "still")]
        out += [(14 + i, "reverse", PROMPTS[i % 5]) for i in range(10)]
        out += [(24, "park", "still")]
    return out


def still(gear, wheel, n):
    base = 13 if gear == "reverse" else 1
    ref = f"c{base}"
    lref = f"l{base + 2}" if n >= base + 2 else "none"
    rref = f"r{base + 4}" if n >= base + 4 else "none"
    return dict(lock=1, cref=ref, dref=3, dx=0, lref=lref, dl=3 if lref != "none" else -1,
                rref=rref, dr=3 if rref != "none" else -1)


def moving(gear, wheel, n):
    c = still(gear, wheel, n)
    if wheel in ("left", "right"):
        c.update(dref=60, dx=-40 if wheel == "left" else 40,
                 dl=3 if wheel == "left" else 70, dr=3 if wheel == "right" else 70)
        if c["rref"] == "none":
            c["dr"] = -1
    return c


def record(root, name="combined", mcu=None, cam=still, skip=(), pe=True):
    d = root / f"camsteer-{name}"
    d.mkdir(exist_ok=True)
    sig, rx, t, seq, fr = ["I 0 start pio=1 lradc=1 inputs=0 writes=0"], [], 1000, 0, 0
    for n, gear, wheel in stages(name):
        for phase in ("move", "hold", "skip" if n in skip else "done"):
            seq += 1
            sig.append(f"S {t} {seq} {n} {phase} {gear} {wheel}")
            if phase == "hold":
                for k in range(3):
                    tt = t + 10 + 10 * k
                    level = 0x1000 if pe and gear == "reverse" else 0x1800
                    sig.append(f"G {tt} pe11={level >> 11 & 1} mux=0 pull=1 pe=0x{level:08x} pf=0x0 "
                               f"cfg0=0x0 cfg1=0x0 pull0=0x0 drv0=0x0 adc=32")
                    fr += 5
                    fields = " ".join(f"{a}={b}" for a, b in cam(gear, wheel, n).items())
                    sig.append(f"C {tt} t={tt} phase=run frames={fr} shown=1 display=1 color=1 snaps=0 "
                               f"fps10=250 mdiff=2 {fields}")
                    for cmd, payload in (mcu(gear, wheel, n) if mcu else []):
                        rx.append(f"T {tt} {cmd:02x} {len(payload)} {bytes(payload).hex()}")
            t += 100
    (d / "angle-signals.log").write_text("\n".join(sig) + "\n")
    (d / "angle-mcu.log").write_text("\n".join(rx) + "\nT 1 30 4 redacted\n")
    subprocess.run([str(IW), "--camsteer-report", str(root), name], check=True)
    return (d / "report.txt").read_text()


class Comparison(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_repeated_direction(self):
        r = record(self.root, mcu=lambda g, w, n: [(0x61, [VALUE[w]])])
        self.assertIn("rx61.b0 park=repeated/left-lower reverse=repeated/left-lower", r)
        self.assertIn("PARK AND REVERSE: SAME CANDIDATE IN BOTH", r)
        self.assertIn("DECODED STEERING ANGLE: NONE", r)
        self.assertIn("REVERSE INPUT: PE11 LOW IN REVERSE AND HIGH AGAIN IN PARK", r)

    def test_reverse_only(self):
        r = record(self.root, mcu=lambda g, w, n: [(0x61, [VALUE[w] if g == "reverse" else 100])])
        self.assertIn("PARK SIGNAL: NO ANGLE DATA", r)
        self.assertIn("PARK AND REVERSE: CANDIDATE IN REVERSE ONLY", r)

    def test_one_cycle_is_not_enough(self):
        r = record(self.root, "park", mcu=lambda g, w, n: [(0x61, [VALUE[w] if n < 7 else 100])])
        self.assertIn("PARK SIGNAL: NO ANGLE DATA", r)
        self.assertIn("PARK DIRECTION: UNKNOWN", r)

    def test_buttons_are_not_steering(self):
        r = record(self.root, "park", mcu=lambda g, w, n: [(c, [VALUE[w]]) for c in (0x10, 0x11, 0x13, 0x1c, 0x12)])
        self.assertIn("NO ANGLE DATA", r)
        self.assertIn("redacted=1", r)

    def test_skipped_window(self):
        r = record(self.root, "reverse", skip=(15,))
        self.assertIn("REVERSE SIGNAL: INCOMPLETE", r)
        self.assertIn("skipped", r)

    def test_video_change_separate(self):
        r = record(self.root, cam=moving)
        self.assertIn("PARK VIDEO CHANGE: REPEATED CHANGE WITH TURNS", r)
        self.assertIn("REVERSE VIDEO CHANGE: REPEATED CHANGE WITH TURNS", r)
        self.assertIn("PARK SIGNAL: NO ANGLE DATA", r)
        self.assertIn("REVERSE DIRECTION: VIDEO CHANGE SIDE REPEATED", r)
        self.assertIn("DECODED STEERING ANGLE: NONE", r)
        r = record(self.root)
        self.assertIn("PARK VIDEO CHANGE: NO REPEATED CHANGE", r)

    def test_no_signal(self):
        r = record(self.root, cam=lambda g, w, n: dict(lock=0, cref="none", dref=-1), pe=False)
        self.assertIn("VIDEO: NO VIDEO SIGNAL", r)
        self.assertIn("REVERSE INPUT: NO REVERSE EVENT", r)
        self.assertIn("PARK SIGNAL: NO ANGLE DATA", r)
        self.assertIn("PARK VIDEO CHANGE: NOT MEASURED", r)

    def test_video_loss(self):
        r = record(self.root, "park", cam=lambda g, w, n: dict(still(g, w, n), lock=0) if n == 4 else still(g, w, n))
        self.assertIn("VIDEO: SEEN WITH LOSSES", r)
        self.assertIn("PARK VIDEO CHANGE: NOT MEASURED", r)

    def test_unknown_report_refused(self):
        self.assertEqual(subprocess.run([str(IW), "--camsteer-report", str(self.root), "../x"]).returncode, 1)


class Menu(unittest.TestCase):
    def test_menu(self):
        hit = subprocess.check_output([str(FB), "--hit-menu-0103", "400", "420"], text=True).strip()
        self.assertEqual(hit, "camsteer")
        out = subprocess.check_output([str(CAM), "--host-test"], text=True)
        self.assertIn("motion=numeric-frame-difference stored=memory-only", out)

    def test_feature_has_no_transmit(self):
        body = GUIDE[GUIDE.index("# ---------- CAMERA & STEERING"):GUIDE.index("# ---------- camera and vehicle")]
        for bad in ("z_tx", "z_arm", "z_aux", "z_audio", "z_fm", "z_media", "g_put snap", "ZCD_CAMERA_SNAP_ALLOW=1"):
            self.assertNotIn(bad, body)
        self.assertIn("mcu_tx=0", body)
        self.assertIn(preset.FIELDS, body)


class Preset(unittest.TestCase):
    def test_preset(self):
        data = preset.check(PRESET)
        self.assertIsNone(data["diagnostics"]["angle_source"])

    def test_unsafe_preset_refused(self):
        data = json.loads(PRESET.read_text())
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp, "p.json")
            for key, val in (("mcu_tx", True), ("overlay", True), ("save_images", True),
                             ("angle_source", "pe11"), ("repetitions", 1)):
                changed = json.loads(json.dumps(data))
                changed["diagnostics"][key] = val
                p.write_text(json.dumps(changed))
                with self.assertRaises(Exception):
                    preset.check(p)
            slow = json.loads(json.dumps(data))
            slow["splash"]["delay_ms"] = 500
            p.write_text(json.dumps(slow))
            with self.assertRaises(Exception):
                preset.check(p)
            with self.assertRaises(FileNotFoundError):
                preset.check(Path(tmp, "missing.json"))


@unittest.skipUnless(SPI, "SPI backup not given")
class Factory(unittest.TestCase):
    def test_logo_and_insertion(self):
        spi = SPI.read_bytes()
        self.assertEqual(len(splash.extract(spi)[0]), splash.PLANE)
        files = {}
        for base in (0x24400, 316432):
            fs = spi[base:]
            files.update(walk(fs, word(fs, 8), word(fs, 12)))
        a, d = files["apps/app_root.axf#0"], files["mod/desktop.mod#0"]
        self.assertIn(0xc394, callers(a, 0x9d98))
        self.assertIn(0xb4bc, callers(a, 0x9eac))
        self.assertIn(0xb4cc, callers(a, 0xaae0))
        self.assertEqual(word(a, 0x91de4), 0xe284001a)
        self.assertIn(b"d:\\mod\\update.mod", d)
        shell = files.get("shell.zgj#0") or files.get("shell.zgj")
        if shell:
            self.assertIn(b"y:\\config\\config.bin", shell)
        code = b"".join(v for k, v in files.items() if k.endswith("#0")).lower()
        self.assertNotIn(b"toyota", code)
        cfg = app_config(files["app_config.bin"])
        keys = [k for s in cfg.values() for k in s]
        self.assertFalse([k for k in keys if re.search(r"toyota|angle|vehicle|guideline", k, re.I)])
        self.assertEqual(config(spi)["back_io"]["back_io_data"], (0,))


if __name__ == "__main__":
    unittest.main()
