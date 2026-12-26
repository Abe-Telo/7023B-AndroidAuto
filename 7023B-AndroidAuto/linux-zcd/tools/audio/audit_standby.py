"""Offline PE2 audit. Only evaluate arithmetic and memory accesses in a closed model."""
import argparse
from pathlib import Path
import re
from struct import unpack_from

from audit_factory_audio import check, verified, word

MASK = 0xffffffff
PE = 0xf1c20890


def sequence(blob, offset, *expected):
    for i, value in enumerate(expected):
        pc = offset + i * 4
        check(word(blob, pc) == value, f"unexpected ARM instruction at {pc:#x}")


def bl_target(pc, ins):
    imm = ins & 0xffffff
    if imm & 0x800000:
        imm -= 0x1000000
    return pc + 8 + imm * 4


def simulate(blob, start, end, seed, call=None):
    """Only the fixed, straight-line ARM blocks at the four identified sites."""
    regs = {}
    mem = {PE: seed, PE+28: seed, PE+16: seed}
    stores = []
    if call is not None:
        sequence(blob, call-8, 0xe3a01002, 0xe3a00005,
                 0xeb000000 | (((start-call-8)//4) & 0xffffff))
        regs.update({0: 5, 1: 2})
    for pc in range(start, end, 4):
        regs[15] = pc+8
        ins = word(blob, pc)
        rn, rd, rm = ins >> 16 & 15, ins >> 12 & 15, ins & 15
        if ins in (0xe92d4010, 0xe92d4030):
            continue  # no stack references in these blocks
        if ins == 0xe00c0093:
            regs[12] = regs[3]*regs[0]
            continue
        if ins == 0xe7b3e00e:
            regs[3] = (regs[3]+regs[14]) & MASK
            regs[14] = mem[regs[3]]
            continue
        if ins >> 20 in (0xe58, 0xe59):
            addr = regs[rn] + (ins & 4095)
            if ins >> 20 == 0xe59:
                regs[rd] = word(blob, addr) if rn == 15 else mem[addr]
            else:
                check(addr in mem, "unexpected store")
                mem[addr] = regs[rd]
                stores.append((addr, regs[rd]))
            continue
        check(ins >> 26 == 0x38 and not ins & (1 << 20), f"unsupported at {pc:#x}")
        op = ins >> 21 & 15
        if ins & (1 << 25):
            n = 2*(ins >> 8 & 15)
            b = ((ins & 255) * 0x100000001 >> n) & MASK
        else:
            kind = ins >> 5 & 3
            n = regs[ins >> 8 & 15] if ins & 16 else ins >> 7 & 31
            check(kind == 0 or (kind == 1 and n > 0), "unsupported shift")
            b = regs[rm] >> n if kind else regs[rm] << n
        a = 0 if op == 13 else regs[rn]
        regs[rd] = {2: a-b, 4: a+b, 12: a | b, 13: b, 14: a & ~b}[op] & MASK
    return stores


def audit(init, app, desk):
    sequence(init, 0x8a0, 0xe1700450)
    sequence(init, 0x464, 0x0a00000f)
    check(bl_target(0x464, word(init, 0x464)) == 0x4a8, "startup fallback")
    sequence(init, 0x4a8, 0xe3a01002, 0xe3a00005)
    check(bl_target(0x4b0, word(init, 0x4b0)) == 0x6ac, "startup call")
    sequence(init, 0x50c, 0xe5942620, 0xe3a01000, 0xe3a00082, 0xe12fff32)
    sequence(init, 0x9c78, 0xe5971628, 0xe3a00000, 0xe12fff31)
    sequence(init, 0x9c84, 0xe5971600, 0xe3a00043, 0xe12fff31)
    sequence(init, 0x9d1c, 0xe59f15b0, 0xe5910000, 0xe3c00c07, 0xe3800c01,
             0xe5810000, 0xe281101c, 0xe5910000, 0xe3c00030, 0xe3800020,
             0xe5810000, 0xe241100c, 0xe5910000, 0xe3c00004, 0xe5810000)
    sequence(init, 0x9d6c, 0xe5972620, 0xe3a01000, 0xe3a0009a, 0xe12fff32)
    sequence(init, 0x9d7c, 0xe5972620, 0xe3a01000, 0xe3a00098, 0xe12fff32)
    sequence(init, 0xa2d4, 0xf1c20890)
    sequence(app, 0x937b0, 0xe1f00000)
    sequence(app, 0x93a24, 0xe5901628, 0xe3a00000, 0xe12fff31)
    check(bl_target(0x93a58, word(app, 0x93a58)) == 0x418b8, "standby call")
    sequence(app, 0x93a90, 0xe3a01000, 0xe5902620, 0xe3a0009a, 0xe12fff32)
    sequence(app, 0x93aa4, 0xe5901600, 0xe3a00049, 0xe12fff31)
    sequence(app, 0x93cc4, 0xe59105e0, 0xe12fff30, 0xe3500043, 0x0a000057,
             0xe51f052c, 0xe3a01000, 0xe5902620, 0xe3a00099, 0xe12fff32)
    check(bl_target(0x93cd0, word(app, 0x93cd0)) == 0x93e34, "source 0x43 skip")
    check(bl_target(0x93cf0, word(app, 0x93cf0)) == 0x4196c, "restore call")
    sequence(app, 0x309bc, 0xe5901600, 0xe3a00042, 0xe12fff31)
    sequence(desk, 0x5e0, 0xe1f08280)
    sequence(desk, 0x600, 0xe1f08408)
    sequence(desk, 0x620, 0xe1f0d00c)
    sequence(desk, 0x628, 0xe1f0d8fc)
    sequence(desk, 0x8280, 0xe92d4010, 0xe3a0000a)
    sequence(desk, 0x828c, 0xe5d00002)
    sequence(desk, 0x8408, 0xe92d4070)
    sequence(desk, 0x8420, 0xe3540043)
    sequence(desk, 0x8470, 0xe5c04002)
    sequence(desk, 0xd914, 0xe3a00083)
    sequence(desk, 0xd974, 0xe3a00084)
    for name, blob, start, end, call, pull, level in (
        ("startup", init, 0x6ac, 0x738, 0x4b0, 1, 1),
        ("standby", app, 0x418b8, 0x41968, 0x93a58, 2, 0),
        ("conditional restore", app, 0x4196c, 0x41a20, 0x93cf0, 1, 1),
        ("shutdown", init, 0x9d1c, 0x9d54, None, 2, 0),
    ):
        for seed in (0, MASK, 0x37777755, 0x37707755, 0x1000,
                     *(1 << i for i in range(32))):
            result = simulate(blob, start, end, seed, call)
            check(result == [(PE, (seed & ~0x700) | 0x100),
                             (PE+28, (seed & ~0x30) | (pull << 4)),
                             (PE+16, (seed & ~4) | (level << 2))], name)
        print(f"{name}: PE2 mux=1 pull={pull} latch={level} (37 seeds)")


def config(spi):
    fex = spi[0x607c:]
    matches = []
    for i in range(word(fex, 0)):
        section, count, offset = unpack_from("<32sII", fex, 16+40*i)
        for j in range(count):
            key, value, kind = unpack_from("<32sII", fex, 4*offset+40*j)
            if kind >> 16 == 4:
                port, pin, mux = unpack_from("<3I", fex, value*4)
                if (port, pin) == (5, 2):
                    matches.append((section.rstrip(b"\0"), key.rstrip(b"\0"), mux))
    print("PE2 config entries", matches)
    check(matches == [(b"csi0_para", b"CSI0_PCK", 2)], "check CSI pin sharing")


def check_log(path, expected, label):
    raw = path.read_bytes()
    for key, value in ((b"PE_CFG0", expected), (b"PE_DAT", 0x1000)):
        values = re.findall(key + rb"=0x([0-9a-fA-F]+)", raw)
        check(values, label + " missing " + key.decode())
        check({int(x, 16) for x in values} == {value}, label + str(key))
    print(f"{label} live-or-saved mux={(expected >> 8) & 7}, DAT bit 2 clear")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("extracted", type=Path)
    parser.add_argument("backup", type=Path)
    parser.add_argument("--log-0093", type=Path)
    parser.add_argument("--log-0095", type=Path)
    args = parser.parse_args()
    apps = args.extracted / "apps"
    init = verified(apps / "init.axf.sec0.dec",
                    "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536")
    app = verified(apps / "app_root.axf.sec0.dec",
                   "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    desk = verified(args.extracted / "mod" / "desktop.mod.sec0.dec",
                    "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    audit(init, app, desk)
    config(verified(args.backup,
                    "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"))
    logs = {
        "0093": args.log_0093 or Path(__file__).resolve().parents[2] / "logs" / "0093-return" / "menu.log",
        "0095": args.log_0095 or Path(__file__).resolve().parents[2] / "logs" / "0095-return" / "menu.log",
    }
    expected = {"0093": 0x37707755, "0095": 0x37777755}
    for rev, path in logs.items():
        if path.is_file():
            check_log(path, expected[rev], rev)
        else:
            print(f"{rev} menu log not supplied; register check skipped")
    print("No electrical or MCU pin attribution.")


if __name__ == "__main__":
    main()
