"""Read-only audit of the factory logo menu, configuration and hidden options.

Checks the SPI backup only. The logo password value is deliberately not
recorded here; the audit confirms the location of the check.
"""
import argparse
import re
from hashlib import sha256
from pathlib import Path
from struct import unpack_from

from audit_0104_reverse import callers, config, lz, walk
from audit_mcu_progress import APP, DESK, INIT, KEY, SPI, require, target, word
from extract_toyota_splash import decode_bgd

PANEL_TABLES = (0x3bc0, 0x3940, 0x39c0, 0x3d40, 0x3dc0, 0x3e40, 0x3a40, 0x3b40, 0x3c40, 0x3ac0, 0x3ec0,
                0x3f40, 0x4564, 0x3fc0, 0x4040, 0x41c0, 0x42c0, 0x4240, 0x40c0, 0x3cc0, 0x45e4, 0x4664,
                0x46e4, 0x4764, 0x47e4, 0x4140)


def pins(buf, table):
    for pc, want in table.items():
        require(word(buf, pc) == want, hex(pc))


def literal(buf, pc):
    ins = word(buf, pc)
    if ins & 0x0f7f0000 != 0x051f0000:
        return None
    o = pc + 8 + (ins & 0xfff if ins & 0x800000 else -(ins & 0xfff))
    return word(buf, o) if 0 <= o <= len(buf) - 4 else None


def app_config(conf):
    out = {}
    for i in range(word(conf, 0)):
        sec, n, start = unpack_from("<32sII", conf, 16 + 40 * i)
        sec = sec.rstrip(b"\0").decode("latin1")
        keys = out.setdefault(sec, {})
        for j in range(n):
            key, at, kind = unpack_from("<32sII", conf, 4 * start + 40 * j)
            key = key.rstrip(b"\0").decode("latin1")
            count = kind & 0xffff
            if kind >> 16 == 2:
                val = conf[4 * at:4 * (at + count)].rstrip(b"\0").decode("latin1")
            else:
                val = word(conf, 4 * at)
            keys[key] = val
    return out


def fex_config(text):
    out, sec = {}, None
    for raw in text.splitlines():
        line = raw.strip()
        if not line or line.startswith(";"):
            continue
        m = re.match(r"\[([^\]]+)\]", line)
        if m:
            sec = out.setdefault(m.group(1), {})
            continue
        key, _, val = line.partition("=")
        val = val.strip()
        sec[key.strip()] = val[7:].strip() if val.startswith("string:") else int(val)
    return out


def verify(spi):
    require(sha256(spi).hexdigest() == SPI, "wrong backup")
    files = {}
    for base in (0x24400, 316432):
        fs = spi[base:]
        for path, data in walk(fs, word(fs, 8), word(fs, 12)):
            files[path] = data
    a, i, d = files["apps/app_root.axf#0"], files["apps/init.axf#0"], files["mod/desktop.mod#0"]
    k, kd = files["drv/key_ic.drv#0"], files["drv/key_ic.drv#1"]
    for buf, want in ((a, APP), (i, INIT), (d, DESK), (k, KEY)):
        require(sha256(buf).hexdigest() == want, want)
    epos = lz(spi[169560:169560 + 144082], 394672)
    code = b"".join(v for p, v in files.items() if "#0" in p) + epos

    # Text and compiled application configuration.
    conf = files["app_config.bin"]
    require(spi[0x27800:0x27800 + len(conf)] == conf, "app_config.bin location")
    cfg = app_config(conf)
    text = fex_config(files["app_config.fex"].decode("gbk", "replace"))
    plain = {s: {kk: vv for kk, vv in v.items() if kk and not kk.startswith(";")} for s, v in cfg.items()}
    require(plain == text, "text and compiled configuration differ")
    require(cfg["logo_para"] == {"logo_cnt": 1, "logo_type": 0}, "logo_para")
    require(word(spi, 0x283C8) == 1 and word(spi, 0x283CC) == 0, "logo offsets")
    require(cfg["key_para"] == {"panel_key": 0} and cfg["ir_para"] == {"ir_type": 1}, "keys")
    sp = cfg["system_para"]
    require(sp["volume"] == 20 and sp["bt_volume"] == 25 and sp["parking"] == 1, "system_para")
    require(cfg["Parking_para"] == {"ZCDParking": 0} and cfg["start_para"] == {"start_id": 0}, "parking/start")
    require(cfg["audio_para"] == {"audio_id": 0} and cfg["KEY_para"] == {"SelMuteflag": 1}, "audio/KEY")

    # Compiled keys that no module names.
    unused = sorted(kk for v in plain.values() for kk in v if kk.encode() + b"\0" not in code)
    require(unused == ["PowerOffLogo", "output_format"], unused)

    # Background resources.
    bgds = sorted(int(m.group(1)) for p in files if (m := re.fullmatch(r"apps/bg_default(\d+)\.bgd", p)))
    require(bgds == [0, 1, 2] + list(range(4, 25)) + [26, 27, 28, 29], bgds)
    y, u, v = decode_bgd(files["apps/bg_default6.bgd"])
    require((min(y), max(y), min(u), max(u), min(v), max(v)) == (16, 235, 127, 131, 127, 129), "Toyota range")

    # Logo menu.
    pins(a, {0x83aa0: 0xef001807, 0x83a2c: 0xe2800001, 0x83b68: 0xe1500001, 0x83b78: 0xe3500000,
             0x83b84: 0xe586007c, 0x83b9c: 0xe5860080, 0x83e9c: 0xe3740001, 0x83eb8: 0xe2800001,
             0x83ebc: 0xe1540000, 0x83edc: 0xe1540000, 0x83f28: 0xe589400c, 0x846cc: 0xe2800001})
    for pc in (0x83a24, 0x83a94, 0x83b5c, 0x83eb0, 0x83ed4, 0x846c4):
        require(literal(a, pc) == 0xd2050, hex(pc))
    require(target(a, 0x847c0) == 0x83a40 and target(a, 0x83e94) == 0x839bc and target(a, 0x83ee8) == 0x83b00,
            "logo calls")
    require(callers(a, 0x84a88) == [0x7f1f4], "logo window creator")
    pins(a, {0x82f70: 0xe595007c, 0x82f7c: 0x1a000007, 0x82f88: 0xe3a0100c})
    require(word(a, 0x82f74) & 0xfffff000 == 0xe240c000 and word(a, 0x82f78) & 0xfffff000 == 0xe25cc000,
            "password check location")

    # Startup logo display.
    pins(a, {0x942a4: 0xef001807, 0x945e4: 0xe3500000, 0x945e8: 0x0a000013, 0x945fc: 0xe2820003,
             0x9466c: 0xe3a00001, 0x9468c: 0xe3a00001, 0x9469c: 0xe2820003, 0x946a4: 0xe5921034,
             0x94844: 0xe3a000c8, 0x9484c: 0xe5960014})
    require(literal(a, 0x94298) == 0xd261c and word(i, 0x34) == 0xe1701050, "logo display path")
    pins(i, {0x9b0: 0xe3a00001, 0x9bc: 0x15900000, 0xa04: 0xe3a03000})
    require(target(i, 0x9dc) == 0x9a4 and i[0xc10:0xc2f] == b"d:\\apps\\\0\0\0\0%sbg_default%d.bgd\0", "background lookup")
    pins(d, {0xc2a4: 0xe3a06000, 0xc358: 0xe584607c, 0xc35c: 0xe5846080})
    regs = [m.start() for m in re.finditer(b"REG1", spi)]
    require(len(regs) == 6, regs)
    for r in regs:
        base = r + 4 + 0x2c
        require(word(spi, base + 0x7c) == 0 and word(spi, base + 0x80) == 1, hex(r))

    # Configuration files are read from the internal drive.
    for p, data in files.items():
        for m in re.finditer(rb"([A-Za-z]):\\app_config\.bin", data):
            require(m.group(1) == b"d", (p, m.group()))

    # The steering page does not touch the logo fields.
    for pc in range(0x8a400, 0x8c200, 4):
        ins = word(a, pc)
        require(not (ins & 0x0fe00fff in (0x05800000 | 0x7c, 0x05800000 | 0x80, 0x05900000 | 0x7c,
                                          0x05900000 | 0x80) and (ins >> 16) & 15 not in (13, 15)), hex(pc))

    # Panel key profiles.
    pins(k, {0x1370: 0xe3530000, 0x1384: 0xe3530001, 0x19f8: 0xe0a03bc0, 0x1a10: 0xe0a03940,
             0x434: 0x83a00037, 0x1bd4: 0x83a00036})
    tables = [unpack_from("<32I", kd, t - 0x2e10) for t in PANEL_TABLES]
    require(all(t[31] == 0x22a for t in tables) and tables[15] == tables[18], "panel tables")
    require(tables[0][:5] == (0x223, 0x22f, 0x212, 0x215, 0x216), "profile 0")
    for key, gui in ((0x20c, 6), (0x20d, 7), (0x212, 0x24), (0x215, 0x27), (0x216, 0x28), (0x223, 0x2c),
                     (0x224, 0x2e), (0x22f, 0x2d), (0x26d, 0x5d)):
        require(word(d, target(d, 0xdd44 + 4 * (key - 0x200))) == 0xe3a00000 | gui, hex(key))
    require(literal(a, 0x9d10) == 0x2001 and literal(i, 0x9fbc) == 0x2001 and literal(i, 0x81bc) == 0xe171252c and
            word(i, 0x9f94) == 0xe599002c, "HOME message")
    sysc = config(spi)
    kic = sysc["key_ic_para"]
    require([kic[n][:2] for n in ("KNOB_RIGHT_IO", "KNOB_LEFT_IO", "DIRECT_KNOB_RIGHT_IO", "DIRECT_KNOB_LEFT_IO",
                                  "reverse_det")] == [(6, 4), (6, 5), (5, 10), (5, 9), (5, 11)], "key_ic_para")

    # Hidden or unavailable applications and options.
    require(not callers(a, 0xec78) and not callers(a, 0xdfc8) and not callers(a, 0xbdb4), "uncalled applications")
    home = unpack_from("<10I", a, 0xc50c4)
    require(home == (0x40c, 0x3ed, 0x3eb, 0x3ec, 0x3ee, 0x3f1, 0x3ef, 0x3f7, 0x3fb, 0x3f5), "home list")
    for absent in (b"kernel_cvbs_para", b"kernel_logo_para", b"audio_type", b"auto_test_para", b"dsa_para",
                   b"csi0_para", b"tvout_para", b"nosignal_pic", b"boot_extend"):
        require(absent.decode() in sysc and absent + b"\0" not in code, absent)
    for missing in ("aux_para", "tvd_para", "usb_ios_charge", "bt_para", "monitor_para"):
        require(missing not in sysc and missing.encode() in code, missing)
    require("hp_driver_need" not in sysc["audio_para"] and sysc["audio_para"] == {"method": (1,)}, "audio_para")
    require(b"lcddlk" in d and "lcdclk" in sysc["lcd0_para"], "lcdclk")
    require(b"pw_off\0" in i and "pw_off_time" in sysc["matrixkey_para"], "matrixkey")
    require(sysc["twi1_para"]["twi1_used"] == (0,) and sysc["twi2_para"]["twi2_used"] == (0,), "twi")
    usb = files["drv/usb_host0.drv#0"]
    require(b"usb_adr_apk_name" in usb and b"com.mirror.hsn" in usb and b"usb_ios_charge" in usb, "phone link")
    require(not re.search(rb"(?i)android ?auto|carplay|accessory", usb), "Android Auto string")
    require(b"functions\\bluetooth\\dsk_bluetooth.c" in d and b"b:\\USER\\UART_COM" in d, "Bluetooth")
    fw = files["drv/uart_com.drv#0"] + a
    require(b"f:\\hsn_6925.bfu" in fw and b"f:\\hsn_6905.bfu" in fw and b"f:\\ePDKv100.img" in fw, "update files")
    require(b"f:\\FactoryTest\\FactoryTest.obj" in epos, "factory test")

    require(not [s for s in list(sysc) + list(cfg) if re.search(r"can|vehicle|car_|toyota|steer", s, re.I)],
            "vehicle section")
    print(f"FACTORY_CONFIG_OK app_keys={sum(len(v) for v in plain.values())} unused={len(unused)} "
          f"backgrounds={len(bgds)} panel_profiles={len(tables)} sys_sections={len(sysc)}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("spi", type=Path)
    verify(parser.parse_args().spi.read_bytes())
