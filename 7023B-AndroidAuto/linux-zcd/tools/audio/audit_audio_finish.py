"""Offline audio-finish audit. Reads saved files only. No device I/O or TX."""
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
import argparse
import re

from audit_factory_audio import check, verified
from audit_standby import sequence

SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
AUDIO_HASH = "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550"
SCRIPT_BASE = 0x607C


def cstr(blob, off, n=32):
    return blob[off:off + n].split(b"\0", 1)[0].decode("ascii", "replace")


def script_key(spi, section_name, key_name):
    for addr in range(0x608C, 0x6C00, 40):
        if cstr(spi, addr) != section_name:
            continue
        count, offset = unpack_from("<II", spi, addr + 32)
        for i in range(count):
            rec = SCRIPT_BASE + (offset + i * 10) * 4
            if cstr(spi, rec) != key_name:
                continue
            value_word, pattern = unpack_from("<II", spi, rec + 32)
            check(pattern == 0x00010001, f"{section_name}.{key_name} type")
            value_addr = SCRIPT_BASE + value_word * 4
            return unpack_from("<I", spi, value_addr)[0], value_addr
        raise ValueError(f"missing {section_name}.{key_name}")
    raise ValueError(f"missing section {section_name}")


def om_fields(om):
    return {
        "hpvol": om & 63,
        "hppa": (om >> 15) & 1,
        "compten": (om >> 21) & 1,
        "hpcom": (om >> 22) & 3,
        "lhpis": (om >> 24) & 1,
        "rhpis": (om >> 25) & 1,
        "lhp": (om >> 26) & 1,
        "rhp": (om >> 27) & 1,
        "lmix": (om >> 28) & 1,
        "rmix": (om >> 29) & 1,
        "ldac": (om >> 30) & 1,
        "rdac": (om >> 31) & 1,
    }


def audit(spi_path, audio_path, kernel_path, log_path, menu_path, watch_path):
    spi = verified(spi_path, SPI_HASH)
    audio = verified(audio_path, AUDIO_HASH)
    kernel = kernel_path.read_text(encoding="utf-8", errors="replace")
    verified(log_path, "99410ed82dc655aec6730002a4c421d8f4886cea17b646de7390b73a2db32fff")
    log = log_path.read_text(encoding="utf-8", errors="replace")
    menu = menu_path.read_text(encoding="utf-8", errors="replace")
    watch = watch_path.read_text(encoding="utf-8", errors="replace")

    method, method_addr = script_key(spi, "audio_para", "method")
    check(method == 1, "audio_para.method")
    check(method_addr == 0x9F7C, "method value address")
    check(b"hp_driver_need" not in spi, "hp_driver_need absent from SPI")
    uart_used, uart_addr = script_key(spi, "uart_para2", "uart_used")
    check((uart_used, uart_addr) == (1, 0x9DA8), "script model")

    # Missing hp_driver_need forces 1, then analog init and interface 1.
    sequence(audio, 0x780, 0xE28F1F7A, 0xE28F0F7D, 0xEF001800, 0xE3500000)
    sequence(audio, 0x79C, 0x158D3000, 0x1A000003)
    sequence(audio, 0x7B4, 0xE5823004)
    sequence(audio, 0x7D4, 0xEB001839)
    sequence(audio, 0x7F4, 0xE59F1190, 0xE5911004, 0xEA001902)
    check(audio[0x970:].startswith(b"hp_driver_need\0"), "hp_driver_need string")
    check(audio[0x980:].startswith(b"audio_para\0"), "audio_para string")

    # method read: failure forces 0; nonzero clears HPCOM and COMPTEN.
    sequence(audio, 0x6934, 0xE28F1E23, 0xE28F0F8D, 0xEF001800, 0xE3500000,
             0x13A00000, 0x158D0000, 0x1A000007)
    sequence(audio, 0x6958, 0x15940000, 0x13C00503, 0x15840000,
             0x15940000, 0x13C00602, 0x1A000001)
    sequence(audio, 0x6970, 0xE5940000, 0xE3800503, 0xE5840000)
    sequence(audio, 0x6984, 0xE3800301, 0xE5840000, 0xE5940000, 0xE3800302)
    sequence(audio, 0x69E4, 0xE3800902)
    sequence(audio, 0x69F4, 0xE3C0003F, 0xE380003B)
    # Play start sets headphone bits, selects DAC source, enables analog DACs.
    sequence(audio, 0x6FA0, 0xE3800302, 0xE5840000)
    sequence(audio, 0x6FB0, 0xE3800301, 0xE5840000)
    sequence(audio, 0x6FC0, 0xE3C00401, 0xE5840000)
    sequence(audio, 0x6FCC, 0xE3C00402, 0xE5840000)
    sequence(audio, 0x6FE8, 0xE3800101, 0xE5840000)
    sequence(audio, 0x6FF4, 0xE3800102, 0xE5840000)
    check(b"\x14\x86\x06\xcc" not in audio, "packed factory analog constant")

    check('SOC_DOUBLE("Headphone Playback Switch"' in kernel, "switch control")
    check("SUNIV_CODEC_OM_DACA_CTRL_LHPPAMUTE" in kernel, "left switch bit")
    check("SUNIV_CODEC_OM_DACA_CTRL_RHPPAMUTE, 1, 0)" in kernel, "switch invert 0")
    check('{ "HPCOM", NULL, "HPCOM Protection" }' in kernel, "HPCOM DAPM route")
    check("SUNIV_CODEC_OM_DACA_CTRL_HPCOM_CTL, 0x3, 0x3, 0" in kernel, "HPCOM on value")

    before = om_fields(0xCC068614)
    during = om_fields(0xCCE68614)
    stopped = om_fields(0xC0E68614)
    check(before == dict(hpvol=20, hppa=1, compten=0, hpcom=0, lhpis=0, rhpis=0,
                         lhp=1, rhp=1, lmix=0, rmix=0, ldac=1, rdac=1), "before fields")
    check(during["lhp"] == during["rhp"] == 1 and during["hpcom"] == 3
          and during["compten"] == 1 and during["hpvol"] == 20
          and during["lmix"] == during["rmix"] == 0
          and during["lhpis"] == during["rhpis"] == 0, "during fields")
    check(stopped["lhp"] == stopped["rhp"] == 0 and stopped["hpvol"] == 20, "shutdown fields")
    # The older model already treats bits 26/27 set as the unmuted headphone path.
    check(0xCCE68614 & 0xFF008000 == 0xCC008000, "unmuted model mask")
    check(0xC0E68614 & 0xFF008000 != 0xCC008000, "cleared switch fails unmuted mask")

    check("REGISTER readback OM_DACA=0xCC068614" in log, "factory analog readback")
    check("MIXER before-playback Headphone Playback Switch=On, On" in log, "switch before")
    check("MIXER during-playback Headphone Playback Switch=On, On" in log, "switch during")
    check("FIELDS during-playback dvol=43 dac_en=1 hpvol=20 hppa=1 compten=1 hpcom=3 "
          "lhpis=0 rhpis=0 lmute=1 rmute=1 ldac=1 rdac=1" in log, "during labels")
    check("REGISTER during-playback DAC_DPC=0x8002B000 OM_DACA=0xCCE68614" in log, "during regs")
    check("MIXER after-shutdown Headphone Playback Switch=Off, Off" in log, "switch shutdown")
    check("FIELDS after-shutdown dvol=43 dac_en=1 hpvol=20 hppa=1 compten=1 hpcom=3 "
          "lhpis=0 rhpis=0 lmute=0 rmute=0 ldac=1 rdac=1" in log, "shutdown labels")
    check("COMMAND tinymix -D 0 set Headphone Source Playback Route DAC" in log, "DAC route")
    check("AUX during-playback init=1 vol=23 mute=0" in log, "vol file 23")
    check("MIXER during-playback Headphone Playback Volume=20" in log, "hpvol stayed 20")
    first = log.split("AUDIO FUNCTIONAL playback stopped", 1)[0]
    check("VOLUME 21" not in first and "plan-vol-only" not in first, "no live apply during first tone")
    check(re.search(r"plan-vol --vol 20", first) is not None, "first restore vol 20")

    check("state=RUNNING hw_ptr=292 player=alive" in menu, "one running pointer")
    check("classification=FAILED" in menu, "ready failed")
    check("tap heard x=538 y=203 hit=notheard" in menu, "not heard")
    check("HARDWARE audio FAIL" in menu, "cabin fail")
    check(watch.strip().endswith("KNOB event2 REL_WHEEL value=-1 dir=cw vol=23"), "watch ended at 23")

    print("SPI audio_para.method=1 at", hex(method_addr))
    print("hp_driver_need is absent; failed read forces interface value 1")
    print("Headphone Playback Switch invert 0: On sets OM_DACA bits 26/27")
    print("0096 during-playback lmute=1 matches Headphone Playback Switch=On, On")
    print("0096 playback changed HPCOM 0/COMPTEN 0 to HPCOM 3/COMPTEN 1")
    print("0084 already held 0xCC068614 on the second silent tone")
    print("PCM duration remains one RUNNING sample; cabin sound FAIL stands")
    print("log", sha256(log_path.read_bytes()).hexdigest())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("spi", type=Path)
    parser.add_argument("audio", type=Path)
    parser.add_argument("kernel", type=Path)
    parser.add_argument("audio_log", type=Path)
    parser.add_argument("menu_log", type=Path)
    parser.add_argument("watch_log", type=Path)
    args = parser.parse_args()
    audit(args.spi, args.audio, args.kernel, args.audio_log, args.menu_log, args.watch_log)


if __name__ == "__main__":
    main()
