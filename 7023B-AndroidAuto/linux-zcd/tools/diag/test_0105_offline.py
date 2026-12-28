"""Offline checks for the 0105 FM tuner, PE11 input, headlights and camera."""
from pathlib import Path
import os
import re
import subprocess
import sys
import unittest

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
FM = ROOT / "tools/fm"
SPI = Path(sys.argv.pop(1)) if len(sys.argv) > 1 else None
sys.path.insert(0, str(ROOT / "tools/audio"))


def run(exe, *args, env=None):
    e = {k: v for k, v in os.environ.items() if not k.startswith("ZCD_")}
    e.update(env or {})
    return subprocess.run([str(exe), *args], capture_output=True, text=True, env=e, timeout=30)


def guide_body(first, after):
    guide = (HERE / "zcd-0103.sh").read_text()
    return guide[guide.index(first + "() {"):guide.index(after + "() {")]


def writes(out):
    return [(int(r, 16), int(v, 16)) for r, v in re.findall(r"fm write slave=0x10 reg=(0x\w+) val=(0x\w+)", out)]


def rmws(out):
    return [tuple(int(x, 16) for x in m) for m in re.findall(r"fm rmw reg=(0x\w+) mask=(0x\w+) val=(0x\w+)", out)]


class Factory(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        if SPI is None:
            raise unittest.SkipTest("SPI backup not given")
        from audit_0104_reverse import walk, word
        cls.word = staticmethod(word)
        cls.files = {}
        for base in (0x24400, 316432):
            fs = SPI.read_bytes()[base:]
            for path, data in walk(fs, word(fs, 8), word(fs, 12)):
                cls.files[path] = data

    def check(self, name, table):
        buf = self.files[name]
        for pc, want in table.items():
            self.assertEqual(self.word(buf, pc), want, f"{name} {pc:#x}")

    def test_fm_driver(self):
        self.check("drv/fm.drv#0", {
            0x7a8: 0xe0004324, 0x7bc: 0xe0000225,           # range packing
            0xc14: 0xe3a00049, 0xc38: 0xe3a00027, 0xc54: 0xe3a0002f, 0xc60: 0xe3a00037,
            0xc70: 0xe3a00038, 0xc80: 0xe3a00039, 0xc90: 0xe3a0003a, 0xc08: 0xe0811420,
            0xef0: 0x1d081e09, 0xd38: 0xe3540019, 0x1154: 0x11a00005,
            0x121c: 0xe3a05ffa, 0x1248: 0xe3a0003c, 0x1384: 0x03a05005, 0x176c: 10800,
            0x177c: 87500, 0x178c: 108000, 0x1780: 0xf0f1, 0x1784: 0xf0f0})
        self.check("mod/desktop.mod#0", {
            0xee4: 0xf201, 0xf90: 0xe2805064, 0x11d0: 0xe3500032, 0x13ec: 0xe3a0001e,
            0x15f0: 0xf1f0, 0x15f4: 0xf0f1, 0x15f8: 0xf1f1, 0x18c8: 0x15905010})
        self.assertIn(b"fmfreq_area=1", self.files["app_config.fex"])

    def test_pe11_input(self):
        self.check("mod/desktop.mod#0", {0x2c34: 0xe3a01000, 0x2c38: 0xef001005, 0x2c48: 0xe3a01001,
                                         0x2c4c: 0xef001006, 0x2c98: 0x03a00001})

    def test_headlight_classifier(self):
        self.check("apps/app_root.axf#0", {0xbac0: 0xe3500023, 0xbac4: 0x9a000007, 0xbad0: 0xe350002d,
                                           0xbad4: 0x9a000005, 0xbae0: 0xe3500039, 0xbae4: 0x8a000001})

    def test_panel_keys(self):
        self.check("drv/key_ic.drv#0", {0x1290: 0xe35c0010, 0x1298: 0xe35c0011, 0x1378: 0xe5d20005})
        fex = self.files["app_config.fex"]
        for key in (b"panel_key=0", b"home_max =0", b"mode_max =0", b"next_max =0", b"prev_max =0"):
            self.assertIn(key, fex)

    def test_panel_profile(self):
        from struct import unpack_from
        conf = self.files["app_config.bin"]
        self.assertEqual(SPI.read_bytes()[0x27800:0x27800 + len(conf)], conf)
        found = {}
        for i in range(self.word(conf, 0)):
            sec, n, start = unpack_from("<32sII", conf, 16 + 40 * i)
            for j in range(n):
                key, at, kind = unpack_from("<32sII", conf, 4 * start + 40 * j)
                found[(sec.rstrip(b"\0"), key.rstrip(b"\0"))] = (4 * at, self.word(conf, 4 * at))
        self.assertEqual(found[(b"key_para", b"panel_key")], (0xBD0, 0))
        self.assertEqual(found[(b"KEY_para", b"SelMuteflag")], (0xCC4, 1))
        self.check("drv/key_ic.drv#0", {0x1968: 0xe28f1e15, 0x1974: 0xe59f2150, 0x1984: 0xef001807,
                                        0x1acc: 0xe0a04868, 0x19f8: 0xe0a03bc0, 0x1370: 0xe3530000,
                                        0x137c: 0xe79e0100})
        table = self.files["drv/key_ic.drv#1"]
        body = guide_body("panel_factory_key", "panel_idle")
        script = body + "".join(f"panel_factory_key {i:02X}\n" for i in range(32))
        got = subprocess.check_output(["sh", "-c", script], text=True).split()
        for i in range(32):
            key = self.word(table, 0xe0a03bc0 - 0xe0a02e10 + 4 * i)
            self.assertEqual(got[i], f"0x{key:x}" if key else "none")

    def test_factory_dac_gain(self):
        import hashlib
        audio = self.files["drv/audio.drv#0"]
        self.assertEqual(hashlib.sha256(audio).hexdigest(),
                         "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550")
        self.check("drv/audio.drv#0", {0x6d14: 0xe3800102, 0x6d20: 0xe3c00a3f, 0x6d24: 0xe5860000,
                                       0x818: 0xe35000ff, 0x828: 0xe3540011, 0x82c: 0x31a00104,
                                       0x834: 0x3a001d3d, 0x7d28: 0xe0410d20, 0x7d40: 0xe0030600,
                                       0x7d4c: 0xe5810000, 0x20a8: 0xe352003c, 0x20b4: 0xe3a000ff,
                                       0x20b8: 0xebfffc41})
        data = self.files["drv/audio.drv#1"]
        self.assertEqual([self.word(data, o) for o in (4, 0xc, 0x10)], [0, 30, 59])
        from audit_0104_reverse import callers
        self.assertEqual(callers(audio, 0x7d30), [0x834])


class Tuner(unittest.TestCase):
    exe = FM / "zcd-fm-tuner"

    def test_106_7_matches_factory_station(self):
        old = writes(run(FM / "zcd-fm", "phase2", "--gain", "3").stdout)
        new = writes(run(self.exe, "open", "--freq", "10670").stdout)
        self.assertTrue(old)
        diff = [(o, n) for o, n in zip(old, new) if o != n]
        self.assertTrue(diff)
        # Only the corrected stop-channel bits of 0x0a differ from phase2.
        for (r0, v0), (r1, v1) in diff:
            self.assertEqual((r0, r1, v0 & 0xcf), (0x0a, 0x0a, v1 & 0xcf))
            self.assertEqual(v0 ^ v1, 0x10)
        self.assertIn("tuner tuned freq=10670 readback=10670",
                      run(self.exe, "open", "--freq", "10670").stdout)

    def test_manual_tune_band(self):
        for f in (8750, 9550, 10800):
            r = run(self.exe, "tune", "--freq", str(f))
            self.assertIn(f"tuner tuned freq={f} readback={f}", r.stdout)
            self.assertIn("fm volume analog=3 digital=0", r.stdout)
        for f in ("8740", "10810", "9001", "106700"):
            self.assertEqual(run(self.exe, "tune", "--freq", f).returncode, 2)

    def test_image_rejection_only_at_107_1(self):
        self.assertIn((0x01, 0x40, 0x40), rmws(run(self.exe, "tune", "--freq", "10710").stdout))
        self.assertIn((0x01, 0x40, 0x00), rmws(run(self.exe, "tune", "--freq", "10720").stdout))

    def test_seek_setup(self):
        out = run(self.exe, "scan", "--model").stdout
        seq = rmws(out)
        start = seq.index((0x4a, 0x20, 0x20))
        want = [(0x49, 0x0f, 0x0a), (0x1b, 0x08, 0x08), (0x27, 0x30, 0x30), (0x1d, 0x40, 0x00),
                (0x38, 0x3f, 0x03), (0x39, 0xc0, 0x00), (0x3a, 0xc0, 0x40), (0x01, 0x3f, 0x22),
                (0x39, 0x3f, 0x08), (0x00, 0x03, 0x02)]
        i = seq.index(want[0], start)
        self.assertEqual(seq[i:i + len(want)], want)
        w = writes(out)
        ch = (8760 - 6000) // 5
        j = w.index((0x08, ch & 0xff))
        self.assertEqual(w[j:j + 3], [(0x08, ch & 0xff), (0x09, 960 & 0xff), (0x0a, 0x38)])

    def test_scan_and_seek_model(self):
        out = run(self.exe, "scan", "--model").stdout
        self.assertEqual(re.findall(r"tuner station freq=(\d+)", out), ["9550", "10670"])
        self.assertIn("tuner tuned freq=9550 readback=9550", out)
        self.assertIn("tuner scan done stations=0", run(self.exe, "scan").stdout)
        self.assertIn("tuner seek found freq=9550", run(self.exe, "seek-up", "--freq", "10670", "--model").stdout)
        self.assertIn("tuner seek found freq=10670", run(self.exe, "seek-down", "--freq", "9550", "--model").stdout)
        self.assertIn("tuner seek found none", run(self.exe, "seek-up", "--freq", "10000").stdout)

    def test_writes_stay_in_set(self):
        legacy = {r for r, _ in writes(run(FM / "zcd-fm", "phase2", "--gain", "3").stdout)}
        used = {r for mode in ("scan", "seek-up") for r, _ in writes(run(self.exe, mode, "--freq", "10000",
                                                                          "--model").stdout)}
        self.assertEqual(used - legacy, {0x27, 0x2f, 0x37, 0x38, 0x39, 0x3a})

    def test_consent_required(self):
        for env in ({}, {"ZCD_FM_EXECUTE": "1"}, {"ZCD_FM_TUNER_CONSENT": "1"}):
            r = run(self.exe, "scan", "--execute", env=env)
            self.assertEqual(r.returncode, 3)
            self.assertEqual(r.stdout, "")

    def test_legacy_helper_unchanged(self):
        self.assertEqual(run(FM / "zcd-fm", "tune", "--freq", "9550").returncode, 2)


class Inputs(unittest.TestCase):
    def test_pe11_input_only(self):
        reg = HERE / "zcd-reg"
        mock = {"ZCD_PE11_MOCK": "0x00047663"}
        r = run(reg, "pe11", "input", env=mock)
        self.assertIn("PE11 mux=0 pull=1 level=0 cfg=0x00040663", r.stdout)
        self.assertIn("host pe_pull=0x00400005", r.stdout)
        r = run(reg, "pe11", "restore", "7", "0", env={"ZCD_PE11_MOCK": "0x00040663"})
        self.assertIn("cfg=0x00047663", r.stdout)
        for mux in ("1", "2", "3", "4", "5", "6"):
            self.assertEqual(run(reg, "pe11", "restore", mux, "0", env=mock).returncode, 3)
        self.assertEqual(run(reg, "pe11", "input", env={"ZCD_PE11_MOCK": "0x00041663"}).returncode, 3)
        self.assertEqual(run(reg, "pe11", "input").returncode, 3)

    def test_headlights(self):
        guide = (HERE / "zcd-0103.sh").read_text()
        body = guide[guide.index("z_lights() {"):guide.index("z_gpio() {")]
        shell = subprocess.check_output(["sh", "-c", body + 'i=0\nwhile [ $i -lt 64 ]; do z_lights $i; i=$((i+1)); done'],
                                        text=True).split()
        for adc in range(64):
            want = adc <= 35 or 46 <= adc <= 57
            self.assertEqual(shell[adc], "on" if want else "off")
            self.assertEqual(run(HERE / "zcd-input-watch", "--factory-lights", str(adc)).stdout.strip(), str(int(want)))

    def test_camera_renderer(self):
        r = run(HERE / "zcd-cam-preview", "--host-test")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("renderer=row-batched matches=0104", r.stdout)

    def test_speaker_map(self):
        text = (ROOT / "overlay/etc/zcd-speaker-map.conf").read_text().splitlines()
        self.assertEqual([l for l in text if l.startswith("channel_")],
                         ["channel_80=fl", "channel_A0=fr", "channel_C0=rl", "channel_E0=rr"])

    def test_gain_stays_held(self):
        audio = (HERE / "zcd-audio-func.sh").read_text()
        self.assertIn("\n\tDAC_HOLD=20\n", audio)
        self.assertIn("\n\tHP_HOLD=20\n", audio)
        self.assertNotIn("ZCD_GAIN_EXPERIMENT=", (HERE / "zcd-0103.sh").read_text())
        self.assertEqual(re.findall(r"HP_HOLD=(\d+)", audio), ["20"])

    def test_gain_ladder_is_factory_derived(self):
        guide = (HERE / "zcd-0103.sh").read_text()
        steps = [int(x) for x in re.search(r"for _dvol in ([\d ]+); do", guide).group(1).split()]
        factory = {(r * 4) & 63 for r in range(17)}
        self.assertTrue(set(steps) <= factory)
        self.assertEqual(steps, sorted(steps, reverse=True))
        self.assertLess(steps[0], 43)
        rise = subprocess.check_output(["sh", "-c", guide_body("iso_rise", "f_daconfm") + "iso_rise 0"], text=True)
        self.assertEqual(rise, "49.88")

    def test_panel_signals(self):
        import tempfile
        rows = [
            "900 IN OBS adc_window start=0 t=900 time=x samples=51 min=38 max=40 last=39",
            "1000 MCU EV 5 t=1000 time=1970-01-01 00:00:01 cmd=0x10 len=6 data=00 00 00 00 00 03",
            "1100 MCU EV 6 t=1100 time=1970-01-01 00:00:01 cmd=0x11 len=6 data=00 00 00 00 00 03",
            "1200 MCU EV 7 t=1200 time=1970-01-01 00:00:01 cmd=0x13 key=0x00 flags=0x01 map=0x0000",
            "1300 IN EV 1 t=1300 time=00:00:01 KNOB dev=event2 code=8 value=1 adc=39",
            "1400 IN EV 2 t=1400 time=00:00:01 GPIO PF=0x00000010 changed=0x00000020",
            "1500 IN EV 3 t=1500 time=00:00:01 GPIO PE=0x00001200 changed=0x00000200",
            "1600 IN EV 4 t=1600 time=00:00:01 GPIO PE=0x00001800 changed=0x00000800",
            "1700 IN EV 5 t=1700 time=00:00:01 ADC data0=30 prev=39 factory_lights=1",
            "1800 IN EV 6 t=1800 time=00:00:01 KEY dev=event0 code=115 value=1 adc=30",
            "1900 IN OBS touch t=1900 time=00:00:01 down dev=event1 raw_x=100 raw_y=4100",
            "1950 UI screen_touch x=10 y=10",
        ]
        with tempfile.TemporaryDirectory() as tmp:
            (Path(tmp) / "pline").write_text("".join(r + "\n" for r in rows))
            out = subprocess.check_output(["sh", "-c", f"Z_TMP={tmp}\nZ_ALO=39\nZ_AHI=39\n" +
                                           guide_body("panel_signals", "panel_factory_key") +
                                           "panel_signals\npanel_range 39\n"], text=True).splitlines()
            self.assertEqual(out, ["mcu_10_type00_index03", "mcu_11_type00_index03", "gpio_PE11", "adc_low",
                                   "key_event0_115", "touch_0_8", "screen_touch", "30 40"])
        ordered = subprocess.check_output(["sh", "-c", guide_body("panel_sort", "panel_window") + "panel_sort"],
                                          input="300 c\n100 a\n200 b\n", text=True).split("\n")
        self.assertEqual(ordered[:3], ["100 a", "200 b", "300 c"])


if __name__ == "__main__":
    unittest.main()
