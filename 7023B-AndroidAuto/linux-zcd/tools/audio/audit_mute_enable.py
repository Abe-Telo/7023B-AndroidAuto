"""Hash-pinned factory mute and enable audit. No device I/O or transmit."""
import argparse
from collections import Counter
from hashlib import sha256
from pathlib import Path

from audit_factory_audio import calls, check, verified, word
from audit_standby import sequence


APP_HASH = "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b"
DESK_HASH = "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce"
INIT_HASH = "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536"
AUDIO_HASH = "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550"
AUX_HASH = "4be5ea6fcd5a7f4f859fb3894e66dc1de9376ede73c0d47ce9ae2818b66904f3"
PACKED_HASH = "cc4f17bc715ed2942909652612bc442bad7a1838ac51173c1413035b5c35c622"
CFG_HASH = "378bac403b7682a5a1154e5e8f885403cab972269de1f7f9a3a3e044f60dd9ff"
SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
VOL_TAB = bytes.fromhex(
    "3f3c393633312f2d2b29272523201f1d1b191715131211100f0e0d0c0b0a09080706050403020100"
)
SPEAKER_TAB = bytes(range(32))


def mov_r0(blob):
    hits = []
    for pc in range(0, len(blob) - 3, 4):
        ins = word(blob, pc)
        if ((ins & 0x0FF0F000) == 0x03A00000 and (ins >> 28) == 0xE
                and ((ins >> 8) & 15) == 0 and ((ins >> 12) & 15) == 0):
            hits.append((pc, ins & 0xFF))
    return hits


def load_images(extracted, spi):
    verified(spi, SPI_HASH)
    return {
        "app": verified(extracted / "apps/app_root.axf.sec0.dec", APP_HASH),
        "desk": verified(extracted / "mod/desktop.mod.sec0.dec", DESK_HASH),
        "init": verified(extracted / "apps/init.axf.sec0.dec", INIT_HASH),
        "audio": verified(extracted / "drv/audio.drv.sec0.dec", AUDIO_HASH),
        "aux": verified(extracted / "drv/AuxDevice.drv.sec0.dec", AUX_HASH),
        "packed": verified(extracted / "drv/AuxDevice.drv", PACKED_HASH),
        "cfg": verified(extracted / "app_config.fex", CFG_HASH),
    }


def audit(extracted, spi):
    img = load_images(extracted, spi)
    app, desk, init, audio, aux, packed, cfg = (
        img["app"], img["desk"], img["init"], img["audio"],
        img["aux"], img["packed"], img["cfg"],
    )

    slots = {
        0x600: 0x8408, 0x604: 0x84A0, 0x608: 0x8504, 0x60C: 0x8550,
        0x610: 0x859C, 0x614: 0x85E8, 0x618: 0x8634, 0x620: 0xD00C,
        0x628: 0xD8FC, 0x62C: 0xD984, 0x648: 0xB5E0, 0x64C: 0xB5F8,
        0x6BC: 0x8B28, 0x6C0: 0x8B68, 0x6C4: 0x8BA8, 0x6F8: 0x87CC,
        0x6FC: 0x8848, 0x700: 0x8CBC, 0x704: 0x8D24,
    }
    for slot, target in slots.items():
        check(word(desk, slot) == 0xE1F00000 + target, f"slot {slot:#x}")

    requests = dict(calls(app, 0x628))
    check(Counter(requests.values()) == {0: 43, 1: 30}, "app mute immediates")
    check(0xFAD0 in requests and requests[0xFAD0] == 0, "line-in restore mute")

    sequence(desk, 0xD8FC, 0xE51F1074, 0xE92D4010, 0xE3500000, 0xE5810008,
             0x1A000002, 0xE3A01000, 0xE3A00083, 0xEA000016, 0xE3A0000A,
             0xEBFFFBAD)
    check(word(desk, 0xC810) == 0xE350000A, "record 10 compare")
    sequence(desk, 0xD964, 0xEBFFF71D, 0xE3500001, 0x0AFFFFE7, 0xE3A01000,
             0xE3A00084, 0xEBFFFDA3, 0xE3A00000, 0xE8BD8010)
    sequence(desk, 0xD00C, 0xE92D4070, 0xE1A06001, 0xE1A05000)
    sequence(desk, 0xD02C, 0xE1A03006, 0xE1A02005, 0xE3A01002, 0xE1A00004)
    check([pc for pc, imm in mov_r0(desk) if imm in (0x83, 0x84)] == [0xD914, 0xD974],
          "desktop mute immediates")
    sequence(desk, 0x13B8, 0xEB003171, 0xE1A07000, 0xE3A00000, 0xEB00314C)
    sequence(desk, 0x13EC, 0xE3A0001E, 0xEF00010E, 0xE3570000, 0x13A00001, 0x1B00313E)
    sequence(desk, 0x8B50, 0xE3A01000, 0xE3A00088, 0xEB00112B)
    sequence(desk, 0x8BB4, 0x13A01000, 0x13A0008B)

    sequence(init, 0x2A50, 0xE5940010, 0xE5981604, 0xE20000FF, 0xE12FFF31,
             0xE5940010, 0xE5981628, 0xE3500000, 0x13A00001, 0x03A00000, 0xE12FFF31)
    sequence(init, 0x9C78, 0xE5971628, 0xE3A00000, 0xE12FFF31, 0xE5971600,
             0xE3A00043, 0xE12FFF31)
    sequence(init, 0x9D6C, 0xE5972620, 0xE3A01000, 0xE3A0009A, 0xE12FFF32,
             0xE5972620, 0xE3A01000, 0xE3A00098, 0xE12FFF32)
    sequence(init, 0xA230, 0xE5940010, 0xE3500000, 0x1A0000A6, 0xE5971628,
             0xE3A00000, 0xEA00000D)
    sequence(init, 0xA280, 0xE12FFF31)
    sequence(init, 0xA4C0, 0xE5972620, 0xE3A01000, 0xE3A0009F, 0xE12FFF32)
    sequence(init, 0xA77C, 0xE5951628, 0xE3A00000, 0xE12FFF31)
    sequence(init, 0x050C, 0xE5942620, 0xE3A01000, 0xE3A00082, 0xE12FFF32)
    for pc in (0x3604, 0x3B8C, 0x4150):
        check(word(init, pc) in (0xE5950648, 0xE59A0648, 0xE5970648), f"init getter {pc:#x}")

    sequence(app, 0xF438, 0xE92D4010)
    sequence(app, 0xF46C, 0xE51F0258, 0xE3A01000, 0xE5902620, 0xE3A00096, 0xE12FFF32)
    sequence(app, 0xF524, 0xE92D4010, 0xE51F0314, 0xE5901628, 0xE3A00000, 0xE12FFF31,
             0xE51F0324, 0xE3A01000, 0xE5902620, 0xE3A00097, 0xE12FFF32)
    sequence(app, 0xF574, 0xE51F0360, 0xE5901628, 0xE3A00000, 0xE12FFF31)
    check(app[0xF3B4 + 8 + 0x7B * 4:].startswith(b"b:\\AUDIO\\FM\0"), "line-in FM path")
    check(b"LINE IN START succeed!" in app[0xF5B0:0xF5E0], "line-in start string")
    check(b"LINE IN STOP succeed!" in app[0xF620:0xF650], "line-in stop string")
    check([pc for pc, imm in mov_r0(app) if imm == 0x97] == [0xF544], "only line-in 0x97")
    check([pc for pc, imm in mov_r0(app) if imm in (0x83, 0x84)] == [0x72848, 0x72858],
          "app 0x83/0x84 are stack stores")
    sequence(app, 0x72848, 0xE3A00083, 0xE58D00AC, 0xE3A00004, 0xE58D00B0, 0xE3A00084)
    sequence(app, 0x3DC30, 0xE1D401B4, 0xE3500000, 0x1A000003, 0xE59F04DC,
             0xE5901628, 0xE3A00000, 0xE12FFF31)
    sequence(app, 0x93A20, 0xE51F0278, 0xE5901628, 0xE3A00000, 0xE12FFF31)
    sequence(app, 0x12370, 0xE590164C, 0xE3A00000, 0xE12FFF31, 0xE59F08F8,
             0xE5901628, 0xE3A00001, 0xE12FFF31)

    check(b"SelMuteflag=1" in cfg, "SelMuteflag")
    check(b"SelMuteflag" in app, "SelMute string")
    sequence(app, 0xBBC0, 0xE28F1F5D)

    sequence(aux, 0x118, 0xE590000C, 0xE351000F, 0xE202C0FF, 0x908FF101)
    sequence(aux, 0x0D0, 0xE3A00000, 0xE12FFF1E)
    sequence(aux, 0x0244, 0xEBFFFFA1)
    sequence(aux, 0xA28, 0xE3500000, 0xE92D4013, 0x0A00000C, 0xE5DD1004, 0xE59F2550,
             0xE3510027, 0x83A01027)
    sequence(aux, 0xA4C, 0xE5C21000, 0xE2822010, 0xE7D21001)
    check(packed[0xB30:0xB30 + 40] == VOL_TAB, "packed volume table")
    check(packed.find(bytes([0x3F, 0x9F, 0xBF, 0xDF, 0xFF])) < 0, "no packed mute plan")
    check(aux[0x1E5F:0x1E5F + 32] == SPEAKER_TAB, "identity speaker table")
    sequence(aux, 0xC8C, 0xE3510020, 0xC3A0101F, 0xE7D21001)
    sequence(aux, 0xC14, 0xE3800080)
    sequence(aux, 0xC30, 0xE38000C0)
    sequence(aux, 0xC4C, 0xE38000A0)
    sequence(aux, 0xC68, 0xE38000E0)
    sequence(aux, 0xD4C, 0xE59FC254)
    sequence(aux, 0xDB4, 0xEBFFFF83)
    sequence(aux, 0xF20, 0xE92D4070)
    sequence(desk, 0x84C8, 0xE3A01005)
    sequence(desk, 0x8828, 0xE3A0100A)
    sequence(desk, 0x88A4, 0xE3A0100B)
    sequence(desk, 0x8D04, 0xE3A0100C)
    sequence(desk, 0x8D44, 0xE3A0100D)

    check(audio.find(b"pa mute!") >= 0, "codec pa mute string")
    check(audio.find(b"paNotMuteBit") >= 0, "codec paNotMuteBit string")
    sequence(audio, 0x8030, 0xE3C00301, 0xE5840000, 0xE5940000, 0xE3C00302)
    sequence(audio, 0x6984, 0xE3800301)
    sequence(audio, 0x6990, 0xE3800302)

    print("MUTE_ENABLE_AUDIT_OK")
    print("app 0x628 immediates", dict(Counter(requests.values())))
    print("AuxDevice ioctl 2 returns 0 without a write")
    print("UI volume 0 maps to packed byte 0x3F")
    print("speaker max attenuation 0x1F ORs to 0x9F 0xBF 0xDF 0xFF")
    return img


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("extracted")
    parser.add_argument("spi")
    args = parser.parse_args()
    audit(Path(args.extracted), Path(args.spi))


if __name__ == "__main__":
    main()
