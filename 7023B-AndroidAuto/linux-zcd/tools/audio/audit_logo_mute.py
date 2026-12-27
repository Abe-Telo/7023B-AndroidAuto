"""Offline boot-logo audio branch check for the saved factory SPI."""
from hashlib import sha256
from pathlib import Path
import sys

from audit_factory_audio import calls, check, verified, word
from audit_power_pair import load_image
from audit_standby import bl_target, sequence


def logo_type(cfg):
    check(cfg[16:48].rstrip(b"\0") == b"logo_para", "section")
    count, start = word(cfg, 48), 4 * word(cfg, 52)
    check(count == 2 and start == 456, "section bounds")
    entries = [start + 40*i for i in range(count)]
    key, = [p for p in entries if cfg[p:p+32].rstrip(b"\0") == b"logo_type"]
    sequence(cfg, key+32, 0x2f3, 0x10001)
    return word(cfg, 4 * word(cfg, key+32))


def audit(spi):
    _, _, a = load_image(spi)
    cfg = spi[0x27800:0x27800+0xd44]
    check(sha256(cfg).hexdigest() == "7a1224d053cf23915e1f450a25394371748618079e3fc2dc7ed4c6db5039891d", "config")
    for pc, name in ((0x94450, b"d:\\app_config.bin"), (0x94464, b"logo_para"),
                     (0x94474, b"logo_type"), (0x948fc, b"d:\\res\\boot_ui\\logo.avi")):
        check(a[pc:].startswith(name+b"\0"), "logo string")
    sequence(a, 0x94480, 0xd261c)
    sequence(a, 0x94294, 0xe3a03001, 0xe59f21e0, 0xe1a0100d, 0xe1a00004,
             0xef001807, 0xe1a05000, 0xe3550000, 0xaa000002, 0xe3a00000, 0xe59f11c0, 0xe5810000)
    sequence(a, 0x945d8, 0xebffff19, 0xe51f0164, 0xe5900000, 0xe3500000,
             0x0a000013, 0xe5960080, 0xe3500000, 0x0a000005)
    sequence(a, 0x947e4, 0xe51f036c, 0xe5900000, 0xe3500000, 0x0a000013,
             0xe5960080, 0xe3500000, 0x0a000002)
    for pc, target in ((0x945d8, 0x94244), (0x945e8, 0x9463c), (0x945f4, 0x94610),
                       (0x947f0, 0x94844), (0x947fc, 0x9480c)):
        check(bl_target(pc, word(a, pc)) == target, "logo branch")
    req = dict(calls(a, 0x628))
    check(dict(calls(a, 0x600))[0x94614] == 0x49 and req[0x94624] == 1
          and req[0x94814] == 0, "logo source and requests")
    check(logo_type(cfg) == 0, "saved logo type")
    # Positive control on a local in-memory copy only.
    alt = bytearray(cfg)
    alt[0x2f3*4] = 1
    check(logo_type(alt) == 1 and logo_type(cfg) == 0, "selector control")
    print("LOGO_MUTE_OK: saved selector 0 bypasses logo ON and OFF if loaded. Other callers remain.")


if __name__ == "__main__":
    audit(verified(Path(sys.argv[1]), "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"))
