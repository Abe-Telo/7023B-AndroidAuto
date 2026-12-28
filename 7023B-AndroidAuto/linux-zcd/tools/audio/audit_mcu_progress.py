"""Independent MCU progress audit. Reads the SPI backup and saved logs only."""
import argparse
from collections import Counter
from hashlib import sha256
from pathlib import Path

from audit_factory_startup import module
from audit_uart_inventory import SPI, UART, EXPECTED, counts, require, word


APP = "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b"
DESK = "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce"
INIT = "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536"
KEY = "d9b830883d15ce3993b9c0918558e5ddcbefe7217ca74975eefee5371de65268"


def s24(ins):
    off = ins & 0xFFFFFF
    return off - 0x1000000 if off & 0x800000 else off


def target(buf, pc):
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
    key, _ = module(spi[316432:572432], 0x468, b"key_ic.drv", KEY)
    theme = spi[0x277F54:0x277F54 + 1311536]
    lang = spi[0x221E14:0x221E14 + 352576]
    names = {int.from_bytes(theme[i - 2:i], "little"): theme[i:i + 52].split(b"\0")[0]
             for i in range(0x54, 0x54 + 707 * 64, 64)}
    labels = {word(lang, i) >> 16: lang[word(lang, i + 4):][:64].split(b"\0")[0]
              for i in range(0x6094, 0x61A8, 12)}

    slots = {
        0x684: (0x8974, 0x8984, 0x87),
        0x688: (0x8994, 0x89A4, 0x85),
        0x68C: (0x89B4, 0x89C4, 0x86),
        0x690: (0x89F4, 0x8A04, 0x8D),
        0x694: (0x8A14, 0x8A24, 0x8C),
        0x698: (0x89D4, 0x89E4, 0x8F),
        0x69C: (0x8A34, 0x8A44, 0x93),
        0x6A0: (0x8A54, 0x8A64, 0x93),
        0x6A4: (0x8A74, 0x8A84, 0x90),
        0x6A8: (0x8A94, 0x8AA4, 0x92),
        0x6C4: (0x8BA8, 0x8BB8, 0x8B),
        0x6C8: (0x8BC8, 0x8BD8, 0x8A),
        0x6D0: (0x8BFC, 0x8C0C, 0x95),
    }
    for slot, (fn, cmd_pc, cmd) in slots.items():
        require(word(desk, slot) == 0xE1F00000 + fn, f"slot {slot:x}")
        require(word(desk, cmd_pc) == 0x13A00000 + cmd, f"cmd {cmd:x}")
        send = word(desk, cmd_pc + 4)
        dest = cmd_pc + 4 + 8 + s24(send) * 4
        require(((send >> 24) & 0xF) in (0xA, 0xB) and dest == 0xD00C, f"send {cmd:x}")
    require(word(desk, 0x6CC) == 0xE1F08BE8, "slot 6cc is not 95")
    require(word(desk, 0x8BE8) != 0x13A00095, "6cc getter")
    require(word(desk, 0x6BC) == 0xE1F08B28 and word(desk, 0x8B54) == 0xE3A00088, "88a")
    require(word(desk, 0x6C0) == 0xE1F08B68 and word(desk, 0x8B94) == 0xE3A00088, "88b")

    art = word(app, 0x10E48)
    text = word(app, 0x10E58)
    require(names[word(app, art + 4 * 43)] == b"BT_MUSIC_PREV_BMP", "prev art")
    require(names[word(app, art + 4 * 45)] == b"BT_MUSIC_PLAY_PAUSE_BMP", "play art")
    require(names[word(app, art + 4 * 47)] == b"BT_MUSIC_NEXT_BMP", "next art")
    require(names[word(app, art + 4 * 50)] == b"BT_CALL_IN_ANSWER_BMP", "in answer")
    require(names[word(app, art + 4 * 52)] == b"BT_CALL_IN_HANGUP_BMP", "in hangup")
    require(names[word(app, art + 4 * 56)] == b"BT_CALL_1_BMP", "digit 1")
    require(names[word(app, art + 4 * 74)] == b"BT_CALL_0_BMP", "digit 0")
    require(labels[word(app, text + 4 * 0)] == b"Get book", "get book")
    require(labels[word(app, text + 4 * 3)] == b"Get record", "get record")
    for i, label in enumerate(("No Connection", "Sleep", "Connection", "Play",
                               "Call In", "Call Out", "Speaking", "NO.",
                               "Mute", "Mute Off")):
        require(labels[word(app, word(app, 0x15828) + 4 * i)] == label.encode(), label)

    require(word(app, 0x179EC) == 0xE3A0102B and target(app, 0x179F4) == 0x100F8, "prev draw")
    require(word(app, 0x179FC) == 0xE59106C4, "prev slot")
    require(word(app, 0x17A68) == 0xE3A0102F and word(app, 0x17A78) == 0xE59106C8, "next")
    require(word(app, 0x17AFC) == 0xE3A0102D, "play draw")
    require(word(app, 0x16108) == 0xE3A0101C and target(app, 0x16118) == 0x127C0, "dial")
    require(word(app, 0x127F4) == 0xE5910698 and word(app, 0x12804) == 0xE5901690, "dial slots")
    require(word(app, 0x12864) == 0xE5901694, "keypad slot")
    require(word(app, 0x16464) == 0xE59F04C4 and word(app, 0x1646C) == 0xE3500007, "panel 7")
    require(word(app, 0x16930) == 0x000C9F54, "panel id global")
    require(word(app, 0x164B4) == 0xE3A00031 and target(app, 0x164F4) == 0x1283C, "digit send")
    require(word(app, 0x16FF4) == 0xE3A00023 and target(app, 0x17034) == 0x1283C, "hash send")

    require(word(app, 0x124A4) == 0xE591067C, "ioctl 8")
    require(word(app, 0x124B0) == 0xE3540004 and target(app, 0x124B8) == 0x12340, "call branch")
    require(word(app, 0x124D8) == 0xE3540005 and word(app, 0x124E0) == 0xE3A00003, "play map")
    require(word(app, 0x124F0) == 0xE3540003 and word(app, 0x124F8) == 0xE3A00002, "conn map")
    require(word(app, 0x1239C) == 0xE3550002, "incoming second byte")
    require(word(app, 0x12400) == 0xE3A00007 and word(app, 0x12410) == 0xE3A00004, "no number")
    require(word(app, 0x12420) == 0xE3550003 and word(app, 0x12428) == 0xE3A00005, "call out")
    require(word(app, 0x12438) == 0xE3550004 and word(app, 0x12440) == 0xE3A00006, "speaking")
    require(word(app, 0x12C80) == 0x000C9F50, "local status global")

    require(word(app, 0x10D50) == 0xE3500000 and target(app, 0x10D90) == 0x1047C, "type 0")
    require(word(app, 0x10D58) == 0xE3500002 and word(app, 0x10E68) == 0x000C9F70, "type 2")
    require(word(app, 0x10E6C) == 0x000C9F74 and word(app, 0x10E70) == 0x000C9F78, "type 3/4")
    require(word(app, 0x17FEC) == 0x000C9F70 and word(app, 0x17FF0) == 0x000C9F74, "tabs")
    require(word(app, 0x17FF4) == 0x000C9F78, "missed tab")
    require(labels[word(app, text + 4 * 6)] == b"Dialed", "dialed")
    require(labels[word(app, text + 4 * 7)] == b"Received", "received")
    require(labels[word(app, text + 4 * 8)] == b"Missed", "missed")

    require(word(uart, 0x1670) == 0xE5D60002 and word(uart, 0x1680) == 0xE3A00094, "tx 94")
    require(word(app, 0xBC2C) == 0xE59016D0 and app[0xBD68:0xBD70] == b"CAR-KIT\0", "95 name")
    require(word(app, 0xC2B0) == 0xE3A0009B and app[0xC5B4:0xC5B6] == b"\x0b\x01", "9B")
    require(word(app, 0xC7C4) == 0xE3A000A4, "A4")
    require(word(app, 0x90018) == 0xE20830FF, "version display")
    require(word(app, 0x808AC) == 0xE3A0009E and word(app, 0x8B368) == 0xE3A0009E, "9E")
    require(word(app, 0x86C6C) == 0xE3A0009C and word(app, 0x86C64) == 0xE1A0100D, "9C")
    require(b"setting\\setting_steer.c" in app and b"setting_steer_send_kpad()" in app, "steer")
    require(word(app, 0x12E64) == 0xE3A00FA9, "rotated A9 is not UART")
    require(word(app, 0x38CBC) == 0xE3A00FD2, "rotated D2 is not UART")
    require(word(uart, 0x2944) == 0xE3A000B9, "B9 builder")
    require(uart[0x2B8C:].startswith(b"eq gain err@%d"), "eq label")
    require(word(init, 0x4B0) == 0xEB00007D and word(init, 0x514) == 0xE3A00082, "init 82")
    require(word(app, 0x94618) == 0xE3A00049 and word(app, 0x94614) == 0xE5901600, "media 49")
    require(word(desk, 0x8454) == 0xE3A01004 and word(desk, 0x83E0) == 0xE3A01009, "ioctl 4 then 9")
    require(word(app, 0x12394) == 0xE3A00050, "bt source 50")
    require(app[0xAEE08:0xAEE20] == b"Title\x00\x00\x00Artist\x00\x00Album\x00\x00\x00", "id3 labels")
    require(word(uart, 0x1AF0) == 0xE5DA6002, "rx30 uses envelope length")
    require(b"steer.c" in app, "steer.c")
    require(word(key, 0x1EC) == 0xE3A01002, "key ioctl 2")
    print("MCU_FIRMWARE_OK")
    return app, desk, uart


def replay(saved):
    total = skipped_total = 0
    pairs_0102 = Counter()
    for rev, expected in EXPECTED.items():
        found, = saved.glob(f"ZCD7106-*-{rev}/mcu-svc-rx.bin")
        data = found.read_bytes()
        seen, skipped = counts(data)
        frames = sum(seen.values())
        require(frames == expected and skipped == 0, f"{rev} replay")
        require(seen[0x16] == 0 and seen[0x17] == 0 and seen[0x1B] == 0, f"{rev} unseen")
        require(seen[0x40] == 0 and seen[0x41] == 0 and seen[0x42] == 0, f"{rev} 40s")
        require(seen[0x50] == 0, f"{rev} 50")
        total += frames
        skipped_total += skipped
        if rev == "0102":
            require(sha256(data).hexdigest() ==
                    "08e280367b900f7bb1ae814bf57728b3b6db302334ecce481cdabf0ff89f8951",
                    "0102 hash")
            i = 0
            while i < len(data):
                if data[i:i + 2] == b"\x55\xaa" and i + 5 <= len(data):
                    end = i + 5 + data[i + 2]
                    if end <= len(data) and sum(data[i + 2:end]) % 256 == 0:
                        if data[i + 3] == 0x14 and data[i + 2] >= 2:
                            pairs_0102[(data[i + 4], data[i + 5])] += 1
                        i = end
                        continue
                i += 1
            require(pairs_0102[(0x05, 0x05)] == 120, "0102 play")
            require(pairs_0102[(0x03, 0x05)] == 13, "0102 connection")
            require(pairs_0102[(0x04, 0x03)] == 44, "0102 call out")
            require(pairs_0102[(0x04, 0x04)] == 47, "0102 speaking")
            require(sum(pairs_0102.values()) == 224, "0102 rx14")
            history = found.with_name("mcu-tx-history.txt").read_text().splitlines()
            tx = Counter(line.split()[0] for line in history)
            require(tx["0x83"] == 11 and tx["0x84"] == 3, "tx counts")
            require(all(cmd in ("0x83", "0x84") for cmd in tx), "allowlist")
    require(total == 23265 and skipped_total == 0, "totals")
    print("MCU_REPLAY_OK", total)


def audio(saved):
    run, = saved.glob("ZCD7106-*-0102")
    answers = (run / "bluetooth-speaker-answers.txt").read_text()
    require("factory notheard" in answers and "raw notheard" in answers, "restore silent")
    require("factory-mcu heard" in answers, "heard baseline")
    menu = (run / "menu.log").read_text(errors="replace")
    require("BT SPEAKER ANSWER stage=factory-mcu result=heard" in menu, "menu heard")
    require("i2c 0x44 cmd 0x50" in menu and "i2c 0x44 cmd 0x54" in menu, "bt source")
    require("Headphone Playback Switch=Off, Off" in menu, "bt dac off")
    audio_log = (run / "audio-commands.log").read_text(errors="replace")
    require("source 0x49" in audio_log, "linux source")
    require("cmd 0x4D" not in audio_log and "cmd 0x4d" not in audio_log, "no 4d")
    require("accepted=96000" in (run / "menu.log").read_text(errors="replace")
            or "accepted=96000" in audio_log, "frames")
    require("drain=OK" in menu, "drain")
    require("PE2" in menu and "data=0" in menu, "pe2 observe")
    print("MCU_AUDIO_COMPARE_OK")


def check_csv(path):
    rows = path.read_text(encoding="utf-8").splitlines()
    require(rows[0].startswith('"Direction"'), "csv header")
    body = [line for line in rows[1:] if line.strip()]
    tx = [line for line in body if line.startswith('"TX"')]
    rx = [line for line in body if line.startswith('"RX"')]
    require(len(tx) == 38 and len(rx) == 26, f"csv counts {len(tx)} {len(rx)}")
    require(any('"0x9C"' in line for line in tx) and any('"0x9E"' in line for line in tx),
            "steer commands")
    require(any('"0x8A"' in line and "Next" in line for line in tx), "8A next")
    require(any('"0x8B"' in line and "Previous" in line for line in tx), "8B previous")
    print("MCU_CSV_OK", len(body))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("spi", type=Path)
    parser.add_argument("saved", type=Path)
    parser.add_argument("--csv", type=Path)
    args = parser.parse_args()
    firmware(args.spi.read_bytes())
    replay(args.saved)
    audio(args.saved)
    csv = args.csv or Path(__file__).resolve().parents[2] / "docs/MCU_UART_V733.csv"
    check_csv(csv)
    print("MCU_PROGRESS_OK")


if __name__ == "__main__":
    main()
