"""Hash-pinned factory-versus-Linux playback-enable audit. No device I/O or transmit."""
import argparse
from collections import Counter
from pathlib import Path
import re

from audit_factory_audio import check, verified, word
from audit_mute_enable import load_images, mov_r0
from audit_standby import sequence
from audit_uart_variants import identify


UART_HASH = "41130dfd8a4cb8b485d21608c72c8f3ec4175b392564c47366c11994988fa79b"
V733_HASH = "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e"
LOG93_CMD = "c430b1c1dc81df100485d17c98c6561d001069d3f32638520f0ef6941e59f9c6"
LOG93_MENU = "ea80e516e71a83f037686713f36e1eafd52cd3e2188dff6bb08ec65073fc2a95"
LOG93_HEARD = "cf93f90b7ff2c4c8a7d95e32f756e3be96d40285188ed1628fb15840e2d67e72"
LOG93_RESULT = "b56e2fc57ccc971a5a719976fcd8c4784410c982f165b65c53fc0fffae74d592"
LOG96_CMD = "99410ed82dc655aec6730002a4c421d8f4886cea17b646de7390b73a2db32fff"
LOG96_MENU = "4623cfd8ddb1e8eca0dec5c987cab15c0e61f2f1eef833e9bb8ddde74e390ff1"
LOG96_RX = "98f5e398f4986385a6753b210e113c641b8e777f395cff98833f99729cf4ed94"
LOG96_RESULT = "7143a52dfe4ec5e28bdc26a838283e197e727697b2d64f6076967939afb989fa"
HOST_CMDS = (0x82, 0x83, 0x84, 0x88, 0x8B, 0x96, 0x97, 0x98, 0x99, 0x9A, 0x9F)
RESTORE93 = bytes.fromhex("494980c0a0e06777096777")
RESTORE96 = bytes.fromhex("494980c0a0e06777136777")
MUTE_ACKS = bytes.fromhex("3f9fbfdfff")


def branch_target(pc, ins):
    off = ins & 0x00FFFFFF
    if off & 0x00800000:
        off -= 0x01000000
    return (pc + 8 + off * 4) & 0xFFFFFFFF


def rx_cmds(blob):
    cmds = Counter()
    i = 0
    while i + 5 <= len(blob):
        if blob[i] == 0x55 and blob[i + 1] == 0xAA:
            length = blob[i + 2]
            frame_len = length + 5
            if i + frame_len <= len(blob) and length >= 1:
                cmds[blob[i + 3]] += 1
                i += frame_len
                continue
        i += 1
    return cmds


def last_acks(text, marker, count):
    pos = text.find(marker)
    check(pos >= 0, f"missing marker {marker}")
    acks = re.findall(r"ack i2c 0x44 cmd 0x([0-9a-fA-F]+)", text[:pos])
    check(len(acks) >= count, f"short ACK list before {marker}")
    return bytes(int(x, 16) for x in acks[-count:])


def audit_factory(extracted, spi, uart_elf):
    img = load_images(extracted, spi)
    app, desk, init, aux = img["app"], img["desk"], img["init"], img["aux"]
    uart = verified(uart_elf, UART_HASH)
    code = identify(spi.read_bytes(), uart)
    check(len(code) == 18068, "V7.33 length")

    check(init[0x65C:].startswith(b"\\drv\\audio.drv\0"), "init audio.drv path")
    check(init[0x5D8:].startswith(b"b:\\AUDIO\\CTRL\0"), "init AUDIO CTRL path")
    sequence(init, 0x4A8, 0xE3A01002, 0xE3A00005, 0xEB00007D)
    check(branch_target(0x4B0, word(init, 0x4B0)) == 0x6AC, "PE2 high helper")
    sequence(init, 0x4C0, 0xE28F0F65, 0xEF000E00)
    sequence(init, 0x50C, 0xE5942620, 0xE3A01000, 0xE3A00082, 0xE12FFF32)
    sequence(init, 0x2A50, 0xE5940010, 0xE5981604, 0xE20000FF, 0xE12FFF31,
             0xE5940010, 0xE5981628, 0xE3500000, 0x13A00001, 0x03A00000, 0xE12FFF31)
    sequence(init, 0xA4C0, 0xE5972620, 0xE3A01000, 0xE3A0009F, 0xE12FFF32)
    check(init.find(b"application://app_root") == 0x7D0, "app_root launch string")
    check(b"application://app_root" in init[0xA2C0:0xA320], "0x9F near app_root string")

    sequence(app, 0x94610, 0xE59F02DC, 0xE5901600, 0xE3A00049, 0xE12FFF31,
             0xE59F02CC, 0xE5901628, 0xE3A00001, 0xE12FFF31)
    sequence(app, 0x94810, 0xE59F00DC, 0xE5901628, 0xE3A00000, 0xE12FFF31)
    sequence(app, 0xC264, 0xE3A00001, 0xEBFFFF3B)
    sequence(app, 0xC274, 0xE5902620, 0xE3A00099, 0xE12FFF32)
    sequence(app, 0xC288, 0xE5902620, 0xE3A00082, 0xE12FFF32)
    sequence(app, 0xF46C, 0xE51F0258, 0xE3A01000, 0xE5902620, 0xE3A00096, 0xE12FFF32)
    sequence(app, 0xF524, 0xE92D4010, 0xE51F0314, 0xE5901628, 0xE3A00000, 0xE12FFF31,
             0xE51F0324, 0xE3A01000, 0xE5902620, 0xE3A00097, 0xE12FFF32)
    check([pc for pc, imm in mov_r0(app) if imm == 0x96 and word(app, pc + 4) == 0xE12FFF32]
          == [0xF478], "only LINE IN UART 0x96")
    check([pc for pc, imm in mov_r0(app) if imm == 0x97] == [0xF544], "only LINE IN 0x97")
    check([pc for pc, imm in mov_r0(init) if imm == 0x9F] == [0xA4C8], "only init 0x9F")
    check([pc for pc, imm in mov_r0(desk) if imm in (0x96, 0x97, 0x9F)] == [],
          "desktop has no 0x96/0x97/0x9F send")

    check(word(desk, 0x5DC) == 0xE1F08330, "slot 0x5DC source ioctl 1")
    check(word(desk, 0x600) == 0xE1F08408, "slot 0x600 source ioctl 4")
    check(word(desk, 0x604) == 0xE1F084A0, "slot 0x604 volume ioctl 5")
    sequence(desk, 0x8374, 0xE3A03000, 0xE1A02004, 0xE3A01001, 0xE1A00005, 0xEB001B04,
             0xE3500000, 0x1A000002, 0xE3A0000A, 0xEB001110, 0xE5C04002)
    check(branch_target(0x8394, word(desk, 0x8394)) == 0xC7DC, "source record lookup")
    sequence(desk, 0xC7DC, 0xE51F1764, 0xE92D4010, 0xE5911040)
    check(word(desk, 0xC810) == 0xE350000A, "record 10 compare")
    sequence(desk, 0x8454, 0xE3A01004)
    sequence(desk, 0x84C8, 0xE3A01005)
    check(desk[0x8494:].startswith(b"b:\\USER\\AUX\0"), "AUX device name")

    sequence(aux, 0x104, 0xE92D4010, 0xE59F0144, 0xE3530000, 0xE3A0E000, 0x15D3E000,
             0xE590000C, 0xE351000F, 0xE202C0FF, 0x908FF101)
    check(word(aux, 0x130) == 0xEA00000D, "ioctl 1 table")
    check(branch_target(0x130, word(aux, 0x130)) == 0x16C, "ioctl 1 handler")
    sequence(aux, 0x16C, 0xE3500000, 0x11A0100C, 0x1BFFFFA1)
    check(branch_target(0x174, word(aux, 0x174)) == 0x0, "ioctl 1 wrapper")
    sequence(aux, 0x0, 0xE92D4010, 0xEB0003C5, 0xE3A00000, 0xE8BD8010)
    check(branch_target(0x4, word(aux, 0x4)) == 0xF20, "MOpen/ioctl 1 first-open")
    check(branch_target(0x244, word(aux, 0x244)) == 0xD0, "ioctl 2 stub")
    sequence(aux, 0xD0, 0xE3A00000, 0xE12FFF1E)
    check(branch_target(0x184, word(aux, 0x184)) == 0x10, "ioctl 4 wrapper")
    check(branch_target(0x14, word(aux, 0x14)) == 0xA00, "ioctl 4 source write")
    check(branch_target(0x194, word(aux, 0x194)) == 0x20, "ioctl 5 wrapper")
    check(branch_target(0x24, word(aux, 0x24)) == 0xA28, "ioctl 5 volume")
    sequence(aux, 0xF20, 0xE92D4070, 0xE1B05000, 0xE1A06001, 0x08BD8070)
    check(branch_target(0xF4C, word(aux, 0xF4C)) == 0xA00, "first-open source")
    check(branch_target(0xF58, word(aux, 0xF58)) == 0xA00, "first-open source again")
    check(branch_target(0xF60, word(aux, 0xF60)) == 0xD4C, "first-open speakers")
    check(branch_target(0xF6C, word(aux, 0xF6C)) == 0xB84, "first-open tone")
    check(branch_target(0xF78, word(aux, 0xF78)) == 0xA28, "first-open volume")
    check(branch_target(0xF88, word(aux, 0xF88)) == 0xB84, "first-open tone again")

    sequence(code, 0x110, 0xE350009F, 0x0A00000B)
    check(branch_target(0x114, word(code, 0x114)) == 0x148, "0x9F branch")
    sequence(code, 0x148, 0xE1A00005, 0xEB000A31)
    check(branch_target(0x14C, word(code, 0x14C)) == 0x2A18, "0x9F update helper")
    sequence(code, 0x2A18, 0xE92D4070, 0xE28F1F5F)
    check(code[0x2BA0:].startswith(b"UART_UPDATA!"), "update banner")
    check(code[0x208C:0x2091] == b"V7.33", "driver version")
    return img, code


def audit_logs(log93, log96):
    cmd93 = verified(log93 / "audio-commands.log", LOG93_CMD).decode("utf-8", "replace")
    menu93 = verified(log93 / "menu.log", LOG93_MENU).decode("utf-8", "replace")
    heard93 = verified(log93 / "audio-factory-startup.heard", LOG93_HEARD).decode("utf-8", "replace")
    result93 = verified(log93 / "audio-result.txt", LOG93_RESULT).decode("utf-8", "replace")
    cmd96 = verified(log96 / "audio-commands.log", LOG96_CMD).decode("utf-8", "replace")
    menu96 = verified(log96 / "menu.log", LOG96_MENU).decode("utf-8", "replace")
    rx96 = verified(log96 / "mcu-svc-rx.bin", LOG96_RX)
    result96 = verified(log96 / "audio-result.txt", LOG96_RESULT).decode("utf-8", "replace")

    check("plan-mute" in cmd93 and "0xCC068614" in cmd93, "0093 reconstructed analog")
    check("FACTORY desktop volume ioctl 9" in cmd93, "0093 obsolete ioctl label")
    check("FACTORY desktop source ioctl 1 then delay 10 ticks" in cmd93, "0093 obsolete delay label")
    check(cmd93.count("ack i2c") == 0, "0093 command log has no ACK lines")
    check("remain unsent" in cmd93, "0093 MCU unsent")
    check("playback result rc=0 pass=1" in cmd93 and "playback result rc=0 pass=2" in cmd93,
          "0093 player returns")
    check("OM_DACA=0xCCE6861E" in cmd93, "0093 after-factory analog")
    check("PE2" not in cmd93 and "hw_ptr" not in cmd93, "0093 no PE2 or PCM pointer")
    check(heard93.strip() == "NOT HEARD", "0093 heard file")
    check("AUDIO NOT HEARD factory-startup" in menu93, "0093 menu hearing")
    check("HARDWARE audio FAIL" in menu93, "0093 cabin FAIL")
    check(menu93.count("ack i2c") == 322, "0093 menu ACK count")
    starts = [m.start() for m in re.finditer("playing '/usr/share/sounds/zcd-tone-low.wav'", menu93)]
    check(len(starts) == 2, "0093 two tone starts")
    for pos in starts:
        acks = re.findall(r"ack i2c 0x44 cmd 0x([0-9a-fA-F]+)", menu93[:pos])
        check(bytes(int(x, 16) for x in acks[-11:]) == RESTORE93, "0093 restore ACKs")
    check(last_acks(menu93, "playing '/usr/share/sounds/zcd-tone-low.wav'", 5) != MUTE_ACKS,
          "0093 playback was not left on mute ACKs")
    check("hardware FAIL" in result93, "0093 result FAIL")

    check("remain unsent" in cmd96, "0096 MCU unsent")
    check("PE2 observe-only" in cmd96 and "registers_written=0" in cmd96, "0096 PE2 observe")
    check("mux=7" in cmd96 and "data=0" in cmd96, "0096 PE2 mux/data")
    check(cmd96.split("PROTECTIVE MUTE init", 1)[1].split("factory analog", 1)[0].count("ack i2c") == 5,
          "0096 protective mute ACKs")
    check(bytes(int(x, 16) for x in re.findall(
        r"ack i2c 0x44 cmd 0x([0-9a-fA-F]+)",
        cmd96.split("PROTECTIVE MUTE init", 1)[1].split("factory analog", 1)[0])) == MUTE_ACKS,
          "0096 mute ACK bytes")
    restore = cmd96.split("restore_speakers_and_master", 1)[1].split("SNAPSHOT before-playback", 1)[0]
    check(bytes(int(x, 16) for x in re.findall(r"ack i2c 0x44 cmd 0x([0-9a-fA-F]+)", restore))
          == RESTORE96, "0096 restore ACKs")
    check("OM_DACA=0xCC068614" in cmd96, "0096 method=1 analog")
    check("state=RUNNING hw_ptr=292" in cmd96, "0096 one RUNNING pointer")
    check("classification=FAILED" in cmd96, "0096 PLAY READY failed after exit")
    check("OM_DACA=0xCCE68614" in cmd96, "0096 during-playback analog")
    check("tap heard" in menu96 and "hit=notheard" in menu96, "0096 NOT HEARD tap")
    check("HARDWARE audio FAIL" in menu96, "0096 cabin FAIL")
    check("HARDWARE audio UNKNOWN" in menu96, "0096 later RUN ALL overwrite")
    check("hardware UNKNOWN" in result96, "0096 result overwrite")
    cmds = rx_cmds(rx96)
    check(dict(cmds) == {0x12: 1548, 0x13: 1541, 0x14: 75, 0x19: 2, 0x33: 894, 0x34: 895},
          "0096 RX command set")
    for cmd in HOST_CMDS:
        check(cmds.get(cmd, 0) == 0, f"0096 RX host {cmd:#x}")
    return {
        "0093": "NOT HEARD; reconstructed AuxDevice+codec; MCU unsent; no PE2/PCM record",
        "0096": "NOT HEARD; restore ACKs at UI 20; one RUNNING pointer 292; MCU unsent; PE2 observe",
    }


def audit(extracted, spi, uart_elf, log93, log96):
    audit_factory(extracted, spi, uart_elf)
    scores = audit_logs(log93, log96)
    print("FACTORY_LINUX_ENABLE_AUDIT_OK")
    print("factory start: PE2 high, audio.drv, AUDIO CTRL, host 0x82, volume then enable")
    print("AuxDevice first-open is MOpen and ioctl 1; source setter ioctl 1 then record 10")
    print("host 0x96/0x97 stay LINE IN; host 0x9F is the V7.33 update-start path")
    print("0093", scores["0093"])
    print("0096", scores["0096"])
    print("cabin FAIL stands; matching AuxDevice and codec stages was not sufficient")
    return scores


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("extracted", type=Path)
    parser.add_argument("spi", type=Path)
    parser.add_argument("uart_elf", type=Path)
    parser.add_argument("log93", type=Path)
    parser.add_argument("log96", type=Path)
    args = parser.parse_args()
    audit(args.extracted, args.spi, args.uart_elf, args.log93, args.log96)


if __name__ == "__main__":
    main()
