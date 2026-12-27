"""Independent offline check of factory boot-logo audio branches.

Reads the immutable SPI backup only. Does not open UART, I2C, GPIO or the SD card.
Does not infer that factory firmware sends MCU 0x84 during logo playback.
"""
from hashlib import sha256
from pathlib import Path
import sys

from audit_factory_audio import calls, check, verified, word
from audit_power_pair import load_image
from audit_standby import bl_target


SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
CFG_HASH = "7a1224d053cf23915e1f450a25394371748618079e3fc2dc7ed4c6db5039891d"
CFG_OFF = 0x27800
CFG_SIZE = 0xD44
SELECTOR_SPI = 0x283CC


def ldr_lit(pc, ins):
    check((ins & 0x0F7F0000) == 0x051F0000, "pc-relative ldr")
    imm = ins & 0xFFF
    return pc + 8 + (imm if ins & 0x00800000 else -imm)


def decode_logo_type(cfg):
    check(cfg[16:48].rstrip(b"\0") == b"logo_para", "logo_para section")
    count, start = word(cfg, 48), 4 * word(cfg, 52)
    check(count == 2 and start == 456, "logo_para bounds")
    found = None
    for i in range(count):
        entry = start + 40 * i
        if cfg[entry:entry + 32].rstrip(b"\0") == b"logo_type":
            found = entry
    check(found is not None, "logo_type entry")
    index = word(cfg, found + 32)
    check(index == 0x2F3, "logo_type index")
    check(4 * index == SELECTOR_SPI - CFG_OFF, "selector config offset")
    return word(cfg, 4 * index)


def audit(spi):
    check(sha256(spi).hexdigest() == SPI_HASH, "spi")
    cfg = spi[CFG_OFF:CFG_OFF + CFG_SIZE]
    check(len(cfg) == CFG_SIZE, "config size")
    check(sha256(cfg).hexdigest() == CFG_HASH, "config hash")
    check(word(spi, SELECTOR_SPI) == 0, "saved selector")
    _, _, app = load_image(spi)

    check(app[0x94244:0x94248] == bytes.fromhex("70402de9"), "reader prologue")
    for pc, name in ((0x94450, b"d:\\app_config.bin"),
                     (0x94464, b"logo_para"),
                     (0x94474, b"logo_type"),
                     (0x948FC, b"d:\\res\\boot_ui\\logo.avi")):
        check(app[pc:].startswith(name + b"\0"), name.decode())
    check(word(app, 0x94480) == 0xD261C, "selector pointer")

    check(ldr_lit(0x94298, word(app, 0x94298)) == 0x94480, "reader key pointer")
    check(ldr_lit(0x942B8, word(app, 0x942B8)) == 0x94480, "failed-load store pointer")
    check(word(app, 0x942B4) == 0xE3A00000 and word(app, 0x942BC) == 0xE5810000,
          "failed load stores zero")
    check(ldr_lit(0x945DC, word(app, 0x945DC)) == 0x94480, "ON selector load")
    check(ldr_lit(0x947E4, word(app, 0x947E4)) == 0x94480, "OFF selector load")

    check(bl_target(0x945D8, word(app, 0x945D8)) == 0x94244, "config reader call")
    check(word(app, 0x945E8) == 0x0A000013, "ON zero branch opcode")
    check(bl_target(0x945E8, word(app, 0x945E8)) == 0x9463C, "ON zero bypass")
    check(bl_target(0x945F4, word(app, 0x945F4)) == 0x94610, "ON second flag")
    check(word(app, 0x947F0) == 0x0A000013, "OFF zero branch opcode")
    check(bl_target(0x947F0, word(app, 0x947F0)) == 0x94844, "OFF zero bypass")
    check(bl_target(0x947FC, word(app, 0x947FC)) == 0x9480C, "OFF second flag")

    source = dict(calls(app, 0x600))
    request = dict(calls(app, 0x628))
    check(source[0x94614] == 0x49, "logo source 0x49")
    check(request[0x94624] == 1, "logo ON request")
    check(request[0x94814] == 0, "logo OFF request")
    others = sorted(pc for pc in request if pc not in (0x94624, 0x94814))
    check(len(others) >= 8, "other audio request sites remain")
    check(0x3DCB0 in request or 0x97F50 in request, "later media or video request remains")

    check(decode_logo_type(cfg) == 0, "decoded logo_type")
    alt = bytearray(cfg)
    alt[0x2F3 * 4] = 1
    check(decode_logo_type(alt) == 1 and decode_logo_type(cfg) == 0, "selector control")
    print("LOGO_MUTE_INDEPENDENT_OK: saved selector 0 bypasses logo ON and OFF if loaded.")
    print("Other 0x628 callers remain. Factory 0x84 during logo playback is not inferred.")


if __name__ == "__main__":
    audit(verified(Path(sys.argv[1]), SPI_HASH))
