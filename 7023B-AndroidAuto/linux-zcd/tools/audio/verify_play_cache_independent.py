"""Independent offline check of factory PLAY cache, Linux TLV gain and 0105R2 routes.

Reads saved files only. Does not open UART, I2C, SPI devices or the SD card.
The ARM replay, when run separately, uses simulated memory and is not a live
factory register measurement.
"""
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
import argparse
import re
import sys

SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
AUDIO_HASH = "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550"
LOG_HASH = "cd6d9e7623f645c390a024e996544c63abc9b6fa7411227fb090dc9856ae0109"
KERNEL_HASH = "dead4795abcbb441db2150fd66a6649adc73c8393a3c02ac2ee5e0a93aa981d3"
DTB_HASH = "5363cb7e06c15b240ee0179492c27c9e0f6f73eee67c20df9ae42d2db40203ac"


def check(ok, what):
    if not ok:
        raise SystemExit(f"FAIL {what}")


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def word(blob, off):
    return unpack_from("<I", blob, off)[0]


def bl_target(pc, ins):
    imm = ins & 0xFFFFFF
    if imm & 0x800000:
        imm -= 0x1000000
    return (pc + 8 + imm * 4) & 0xFFFFFFFF


def b_target(pc, ins):
    return bl_target(pc, ins)


def decode_mov_imm(ins):
    if (ins & 0x0FE00000) != 0x03A00000:
        return None
    rd = (ins >> 12) & 0xF
    imm = ins & 0xFF
    rot = ((ins >> 8) & 0xF) * 2
    if rot:
        imm = ((imm >> rot) | (imm << (32 - rot))) & 0xFFFFFFFF
    return rd, imm


def default_mapping(request):
    level = min(30, request)
    quotient, remainder = divmod(59, 30)
    spacing = 30 // remainder
    offset = 30 - spacing * remainder
    extra = 1
    while extra * spacing <= level - offset:
        extra += 1
    return level * quotient + extra - 1


def inverse_hpvol(hp):
    for play in range(61):
        if default_mapping(play) == hp:
            return play
    return None


def tlv_digital_db(mixer):
    # suniv_codec_dvol_scale, -7308, 116, 0; invert=1 so mixer 20 -> raw 43
    return -73.08 + mixer * 1.16


def tlv_hp_db(hpvol):
    # suniv_codec_hp_vol_scale, -6300, 100, 1; invert=0
    return -63.00 + hpvol * 1.00


def inspect_audio(audio):
    check(digest_bytes(audio) == AUDIO_HASH, "audio.drv hash")
    # 0x108: mov r0,#15 ; str r0,[r1,#0x14]
    check(word(audio, 0x108) == 0xE3A0000F, "0x108 mov r0,#15")
    check(word(audio, 0x10C) == 0xE5810014, "0x10C str r0,[r1,#20]")
    check(word(audio, 0x3E8) == 0xE060FF7C, "literal 0xE060FF7C")
    # 0x114: bl init
    check((word(audio, 0x114) >> 24) == 0xEB, "0x114 bl")
    init_tgt = bl_target(0x114, word(audio, 0x114))
    print(f"0x114 bl -> {init_tgt:#x}")
    check(init_tgt == 0xA7C, "0x114 calls 0xA7C")
    check((word(audio, 0xAE4) >> 24) == 0xEB, "0xAE4 bl")
    print(f"0xAE4 bl -> {bl_target(0xAE4, word(audio, 0xAE4)):#x}")
    check(bl_target(0xAE4, word(audio, 0xAE4)) == 0x774, "0xAE4 calls 0x774")
    check((word(audio, 0x7D4) >> 24) == 0xEB, "0x7D4 bl")
    print(f"0x7D4 bl -> {bl_target(0x7D4, word(audio, 0x7D4)):#x}")
    check(bl_target(0x7D4, word(audio, 0x7D4)) == 0x68C0, "0x7D4 calls analog 0x68C0")
    check((word(audio, 0x68FC) >> 24) == 0xEB, "0x68FC bl")
    print(f"0x68FC bl -> {bl_target(0x68FC, word(audio, 0x68FC)):#x}")
    check(bl_target(0x68FC, word(audio, 0x68FC)) == 0x8BA0, "0x68FC calls 0x8BA0")
    # Failure path after 0x68FC
    print(f"0x6900 {word(audio, 0x6900):08x} 0x6924 {word(audio, 0x6924):08x}")
    # HPVOL 59 write: bic r0,r0,#63 ; orr r0,r0,#59
    found_59 = False
    for pc in range(0x69F0, 0x6A10, 4):
        ins = word(audio, pc)
        print(f"  {pc:#x} {ins:08x}")
        if ins == 0xE3C0003F or ins == 0xE380003B:
            found_59 = True
    check(word(audio, 0x69F4) == 0xE3C0003F, "0x69F4 bic #63")
    check(word(audio, 0x69F8) == 0xE380003B, "0x69F8 orr #59")
    check(word(audio, 0x6A00) == 0xE3A00001, "0x6A00 mov r0,#1")
    check(word(audio, 0x6A04) == 0xE5850008, "0x6A04 str r0,[r5,#8] init flag")
    # 0x174 -> 0x2B90
    print(f"0x174 {word(audio, 0x174):08x} target {bl_target(0x174, word(audio, 0x174)):#x}")
    check((word(audio, 0x174) >> 24) == 0xEB, "0x174 bl")
    check(bl_target(0x174, word(audio, 0x174)) == 0x2B90, "0x174 calls 0x2B90")
    print(f"0x2BD4 {word(audio, 0x2BD4):08x} target {bl_target(0x2BD4, word(audio, 0x2BD4)):#x}")
    check(bl_target(0x2BD4, word(audio, 0x2BD4)) == 0xC40, "0x2BD4 opens iface via 0xC40")
    # setup 0x6C0C and DVOL clear 0x6D20
    check(word(audio, 0x6D20) == 0xE3C00A3F, "0x6D20 clears DVOL field")
    # cache seed 0x2CF8-0x2D08
    for pc in range(0x2CF8, 0x2D0C, 4):
        print(f"  seed {pc:#x} {word(audio, pc):08x}")
    check((word(audio, 0x2CFC) >> 24) == 0xEB, "0x2CFC getter bl")
    getter = bl_target(0x2CFC, word(audio, 0x2CFC))
    print(f"0x2CFC bl -> {getter:#x}")
    check(getter == 0x1294, "getter 0x1294")
    check(word(audio, 0x2D08) == 0xE5810014, "0x2D08 stores cache +20")
    # getter path
    check(word(audio, 0x1310) == 0xE5901064, "iface 1 getter loads slot +0x64")
    check(word(audio, 0x1318) == 0xE12FFF31, "iface 1 getter calls slot +0x64")
    check((word(audio, 0x8E8) >> 24) == 0xEB, "0x8E8 bl")
    check(bl_target(0x8E8, word(audio, 0x8E8)) == 0x795C, "0x8C8 reaches 0x795C")
    check((word(audio, 0x6D4) >> 24) == 0xEB, "0x6D4 bl")
    check(bl_target(0x6D4, word(audio, 0x6D4)) == 0x59C, "inverse 0x694 calls 0x59C")
    check(word(audio, 0x4334) == 0xE59A0000, "PLAY 0x4334 ldr cache")
    check(word(audio, 0x4680) == 0xE59A0000, "PLAY 0x4680 ldr cache")
    check((word(audio, 0x4340) >> 24) == 0xEB, "0x4340 setter")
    check(bl_target(0x4340, word(audio, 0x4340)) == 0x11C4, "setter 0x11C4")
    check((word(audio, 0x468C) >> 24) == 0xEB, "0x468C setter")
    check(bl_target(0x468C, word(audio, 0x468C)) == 0x11C4, "PLAY 0x4680 setter 0x11C4")
    check(word(audio, 0x122C) == 0xE5902060, "iface 1 setter loads slot +0x60")
    check(word(audio, 0x1238) == 0xE12FFF32, "iface 1 setter calls slot +0x60")
    check((word(audio, 0x890) >> 24) == 0xEB, "0x890 bl")
    check(bl_target(0x890, word(audio, 0x890)) == 0x608, "0x814 reaches 0x608")
    check((word(audio, 0x8C4) >> 24) == 0xEA, "0x8C4 branch")
    check(b_target(0x8C4, word(audio, 0x8C4)) == 0x7A28, "0x814 reaches 0x7A28")
    check(word(audio, 0x34B4) == 0xE3520019, "ioctl 25 compare")
    check((word(audio, 0x38EC) >> 24) == 0xEB, "0x38EC bl")
    check(bl_target(0x38EC, word(audio, 0x38EC)) == 0x11C4, "ioctl 25 setter 0x11C4")
    check(word(audio, 0x234C) == 0xE350001F, "setter 0x2344 cmp #31")
    check(word(audio, 0x214C) == 0xE352006E, "CTRL 110")
    check(word(audio, 0x2160) == 0xE3520070, "CTRL 112")
    check(word(audio, 0x219C) == 0xE3520075, "CTRL 117")
    check(word(audio, 0x6954) == 0xE3500000, "analog method compare")
    check(word(audio, 0x695C) == 0x13C00503, "method 1 clears HPCOM field")
    check(word(audio, 0x6968) == 0x13C00602, "method 1 clears COMPTEN field")
    check(word(audio, 0x6F5C) == 0xE5960008, "start reads init flag")
    check(word(audio, 0x6F64) == 0x1A000006, "start skips HPVOL 59 when flag set")
    # mapping checks
    check(default_mapping(0) == 0, "map 0")
    check(default_mapping(15) == 29, "map 15")
    check(default_mapping(20) == 39, "map 20")
    check(default_mapping(30) == 59, "map 30")
    check(default_mapping(57) == 59, "map 57")
    check(inverse_hpvol(59) == 30, "inverse 59 -> 30")
    check(inverse_hpvol(20) is None, "HPVOL 20 is not a default PLAY mapping")
    print("INVERSE_HPVOL_59", inverse_hpvol(59))
    print("FACTORY_PLAY_CACHE_STATIC_OK")


def digest_bytes(data):
    return sha256(data).hexdigest()


def inspect_log(log):
    check(digest_bytes(log) == LOG_HASH, "0105R2 log hash")
    text = log.decode("latin1")
    readbacks = re.findall(r"REGISTER readback OM_DACA=(0x[0-9A-Fa-f]+)", text)
    check(len(readbacks) == 8, f"readback count {len(readbacks)}")
    check(all(int(v, 16) == 0xCC068614 for v in readbacks), "prep method 1")
    samples = re.findall(
        r"MIXER VERIFIED test=(\w+) DAC_DPC=(0x[0-9A-Fa-f]+) OM_DACA=(0x[0-9A-Fa-f]+)",
        text)
    check(len(samples) == 8, f"mixer samples {len(samples)}")
    direct = 0
    mixer = 0
    for name, dpc, om in samples:
        dpc_i, om_i = int(dpc, 16), int(om, 16)
        check(dpc_i == 0x8002B000, f"{name} DPC")
        check((dpc_i >> 12) & 63 == 43, f"{name} DVOL")
        check(om_i & 63 == 20, f"{name} HPVOL")
        check(om_i & 0xE00000 == 0xE00000, f"{name} HPCOM supplies")
        if name == "a_mixer":
            mixer += 1
            check(om_i == 0xFFE28214, "mixer OM")
        else:
            direct += 1
            check(om_i == 0xCCE48414, f"{name} direct OM")
    check(direct == 7 and mixer == 1, "7 direct 1 mixer")
    print("0105R2_SAMPLES_OK")


def inspect_gain_model(kernel):
    check(digest_bytes(kernel) == KERNEL_HASH, "kernel hash")
    text = kernel.decode("latin1")
    check("suniv_codec_dvol_scale, -7308, 116, 0" in text, "dvol tlv")
    check("suniv_codec_hp_vol_scale, -6300, 100, 1" in text, "hp tlv")
    check('SOC_SINGLE_TLV("DAC Playback Volume", SUN4I_CODEC_DAC_DPC,' in text, "dac ctl")
    check("SUN4I_CODEC_DAC_DPC_DVOL, 0x3f, 1," in text, "dac invert")
    linux_d = tlv_digital_db(20)
    linux_a = tlv_hp_db(20)
    fact_d = tlv_digital_db(63)
    fact_a = tlv_hp_db(59)
    check(round(linux_d, 2) == -49.88, f"linux digital {linux_d}")
    check(round(linux_a, 2) == -43.00, f"linux analog {linux_a}")
    check(round(linux_d + linux_a, 2) == -92.88, "linux combined")
    check(round(fact_d, 2) == 0.00, f"factory digital {fact_d}")
    check(round(fact_a, 2) == -4.00, f"factory analog {fact_a}")
    check(round((linux_d + linux_a) - (fact_d + fact_a), 2) == -88.88, "difference")
    print(f"LINUX mixer20 DVOL43 {linux_d:.2f} HPVOL20 {linux_a:.2f} combined {linux_d+linux_a:.2f}")
    print(f"FACTORY replay mixer63 DVOL0 {fact_d:.2f} HPVOL59 {fact_a:.2f} combined {fact_d+fact_a:.2f}")
    print("NOMINAL_DIFF_88.88_OK model_only_not_cabin_spl")


def inspect_dtb_kernel(dtb, kernel):
    check(digest(dtb) == DTB_HASH, "dtb hash")
    text = kernel.read_text(errors="replace")
    for marker in (
        'SND_SOC_DAPM_SUPPLY("HPCOM Protection", SUNIV_CODEC_OM_DACA_CTRL',
        "SUNIV_CODEC_OM_DACA_CTRL_HPCOM_CTL, 0x3, 0x3, 0",
        '{ "HPCOM", NULL, "HPCOM Protection" }',
    ):
        check(marker in text, marker)
    print("KERNEL_HPCOM_MARKERS_OK")


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--spi", type=Path, required=True)
    p.add_argument("--audio", type=Path, required=True)
    p.add_argument("--log", type=Path, required=True)
    p.add_argument("--kernel", type=Path, required=True)
    p.add_argument("--dtb", type=Path, required=True)
    args = p.parse_args()
    check(digest(args.spi) == SPI_HASH, "spi hash")
    inspect_audio(args.audio.read_bytes())
    inspect_log(args.log.read_bytes())
    inspect_gain_model(args.kernel.read_bytes())
    inspect_dtb_kernel(args.dtb, args.kernel)
    print("INDEPENDENT_PLAY_CACHE_AUDIT_OK")


if __name__ == "__main__":
    main()
