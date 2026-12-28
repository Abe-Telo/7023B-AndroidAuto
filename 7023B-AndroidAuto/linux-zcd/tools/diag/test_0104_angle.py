"""Offline checks for the 0104 color camera and steering-angle analysis."""
import os
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

DIAG = Path(__file__).resolve().parent
CAM = DIAG / "zcd-cam-preview"
IW = DIAG / "zcd-input-watch"
FB = DIAG / "zcd-fb-menu"
STAGES = {1: ("park", "center"), 2: ("park", "left"), 3: ("park", "center"), 4: ("park", "right"),
          5: ("park", "center"), 6: ("reverse", "center"), 7: ("reverse", "center"), 8: ("reverse", "left"),
          9: ("reverse", "center"), 10: ("reverse", "right"), 11: ("reverse", "center"), 12: ("park", "center")}
WHEEL = {"left": 30, "center": 128, "right": 220}


def session(d, mcu=None, gpio=None, can=None, skip=(), answers=None):
    sig, rx, t, seq = ["I 0 start pio=1 lradc=1 inputs=0 writes=0", "I 0 can_interfaces=0 can_listening=0"], [], 1000, 0
    for n, (gear, wheel) in STAGES.items():
        for phase in ("before", "move", "hold", "after", "skip" if n in skip else "done"):
            seq += 1
            sig.append(f"S {t} {seq} {n} {phase} {gear} {wheel}")
            if phase == "hold":
                for k in range(3):
                    tt = t + 10 + k * 10
                    pe = gpio(gear, wheel) if gpio else 0x1800
                    sig.append(f"G {tt} pe11={(pe >> 11) & 1} mux=0 pull=1 pe=0x{pe:08x} pf=0x00000000 "
                               f"cfg0=0x0 cfg1=0x0 pull0=0x0 drv0=0x0 adc=32")
                    sig.append(f"C {tt} t={tt} phase=run frames={n * 10 + k} shown=1 lock=1 status=0x0 display=1 "
                               f"color=1 luma=90 chroma=10 marks=0 mark_x=-1 mark_top=0 snaps=0")
                    for cmd, payload in (mcu(gear, wheel, n) if mcu else []):
                        rx.append(f"T {tt} {cmd:02x} {len(payload)} {bytes(payload).hex()}")
                    for cid, payload in (can(gear, wheel) if can else []):
                        sig.append(f"N {tt} can0 {cid:08x} {bytes(payload).hex()}")
            t += 100
    (d / "angle-signals.log").write_text("\n".join(sig) + "\n")
    (d / "angle-mcu.log").write_text("\n".join(rx) + "\n")
    (d / "angle-answers.log").write_text("".join(f"A 1 {k} {v}\n" for k, v in (answers or {}).items()))
    subprocess.run([str(IW), "--angle-report", str(d)], check=True)
    return (d / "angle-report.txt").read_text()


class Angle(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = Path(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_reproduced_mcu_field(self):
        r = session(self.d, mcu=lambda g, w, n: [(0x61, [0, WHEEL[w], 1 if g == "reverse" else 0])])
        self.assertIn("0x61 UNKNOWN", r)
        self.assertIn("rx61.b1 park=yes reverse=yes reproduced", r)
        self.assertIn("rx61.b2", r.split("REVERSE GEAR CANDIDATES")[1])
        self.assertIn("mcu_steering: candidate field reproduced", r)
        self.assertIn("steering_outside_reverse: candidate field observed in park", r)

    def test_reverse_only_field(self):
        r = session(self.d, mcu=lambda g, w, n: [(0x40, [WHEEL[w] if g == "reverse" else 128])])
        self.assertIn("rx40.b0 park=no reverse=yes single-cycle", r)
        self.assertIn("steering_outside_reverse: no candidate field observed in park", r)

    def test_unrelated_traffic_ignored(self):
        def mcu(g, w, n):
            v = WHEEL[w]
            return [(0x12, [v]), (0x14, [v, 0]), (0x33, [v, 0]), (0x34, [v, 0]), (0x62, [n * 10])]
        r = session(self.d, mcu=mcu)
        self.assertIn("STEERING CANDIDATES\n  none", r)
        self.assertIn("mcu_steering: no candidate field observed", r)

    def test_gpio_and_can(self):
        r = session(self.d, gpio=lambda g, w: 0x1000 if g == "reverse" else 0x1800,
                    can=lambda g, w: [(0x123, [WHEEL[w], 0])])
        self.assertIn("can0:123.b0 park=yes reverse=yes reproduced", r)
        self.assertIn("automatic_reverse: possible from PE11", r)
        self.assertIn("vehicle_electronics_steering: candidate", r)

    def test_incomplete_cycle(self):
        r = session(self.d, mcu=lambda g, w, n: [(0x61, [WHEEL[w]])], skip=(2, 8))
        self.assertIn("mcu_steering: unverified, no complete cycle", r)
        self.assertIn("At least one steering cycle was incomplete.", r)

    def test_user_observations(self):
        r = session(self.d, answers={"visible": "yes", "guides": "yes", "motion": "moving", "left": "yes",
                                     "right": "yes", "center": "yes", "outside": "no"})
        self.assertIn("camera_embedded_guidelines: yes", r)
        self.assertIn("embedded_guideline_motion: user confirmed", r)
        self.assertIn("vehicle_electronics_steering: likely upstream", r)
        self.assertIn("linux_draws_guidelines: not needed", r)
        r = session(self.d, answers={"visible": "yes", "guides": "no"})
        self.assertIn("linux_draws_guidelines: yes", r)

    def test_event_driven_field_is_carried(self):
        session(self.d)
        lines = (self.d / "angle-signals.log").read_text().splitlines()
        rx = []
        for line in lines:
            p = line.split()
            if p[0] == "S" and p[4] == "move":
                rx.append(f"T {int(p[1]) + 5} 63 1 {WHEEL[p[6]]:02x}")
        (self.d / "angle-mcu.log").write_text("\n".join(rx) + "\n")
        subprocess.run([str(IW), "--angle-report", str(self.d)], check=True)
        self.assertIn("rx63.b0 park=yes reverse=yes reproduced", (self.d / "angle-report.txt").read_text())

    def test_recorder(self):
        ctrl = self.d / "ctrl"
        ctrl.mkdir()
        pio = bytearray(4096)
        pio[0x894:0x898] = (7 << 12).to_bytes(4, "little")
        pio[0x8AC:0x8B0] = (1 << 22).to_bytes(4, "little")
        pio[0x8A0:0x8A4] = (1 << 11).to_bytes(4, "little")
        adc = bytearray(4096)
        adc[0x40C] = 40
        (self.d / "pio").write_bytes(pio)
        (self.d / "adc").write_bytes(adc)
        (ctrl / "stage").write_text("1 1 hold park center\n")
        env = dict(os.environ, ZCD_ANGLE_PIO=str(self.d / "pio"), ZCD_ANGLE_ADC=str(self.d / "adc"))
        p = subprocess.Popen([str(IW), "--angle-record", str(self.d), str(ctrl)], env=env)
        for _ in range(100):
            if (ctrl / "ack").exists():
                break
            time.sleep(0.02)
        time.sleep(0.3)
        p.terminate()
        self.assertEqual(p.wait(5), 0)
        log = (self.d / "angle-signals.log").read_text()
        self.assertIn("1 1 hold park center", log)
        self.assertIn("pe11=1 mux=7 pull=1", log)
        self.assertIn("adc=40", log)
        self.assertIn("phase=absent", log)
        self.assertEqual((self.d / "pio").read_bytes(), bytes(pio))


class Camera(unittest.TestCase):
    def test_self_test(self):
        out = subprocess.check_output([str(CAM), "--host-test"], text=True)
        self.assertIn("color=bt601-nv12 gray=fallback", out)

    def test_snapshot_needs_permission(self):
        r = subprocess.run([str(CAM), "--session", "/tmp", "--snap-dir", "/tmp"], capture_output=True, text=True)
        self.assertEqual(r.returncode, 1)
        self.assertIn("--allow-snap", r.stderr)

    def test_convert(self):
        with tempfile.TemporaryDirectory() as tmp:
            w, h = 16, 8
            src = Path(tmp, "in.nv12")
            src.write_bytes(bytes([145] * (w * h)) + bytes([54, 34] * (w * h // 4)))
            out = Path(tmp, "out.ppm")
            subprocess.run([str(CAM), "--convert", str(src), str(w), str(h), str(out)], check=True)
            px = out.read_bytes().split(b"\n", 3)[3][:3]
            self.assertLess(px[0], 20)
            self.assertGreater(px[1], 240)
            self.assertLess(px[2], 20)

    def test_strip_leaves_camera_area(self):
        hit = lambda x, y: subprocess.check_output([str(FB), "--hit-page-0103", "strip", str(x), str(y)],
                                                   text=True).strip()
        self.assertEqual(hit(700, 450), "stop")
        self.assertNotIn(hit(700, 300), ("done", "skip", "stop"))


if __name__ == "__main__":
    unittest.main()
