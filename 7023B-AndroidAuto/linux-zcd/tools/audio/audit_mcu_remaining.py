"""Remaining MCU/audio traces. Reads the SPI backup and saved 0102 logs only."""
import argparse
from collections import Counter
from hashlib import sha256
from pathlib import Path

from audit_factory_startup import module
from audit_normal_gain import settings_file
from audit_uart_inventory import SPI, UART, require, word


APP = "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b"
DESK = "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce"
INIT = "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536"
AUX = "4be5ea6fcd5a7f4f859fb3894e66dc1de9376ede73c0d47ce9ae2818b66904f3"
KEY = "d9b830883d15ce3993b9c0918558e5ddcbefe7217ca74975eefee5371de65268"


def s24(ins):
    off = ins & 0xFFFFFF
    return off - 0x1000000 if off & 0x800000 else off


def bl_target(buf, pc):
    ins = word(buf, pc)
    if ((ins >> 24) & 0xF) not in (0xA, 0xB):
        return None
    return pc + 8 + s24(ins) * 4


def firmware(spi):
    require(sha256(spi).hexdigest() == SPI, "wrong SPI")
    fs = spi[0x24400:]
    app, _ = module(fs, 0x438, b"app_root.axf", APP)
    desk, _ = module(fs, 0x1228, b"desktop.mod", DESK)
    init, _ = module(fs, 0x8E4, b"init.axf", INIT)
    uart, _ = module(spi[316432:572432], 0xA14, b"uart_com.drv", UART)
    aux, _ = module(fs, 0xA80, b"AuxDevice.drv", AUX)
    key, _ = module(spi[316432:572432], 0x468, b"key_ic.drv", KEY)

    app_sites = {
        0x0C274: 0x99, 0x0C288: 0x82, 0x0C2AC: 0x9B, 0x0C7A4: 0x82,
        0x0C7C0: 0xA4, 0x0F474: 0x96, 0x0F540: 0x97, 0x108E8: 0x92,
        0x112C8: 0x92, 0x808A8: 0x9E, 0x8598C: 0x9E, 0x86C68: 0x9C,
        0x86E20: 0x9C, 0x8B364: 0x9E, 0x8BC08: 0x9C, 0x8BDBC: 0x9C,
        0x8BE64: 0x9C, 0x93A94: 0x9A, 0x93CDC: 0x99,
    }
    for pc, cmd in app_sites.items():
        require(word(app, pc) == 0xE5902620, f"app slot 620 {pc:x}")
        require(word(app, pc + 4) in (0xE3A00000 + cmd, 0xE3A01000), f"app cmd {cmd:x}")
        if word(app, pc + 4) == 0xE3A01000:
            require(word(app, pc + 8) == 0xE3A00000 + cmd, f"app cmd after r1 {cmd:x}")
    require(len(app_sites) == 19, "app slot count")
    require(0xD0 not in app_sites.values() and 0xD2 not in app_sites.values(), "no app d0/d2")
    require(0xAA not in app_sites.values() and 0xB9 not in app_sites.values(), "no app aa/b9")

    require(word(init, 0x50C) == 0xE5942620 and word(init, 0x514) == 0xE3A00082, "init 82")
    require(word(init, 0x9D6C) == 0xE5972620 and word(init, 0x9D74) == 0xE3A0009A, "init 9a")
    require(word(init, 0x9D7C) == 0xE5972620 and word(init, 0x9D84) == 0xE3A00098, "init 98")
    require(word(init, 0xA4C0) == 0xE5972620 and word(init, 0xA4C8) == 0xE3A0009F, "init 9f")
    require(word(init, 0xAA14) == 0xE5942620 and word(init, 0xAA1C) == 0xE3A00098, "init 98b")

    desk_sends = []
    for pc in range(0, len(desk) - 3, 4):
        if bl_target(desk, pc) == 0xD00C:
            desk_sends.append(pc)
    require(desk_sends == [
        0x8988, 0x89A8, 0x89C8, 0x89E8, 0x8A08, 0x8A28, 0x8A48, 0x8A68,
        0x8A88, 0x8AA8, 0x8AC8, 0x8AE8, 0x8B08, 0x8B58, 0x8B98, 0x8BBC,
        0x8BDC, 0x8C10, 0xD978,
    ], "desktop D00C callers")
    require(word(desk, 0xD914) == 0xE3A00083 and word(desk, 0xD974) == 0xE3A00084, "mute helper")

    require(word(app, 0x94614) == 0xE5901600 and word(app, 0x94618) == 0xE3A00049, "media 49")
    require(word(app, 0x94624) == 0xE5901628 and word(app, 0x94628) == 0xE3A00001, "media on")
    require(word(app, 0x12380) == 0xE5901628 and word(app, 0x12384) == 0xE3A00001, "bt on")
    require(word(app, 0x12390) == 0xE5901600 and word(app, 0x12394) == 0xE3A00050, "bt 50")
    require(word(desk, 0x837C) == 0xE3A01001, "first-open ioctl 1")
    require(word(desk, 0x8454) == 0xE3A01004 and word(desk, 0x83E0) == 0xE3A01009, "ioctl 4 then 9")
    require(word(aux, 0x124) == 0x908FF101, "aux jump")
    require(bl_target(aux, 0x130) == 0x16C and bl_target(aux, 0x13C) == 0x17C, "ioctl 1/4 stubs")
    require(bl_target(aux, 0x150) == 0x22C and bl_target(aux, 0x12C) == 0x24C, "ioctl 9 and fail")
    require(word(aux, 0x04) == 0xEB0003C5 and word(aux, 0x14) == 0xEB000279, "first-open and source bodies")
    require(word(aux, 0x64) == 0xEB000366, "ioctl 9 body")
    require(word(aux, 0xE04) == 0xE3520000 and word(aux, 0xE08) == 0x03811044, "flag 0 or 44")
    require(word(aux, 0xE0C) == 0x13811040, "flag nonzero or 40")

    require(word(desk, 0x608) == 0xE1F08504 and word(desk, 0x8524) == 0xE3A01006, "input ioctl 6")
    require(word(desk, 0x60C) == 0xE1F08550 and word(desk, 0x8570) == 0xE3A01007, "bass ioctl 7")
    require(word(desk, 0x610) == 0xE1F0859C and word(desk, 0x85BC) == 0xE3A01008, "treble ioctl 8")
    require(word(desk, 0x614) == 0xE1F085E8 and word(desk, 0x8608) == 0xE3A0100E, "fade ioctl 14")
    require(word(desk, 0x618) == 0xE1F08634 and word(desk, 0x8654) == 0xE3A0100F, "fade ioctl 15")
    require(word(desk, 0x61C) == 0xE1F083AC, "loudness slot")
    require(word(app, 0x3DF8) == 0xE5901608 and word(app, 0x3E1C) == 0xE590160C, "restore tone")
    require(word(app, 0x3E3C) == 0xE5901610 and word(app, 0x93D84) == 0xE5901608, "standby tone")
    require(word(app, 0x4684) == 0xE590161C and word(app, 0x6E464) == 0xE590161C, "loudness callers")
    require(word(app, 0x6E424) == 0xE3A00001 and word(app, 0x6E438) == 0xE3A00000, "loudness 0/1")

    require(b"setting_eq.c" not in app, "no setting_eq")
    require(b"setting_steer.c" in app, "steer file")
    require(b"app_setting.c" in app and b"setting_radio.c" in app, "setting files")
    require(b"kpad_tbl()" in app and b"__save_and_send_kpad_tbl()" in app, "kpad save")
    require(word(app, 0x8B34C) == 0xE3540009 and word(app, 0x8B368) == 0xE3A0009E, "nine kpad then 9E")
    require(word(app, 0x86C58) == 0xE3A00000 and word(app, 0x86E10) == 0xE3A00001, "9C 0/1")

    require(app[0xAEE08:0xAEE20] == b"Title\x00\x00\x00Artist\x00\x00Album\x00\x00\x00", "id3 labels")
    require(word(app, 0xAEBB4) == 0xE28F1F93, "id3 title walker")
    require(desk[0x1C4DC:0x1C4E1] == b"Title", "desktop title string")
    require(word(uart, 0x1AF8) == 0xE2850050 and word(uart, 0x1B3C) == 0xE2850F46, "rx30/31 buffers")
    require(word(uart, 0x12F8) == 0xE2850E1E, "rx32 buffer")
    require(word(uart, 0x3C) == 0xE3510011 and word(uart, 0x98) == 0xEA000087, "ioctl 17 stub")
    require(word(uart, 0x2944) == 0xE3A000B9, "b9 builder")
    require(word(app, 0x4C138) == 0xE3A010AA and word(desk, 0x3020) == 0xE3A010B9, "printf leftovers")
    require(word(app, 0x3B66C) == 0xE3A010A9 and word(app, 0x4C33C) == 0xE3A010D2, "a9/d2 leftovers")
    require(word(app, 0x64878) == 0xE3A000D0 and word(app, 0x90DE8) == 0xE3A000AA, "d0/aa stores")
    require(word(app, 0x77768) == 0xE3A01094 and word(app, 0x77770) == 0xEF00020C, "94 is svc")
    require(word(key, 0x1EC) == 0xE3A01002, "key ioctl 2")

    flags = [settings_file(spi, base)[0x2474 + 4] for base in (0x7E0000, 0x7F0000)]
    require(flags == [0, 0], "saved loudness flag")
    print("MCU_REMAINING_FIRMWARE_OK")
    return app, desk, uart


def logs(saved):
    run, = saved.glob("ZCD7106-*-0102")
    audio = (run / "audio-commands.log").read_text(errors="replace")
    menu = (run / "menu.log").read_text(errors="replace")
    require("cmd 0x49" in audio and "cmd 0x4D" not in audio and "cmd 0x4d" not in audio, "linux 49 no 4d")
    require("cmd 0x50" in menu and "cmd 0x54" in menu, "bt 50/54")
    require("cmd 0x4D" not in menu and "cmd 0x4d" not in menu, "0102 menu no 4d")
    data = next(saved.glob("ZCD7106-*-0102/mcu-svc-rx.bin")).read_bytes()
    require(sha256(data).hexdigest() ==
            "08e280367b900f7bb1ae814bf57728b3b6db302334ecce481cdabf0ff89f8951", "0102 rx")
    first = Counter()
    second = Counter()
    paired = Counter()
    i = n = 0
    while i < len(data):
        if data[i:i + 2] == b"\x55\xaa" and i + 5 <= len(data):
            end = i + 5 + data[i + 2]
            if end <= len(data) and sum(data[i + 2:end]) % 256 == 0:
                if data[i + 3] == 0x13 and data[i + 2] >= 5:
                    n += 1
                    first[data[i + 4]] += 1
                    second[data[i + 5]] += 1
                    paired[(data[i + 7], data[i + 8])] += 1
                i = end
                continue
        i += 1
    require(n == 2931 and first == Counter({0: 2931}), "rx13 first")
    require(second[0] == 980 and second[1] == 1951, "rx13 second")
    require(paired == Counter({(0, 0): 2931}), "rx13 paired zero")
    print("MCU_REMAINING_LOGS_OK")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("spi", type=Path)
    parser.add_argument("saved", type=Path)
    args = parser.parse_args()
    firmware(args.spi.read_bytes())
    logs(args.saved)
    print("MCU_REMAINING_OK")


if __name__ == "__main__":
    main()
