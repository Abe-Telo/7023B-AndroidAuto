"""Read-only audit of the factory reverse camera path and steering references."""
import argparse
import lzma
import re
from hashlib import sha256
from pathlib import Path
from struct import unpack_from

from audit_mcu_progress import APP, DESK, SPI, module, require, target, word


def lz(blob, size):
    opts = dict(id=lzma.FILTER_LZMA1, dict_size=word(blob, 1), lc=3, lp=0, pb=2)
    return lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[opts]).decompress(blob[5:], max_length=size)


def walk(fs, off, size, prefix=""):
    end = off + size
    while off < end:
        pos, length, orig, entry, flags, nlen, extra = unpack_from("<III4H", fs, off)
        if not entry:
            return
        path = prefix + fs[off + 20:off + 20 + nlen].decode("latin1")
        if flags & 1:
            yield from walk(fs, pos, length, path + "/")
        elif flags == 6:
            raw = fs[pos:pos + length]
            for k in range(extra // 32):
                start, clen, dsize = unpack_from("<3I", fs, off + entry - extra + 32 * k)
                if clen and dsize:
                    blob = raw[start:start + clen]
                    yield f"{path}#{k}", lz(blob, dsize) if blob[0] == 0x5d and clen != dsize else blob
        elif flags & 2:
            yield path, lz(fs[pos:pos + length], orig)
        else:
            yield path, fs[pos:pos + length]
        off += entry


def callers(buf, dest):
    return [pc for pc in range(0, len(buf) - 3, 4)
            if word(buf, pc) & 0x0e000000 == 0x0a000000 and word(buf, pc) >> 28 != 15 and target(buf, pc) == dest]


def config(spi):
    f = spi[0x607c:]
    out = {}
    for i in range(word(f, 0)):
        sec, n, start = unpack_from("<32sII", f, 16 + 40 * i)
        keys = out.setdefault(sec.rstrip(b"\0").decode("latin1"), {})
        for j in range(n):
            key, value, kind = unpack_from("<32sII", f, 4 * start + 40 * j)
            keys[key.rstrip(b"\0").decode("latin1")] = unpack_from(f"<{kind & 0xffff}I", f, 4 * value)
    return out


TERMS = ["trajectory", "guideline", "guide line", "parking line", "dynamic line", "rear view", "rearview",
         "steering angle", "steer_angle", "backcar", "carback", "track line", "trackline", "canbus", "can_bus",
         "radar", "倒车", "倒车轨迹", "动态轨迹", "方向盘转角", "辅助线", "倒车辅助线", "轨迹"]


def verify(spi):
    require(sha256(spi).hexdigest() == SPI, "wrong backup")
    a, _ = module(spi[0x24400:], 0x438, b"app_root.axf", APP)
    d, _ = module(spi[0x24400:], 0x1228, b"desktop.mod", DESK)
    for pc, text in ((0x40760, b"com_video_in_open tvd_channel=%d"), (0x407d8, b"com_video_in_open end"),
                     (0x407f0, b"com_video_in_close tvd_channel=%d"), (0x8a678, b"setting\\setting_steer.c"),
                     (0x8a6a0, b"setting_steer_send_kpad()"), (0x8b230, b"steer_com_key()"),
                     (0x43b9c, b"c:\\res\\nosignal.bmp"), (0x3434, b"Parking_det")):
        require(a[pc:].startswith(text), hex(pc))
    require(d[0x2cc0:].startswith(b"reverse_det\0key_ic_para\0") and word(d, 0x63c) == 0xe1f02c70, "reverse_det")
    require(callers(a, 0x40638) == [0xf45c, 0xf468, 0x97f2c, 0x97f38], "video open callers")
    require(callers(a, 0x40710) == [0xf560, 0xf56c, 0x97f90, 0x97f9c], "video close callers")
    require(callers(a, 0x94a4) == [0xc3e4, 0xcbfc], "reverse poll")
    require(callers(a, 0x98340) == [0x3dac, 0x95f4], "videoin create")
    require(word(a, 0x97ae8) == 0x32cb, "Reversing label")

    cfg = config(spi)
    pe11 = (5, 11, 0, 1, 1, 0xffffffff)
    require(cfg["key_ic_para"]["reverse_det"] == pe11, "reverse_det PE11")
    require(cfg["back_io"] == {"back_io_used": (1,), "back_io_data": (0,), "back_input_io": pe11}, "back_io")
    require(cfg["Parking_para"]["Parking_det"][:4] == (5, 10, 0, 1), "Parking_det")
    require(cfg["cvbs_para"] == {"mode": (0,), "channel": (1,), "index": (1,), "system": (0,),
                                 "enable_3d": (1,), "dir": (0,), "pic": (1,)}, "cvbs_para")
    require(not any(re.search(r"(^|_)can", s, re.I) for s in cfg), "CAN section")
    require(sorted(s for s in cfg if s.startswith("uart_para")) == ["uart_para", "uart_para0", "uart_para2"], "uarts")

    files = {}
    for base in (0x24400, 316432):
        fs = spi[base:]
        for path, data in walk(fs, word(fs, 8), word(fs, 12)):
            files[path] = data
    files["epos"] = lz(spi[169560:169560 + 144082], 394672)
    require(b"back_io_used" in files["epos"] and b"back_io_data" in files["epos"], "kernel reverse")
    vp = files["mod/video_play.mod#0"]
    for s in (b"\\drv\\tvd.drv", b"b:\\USER\\TVD", b"b:\\DISP\\DISPLAY", b"b:\\MP\\MIXER"):
        require(s in vp, s)
    lang = files["apps/lang.bin"]
    require(lang[0x2a308:].startswith(b"Reversing\0"), "lang")
    fex = files["app_config.fex"]
    require(b"pro_info =string:ZCD7106-6925C-V2.0" in fex and b"parking=1" in fex and b"ZCDParking=0" in fex, "fex")
    res = sorted(p for p in files if p.startswith("res/"))
    require(res == ["res/boot_ui/logo.avi", "res/fonts/font24.sft", "res/logo.bmp", "res/nosignal.bmp",
                    "res/sounds/chord.wav"], res)
    names = [n.decode() for n in re.findall(rb"([A-Z0-9_]+_BMP)\0", files["apps/theme.bin"])]
    require(len(set(names)) > 650, len(set(names)))
    require(not [n for n in names if re.search(r"GUIDE|TRAJ|REVERS|PARK|VIDEOIN|RADAR|ANGLE|TRACK", n)], "theme")

    for term in TERMS:
        for enc in ("utf-8", "utf-16-le", "gbk"):
            needle = term.encode(enc).lower()
            hits = [p for p, data in files.items() if needle in data.lower()]
            require(not hits, (term, enc, hits))
    print(f"REVERSE_0104_OK files={len(files)} themes={len(set(names))} guideline_terms=0")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("spi", type=Path)
    verify(parser.parse_args().spi.read_bytes())
