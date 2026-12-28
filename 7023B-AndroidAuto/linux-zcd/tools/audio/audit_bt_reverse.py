"""Read-only factory BT branch and 0100 speaker handoff replay."""
from pathlib import Path
from struct import unpack_from
import sys
from audit_factory_audio import calls, check, verified, word
from audit_power_pair import load_image
from audit_standby import sequence, bl_target

def factory(spi):
    _, d, a = load_image(spi)
    sequence(a, 0x12c7c, 0xe1f00000)
    sequence(a, 0x12354, 0xe59f1920, 0xe591063c, 0xe12fff30, 0xe1a04000,
             0xe3540001, 0x1a00000b)
    check(bl_target(0x12368, word(a, 0x12368)) == 0x1239c, "skip destination")
    for pc, slot, arg in [(0x12370,0x64c,0),(0x12380,0x628,1),(0x12390,0x600,0x50)]:
        check(dict(calls(a,slot))[pc] == arg, "BT switch branch")
    sequence(d, 0x63c, 0xe1f02c70)
    sequence(d, 0x644, 0xe1f02b98)
    sequence(d, 0x2b9c, 0xe59f4118)
    sequence(d, 0x2bf0, 0xe3a0300e, 0xe1a0200d, 0xe28f10c0, 0xe28f00c8,
             0xef001800, 0xe3500000, 0x1a000006, 0xe3a01001, 0xe1a0000d,
             0xef001000, 0xe5941000, 0xe3500000, 0xe5810004)
    sequence(d, 0x2cbc, 0xe1f2213c)
    check(d[0x2cc0:].startswith(b"reverse_det\0key_ic_para\0"), "config keys")
    sequence(d, 0x2c70, 0xe59f0044, 0xe92d4010, 0xe5900000, 0xe5900004,
             0xe3500000, 0x03e00000, 0x08bd8010, 0xe3a01000,
             0xef001008, 0xe3500000, 0x03a00001, 0x13a00000, 0xe8bd8010)
    f = spi[0x607c:]
    matches = []
    for i in range(word(f,0)):
        section,n,start = unpack_from("<32sII",f,16+40*i)
        if section.rstrip(b"\0") != b"key_ic_para":
            continue
        for j in range(n):
            key,value,kind = unpack_from("<32sII",f,4*start+40*j)
            if key.rstrip(b"\0") == b"reverse_det":
                matches.append((kind,unpack_from("<3I",f,4*value)))
    check(matches == [(0x40006,(5,11,0))], "reverse mapping")
    print("Slot 63C uses reverse_det PE11 handle. SVC 1008 result 0 maps to 1. Physical polarity unknown.")

def replay(folder):
    menu = verified(folder/"menu.log","3ec79c7e0210a47bada7f42eb893d160012753ecb605fad224d800619d09a33f")
    before, bt = menu.split(b"MENU BLUETOOTH START")
    ack = b"ack i2c 0x44 cmd "
    prior = [int(line.split()[-1],16) for line in before.splitlines() if line.startswith(ack)]
    check(prior[-5:] == [0x3f,0x9f,0xbf,0xdf,0xff], "last FM mute")
    check(ack not in bt and b"plan-bt" not in bt, "later processor activity")
    check(b"BT WINDOW play" in bt and b"BT WINDOW pause" in bt, "missing prompts")
    print("0100 last logged Aux writes before BT were full mute. No subsequent Aux ACK or BT plan logged.")

if __name__ == "__main__":
    factory(verified(Path(sys.argv[1]),"0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"))
    replay(Path(sys.argv[2]))
