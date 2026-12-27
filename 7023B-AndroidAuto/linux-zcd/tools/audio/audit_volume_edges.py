"""Bounded, offline replay of the factory volume step handlers. No device I/O."""
from itertools import product
from pathlib import Path
import sys

from audit_factory_audio import check, trace_gate, verified, word
from audit_factory_startup import module
from audit_standby import bl_target, sequence


def step(app, desk, up, levels, alt, inhibit, accepted):
    """Interpret only these two ARM paths. Trap every desktop call in memory.

    Hold selector and inhibit fixed throughout. accepted models whether the
    AuxDevice call reaches the cache update, not a physical acknowledgement.
    """
    pc = 0x3dc68 if up else 0x3dbf8
    regs = {}
    cache = list(levels)
    events = []
    field = None
    cmp = None
    for _ in range(48):
        ins = word(app, pc)
        at = pc
        pc += 4
        if ins in (0xe92d4010, 0xe1a04000):
            continue
        if ins == 0xe8bd8010:
            return tuple(cache), events
        if ins & 0xffff0000 == 0xe59f0000:
            regs[(ins >> 12) & 15] = word(app, at+8+(ins & 4095))
        elif ins in (0xe59105e4, 0xe5901628, 0xe5921604):
            check(regs[(ins >> 16) & 15] == 0xe1f00000, "desktop literal")
            regs[(ins >> 12) & 15] = word(desk, ins & 4095)
        elif ins in (0xe12fff30, 0xe12fff31):
            target = regs[ins & 15]
            if target == 0xe1f08294:
                regs[0] = cache[alt]
            elif target == 0xe1f084a0:
                events.append(("level", regs[0]))
                if accepted:
                    cache[alt] = min(regs[0], 39)
                regs[0] = 0
            elif target == 0xe1f0d8fc:
                decision = trace_gate(desk, regs[0], inhibit, cache, alt)
                events.append(("request", regs[0], decision))
                regs[0] = 0
            else:
                raise ValueError(f"unhandled call at {at:#x}")
            regs.pop(1, None)
            regs.pop(2, None)
        elif ins == 0xe2400001:
            regs[0] -= 1
        elif ins == 0xe2800001:
            regs[0] += 1
        elif ins == 0xe1a00800:
            regs[0] = (regs[0] << 16) & 0xffffffff
        elif ins == 0xe1a00840:
            regs[0] = ((regs[0] ^ 0x80000000) - 0x80000000) >> 16
        elif ins == 0xe1c401b4:
            field = regs[0] & 0xffff
        elif ins == 0xe1d401f4:
            regs[0] = (field ^ 0x8000) - 0x8000
        elif ins in (0xe1d401b4, 0xe1d421b4):
            regs[(ins >> 12) & 15] = field
        elif ins == 0xe20200ff:
            regs[0] = regs[2] & 255
        elif ins >> 8 == 0xe35000:
            cmp = regs[0] - (ins & 255)
        elif ins >> 8 == 0xe3a000:
            regs[0] = ins & 255
        elif ins >> 24 in (0x1a, 0xaa, 0xda):
            if {0x1a: cmp != 0, 0xaa: cmp >= 0, 0xda: cmp <= 0}[ins >> 24]:
                pc = bl_target(at, ins)
        else:
            raise ValueError(f"unexpected instruction at {at:#x}")
    raise ValueError("step did not return")


def audit(app, d):
    sequence(app, 0x3bf54, 0xeb000743)
    sequence(app, 0x3bf68, 0xeb000722)
    sequence(d, 0x8298, 0xe3a0000a, 0xeb00114e, 0xe1a04000, 0xeb000274,
             0xe3500001, 0x15d40000, 0x05d40001)
    sequence(d, 0x84b8, 0xe3540027, 0x83a04027, 0xe1a02004, 0xe3a03000,
             0xe3a01005, 0xe1a00005, 0xeb001ab1, 0xe3500000, 0x1a000006)
    sequence(d, 0x84dc, 0xe3a0000a, 0xeb0010bd, 0xe1a06000, 0xeb0001e3,
             0xe3500001, 0x15c64000, 0x05c64001)
    count = 0
    for old, up, alt, inhibit, ok in product(range(40), range(2), range(2), range(2), range(2)):
        levels = [18, 23]
        levels[alt] = old
        after, events = step(app, d, up, levels, alt, inhibit, ok)
        new = max(0, min(39, old + (1 if up else -1)))
        expected = [("level", new)]
        if up and old == 0:
            expected.insert(0, ("request", 1, 0x83))
            expected.append(("request", 1, 0x84 if ok and not inhibit else 0x83))
        elif not up and new == 0:
            expected.insert(0, ("request", 0, 0x83))
        if ok:
            levels[alt] = new
        check(events == expected and after == tuple(levels), f"step mismatch {count}")
        count += 1
    print(count, "step cases matched. Output is symbolic, no hardware writes.")
    for old, up, inhibit, ok in ((0,1,0,1), (0,1,1,1), (0,1,0,0), (1,0,0,1), (20,1,0,1)):
        print(f"old={old} up={up} inhibit={inhibit} cache_update={ok}",
              step(app, d, up, (old, 23), 0, inhibit, ok)[1])
    # A different UI path sets the volume FIRST, then requests OFF or ON.
    sequence(app, 0x3d3ac, 0xe1f00000)
    sequence(app, 0x3d3c4, 0x734)
    sequence(app, 0x3ccd0, 0xe59f26d4, 0xe5921604, 0xe12fff31, 0xe59f06e0,
             0xe19000f4, 0xe3500000, 0x1a000004, 0xe59f06b8, 0xe5901628,
             0xe3a00000, 0xe12fff31, 0xea0000bf, 0xe59f06bc, 0xe19000f4,
             0xe3500001, 0xba0000bb, 0xe59f0694, 0xe5901628, 0xe3a00001, 0xe12fff31)
    print("Separate direct-level path requests ON after positive level.")


if __name__ == "__main__":
    fs = verified(Path(sys.argv[1]),
                  "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")[0x24400:]
    app, _ = module(fs, 0x438, b"app_root.axf",
                    "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    desk, _ = module(fs, 0x1228, b"desktop.mod",
                     "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    audit(app, desk)
