"""Independent factory gain reconstruction. Reads saved files only."""
from __future__ import annotations

from collections import Counter
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
import sys

SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
AUDIO_HASH = "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550"
DESK_HASH = "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce"
APP_HASH = "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b"


def die(msg):
    raise SystemExit(msg)


def u32(buf, off):
    return unpack_from("<I", buf, off)[0]


def s32(value):
    value &= 0xFFFFFFFF
    return value - 0x100000000 if value & 0x80000000 else value


class Mem:
    def __init__(self):
        self.regions = []
        self.writes = []

    def add(self, base, blob):
        self.regions.append((base, bytearray(blob)))

    def locate(self, addr, size):
        for base, blob in self.regions:
            if base <= addr and addr + size <= base + len(blob):
                return blob, addr - base
        die(f"unmapped {addr:#x}+{size}")

    def read(self, addr, size):
        blob, off = self.locate(addr, size)
        return int.from_bytes(blob[off:off + size], "little")

    def write(self, addr, size, value):
        blob, off = self.locate(addr, size)
        blob[off:off + size] = int(value & ((1 << (8 * size)) - 1)).to_bytes(size, "little")
        self.writes.append((addr, size, value))


class ARM:
    def __init__(self, mem, base):
        self.mem = mem
        self.base = base
        self.r = [0] * 16
        self.n = self.z = self.c = self.v = 0
        self.steps = 0

    def cond(self, code):
        n, z, c, v = self.n, self.z, self.c, self.v
        return {
            0x0: z == 1,
            0x1: z == 0,
            0x2: c == 1,
            0x3: c == 0,
            0x4: n == 1,
            0x5: n == 0,
            0x6: v == 1,
            0x7: v == 0,
            0x8: c == 1 and z == 0,
            0x9: c == 0 or z == 1,
            0xA: n == v,
            0xB: n != v,
            0xC: z == 0 and n == v,
            0xD: z == 1 or n != v,
            0xE: True,
        }[code]

    def set_nz(self, value):
        value &= 0xFFFFFFFF
        self.n = 1 if value & 0x80000000 else 0
        self.z = 1 if value == 0 else 0
        return value

    def op2(self, ins):
        if ins & 0x02000000:
            imm = ins & 0xFF
            rot = ((ins >> 8) & 0xF) * 2
            if rot:
                imm = ((imm >> rot) | (imm << (32 - rot))) & 0xFFFFFFFF
            return imm
        rm = self.r[ins & 0xF]
        shift = (ins >> 7) & 0x1F
        typ = (ins >> 5) & 3
        if ins & 0x10:
            die(f"register shift not modeled {ins:#x}")
        if typ == 0:
            return (rm << shift) & 0xFFFFFFFF if shift else rm
        if typ == 1:
            return 0 if shift == 0 else (rm >> shift)
        if typ == 2:
            if shift == 0:
                return 0xFFFFFFFF if rm & 0x80000000 else 0
            return s32(rm) >> shift & 0xFFFFFFFF
        if shift == 0:
            return ((self.c << 31) | (rm >> 1)) & 0xFFFFFFFF
        return ((rm >> shift) | (rm << (32 - shift))) & 0xFFFFFFFF

    def step(self):
        pc = self.r[15]
        ins = self.mem.read(pc, 4)
        self.r[15] = (pc + 4) & 0xFFFFFFFF
        self.steps += 1
        if self.steps > 20000:
            die(f"step limit at {pc:#x}")
        cond = ins >> 28
        if cond == 0xF:
            die(f"unconditional extension {ins:#x}")
        if not self.cond(cond):
            return True
        # Branch / BL
        if (ins & 0x0E000000) == 0x0A000000:
            imm = ins & 0xFFFFFF
            if imm & 0x800000:
                imm -= 0x1000000
            target = (pc + 8 + imm * 4) & 0xFFFFFFFF
            if ins & 0x01000000:
                self.r[14] = (pc + 4) & 0xFFFFFFFF
            self.r[15] = target
            return True
        # BX
        if (ins & 0x0FFFFFF0) == 0x012FFF10:
            self.r[15] = self.r[ins & 0xF] & 0xFFFFFFFF
            return self.r[15] != 0xFFFFFFF0
        # Multiply must be recognized before data-processing, because both
        # use bits 27:26 clear and multiply sets bit 4.
        if (ins & 0x0FC000F0) == 0x00000090:
            rd = (ins >> 16) & 0xF
            rn = (ins >> 12) & 0xF
            rs = (ins >> 8) & 0xF
            rm = ins & 0xF
            result = (self.r[rm] * self.r[rs]) & 0xFFFFFFFF
            if ins & 0x00200000:
                result = (result + self.r[rn]) & 0xFFFFFFFF
            self.r[rd] = result
            return True
        # Data processing
        if (ins & 0x0C000000) == 0:
            opcode = (ins >> 21) & 0xF
            s = (ins >> 20) & 1
            rn = (ins >> 16) & 0xF
            rd = (ins >> 12) & 0xF
            rhs = self.op2(ins)
            left = self.r[rn]
            if rn == 15:
                left = (pc + 8) & 0xFFFFFFFF
            result = None
            write = True
            if opcode == 0x0:
                result = left & rhs
            elif opcode == 0x1:
                result = left ^ rhs
            elif opcode == 0x2:
                raw = left - rhs
                result = raw & 0xFFFFFFFF
                if s:
                    self.c = 1 if left >= rhs else 0
                    self.v = 1 if ((left ^ rhs) & (left ^ result) & 0x80000000) else 0
            elif opcode == 0x3:
                raw = rhs - left
                result = raw & 0xFFFFFFFF
                if s:
                    self.c = 1 if rhs >= left else 0
                    self.v = 1 if ((rhs ^ left) & (rhs ^ result) & 0x80000000) else 0
            elif opcode == 0x4:
                raw = left + rhs
                result = raw & 0xFFFFFFFF
                if s:
                    self.c = 1 if raw > 0xFFFFFFFF else 0
                    self.v = 1 if (~(left ^ rhs) & (left ^ result) & 0x80000000) else 0
            elif opcode == 0xA:
                raw = left - rhs
                result = raw & 0xFFFFFFFF
                self.c = 1 if left >= rhs else 0
                self.v = 1 if ((left ^ rhs) & (left ^ result) & 0x80000000) else 0
                self.set_nz(result)
                write = False
            elif opcode == 0xB:
                raw = left + rhs
                result = raw & 0xFFFFFFFF
                self.c = 1 if raw > 0xFFFFFFFF else 0
                self.v = 1 if (~(left ^ rhs) & (left ^ result) & 0x80000000) else 0
                self.set_nz(result)
                write = False
            elif opcode == 0xC:
                result = left | rhs
            elif opcode == 0xD:
                result = rhs
            elif opcode == 0xE:
                result = left & ~rhs
            elif opcode == 0xF:
                result = (~rhs) & 0xFFFFFFFF
            else:
                die(f"opcode {opcode:#x} at {pc:#x}")
            if write:
                if s:
                    self.set_nz(result)
                if rd == 15:
                    self.r[15] = result
                    return result != 0xFFFFFFF0
                self.r[rd] = result & 0xFFFFFFFF
            return True
        # Load/store immediate/register
        if (ins & 0x0C000000) == 0x04000000:
            load = ins & 0x00100000
            byte = ins & 0x00400000
            up = ins & 0x00800000
            pre = ins & 0x01000000
            writeback = ins & 0x00200000
            rn = (ins >> 16) & 0xF
            rd = (ins >> 12) & 0xF
            base = self.r[rn]
            if rn == 15:
                base = (pc + 8) & 0xFFFFFFFF
            if ins & 0x02000000:
                rm = ins & 0xF
                shift = (ins >> 7) & 0x1F
                typ = (ins >> 5) & 3
                if ins & 0x10:
                    die(f"register shift offset at {pc:#x}")
                off = self.r[rm]
                if typ == 0:
                    off = (off << shift) & 0xFFFFFFFF
                elif typ == 1:
                    off = 0 if shift == 0 else off >> shift
                else:
                    die(f"unsupported offset shift at {pc:#x}")
            else:
                off = ins & 0xFFF
            addr = (base + off) if up else (base - off)
            use = addr if pre else base
            size = 1 if byte else 4
            if load:
                value = self.mem.read(use, size)
                if rd == 15:
                    self.r[15] = value
                else:
                    self.r[rd] = value
            else:
                self.mem.write(use, size, self.r[rd])
            if (not pre) or writeback:
                self.r[rn] = addr & 0xFFFFFFFF
            return True
        # LDM/STM
        if (ins & 0x0E000000) == 0x08000000:
            load = ins & 0x00100000
            up = ins & 0x00800000
            pre = ins & 0x01000000
            writeback = ins & 0x00200000
            rn = (ins >> 16) & 0xF
            regs = [i for i in range(16) if ins & (1 << i)]
            addr = self.r[rn]
            if not up:
                addr -= 4 * len(regs)
            elif pre:
                addr += 4
            for i in regs:
                if load:
                    self.r[i] = self.mem.read(addr, 4)
                else:
                    self.mem.write(addr, 4, self.r[i] if i != 15 else pc + 8)
                addr += 4
            if writeback:
                if up and not pre:
                    self.r[rn] = self.r[rn] + 4 * len(regs)
                elif up and pre:
                    self.r[rn] = self.r[rn] + 4 * len(regs)
                elif not up and pre:
                    self.r[rn] = self.r[rn] - 4 * len(regs)
                else:
                    self.r[rn] = self.r[rn] - 4 * len(regs)
            if load and (ins & (1 << 15)):
                return self.r[15] != 0xFFFFFFF0
            return True
        die(f"unhandled {ins:#x} at {pc:#x}")


    def call(self, entry, regs, lr=0xFFFFFFF0):
        for i, value in regs.items():
            self.r[i] = value & 0xFFFFFFFF
        self.r[14] = lr
        self.r[15] = entry
        self.r[13] = 0x00070000
        while self.r[15] != lr:
            if not self.step():
                break
        return self.r[0]


def map_volume(audio, packed, request, custom=0, logical=30, hardware=59):
    mem = Mem()
    mem.add(0xE0600000, audio)
    mem.add(0xE060FF7C, packed[0x6964:0x6964 + 0x184])
    mem.add(0x00060000, b"\x00" * 0x20000)
    mem.add(0xE0610100, b"\x00" * 0x200)
    # Volume object used by 0x814. Field +0xC4 stays zero.
    obj = 0x00061000
    cfg = 0xE060FF80
    # Initialized DATA already holds flag 0 and limits 30/59.
    # Do not rewrite those words. Optional custom flag is the only override.
    if custom:
        mem.write(cfg, 1, custom)
    if (logical, hardware) != (30, 59):
        mem.write(cfg + 8, 4, logical)
        mem.write(cfg + 12, 4, hardware)
    mem.write(0xE060FF7C, 4, obj)
    mem.write(obj + 0xC4, 1, 0)
    cpu = ARM(mem, 0)
    # 0x814 is the interface volume entry. Stop before analog write at 0x7A28.
    seen = {}

    def step_until_ramp():
        cpu.r[0] = 1
        cpu.r[1] = request
        cpu.r[2] = 1
        cpu.r[14] = 0xFFFFFFF0
        cpu.r[15] = 0xE0600814
        cpu.r[13] = 0x00070000
        while cpu.r[15] not in (0xFFFFFFF0, 0xE0607A28):
            if cpu.r[15] == 0xE0600608 and request == 15:
                seen["enter"] = (cpu.r[0], cpu.r[1], cpu.r[2], cpu.r[4], cpu.r[6])
            if cpu.r[15] == 0xE06008C4:
                seen["hpvol"] = cpu.r[1]
                if request == 15:
                    print("trace15", seen, "r0", cpu.r[0], "r1", cpu.r[1], "r4", cpu.r[4])
                return cpu.r[1]
            cpu.step()
        if request == 15:
            print("trace15 exit", hex(cpu.r[15]), "r0", cpu.r[0], "r1", cpu.r[1], seen)
        seen["hpvol"] = cpu.r[1]
        return cpu.r[1]

    return step_until_ramp()


def dump_words(blob, start, count, label):
    print(label)
    for i in range(count):
        off = start + 4 * i
        print(f"  {off:#x} {u32(blob, off):08x}")


def find_imm(blob, imm, window=8):
    hits = []
    target = 0xE3A00000 | (imm & 0xFF)
    # Accept any Rd / Rn form of MOV/CMP with this immediate.
    for off in range(0, len(blob) - 4, 4):
        ins = u32(blob, off)
        if (ins & 0x0FE00000) in (0x03A00000, 0x03500000) and (ins & 0xFF) == imm and not (ins & 0xF00):
            hits.append(off)
        elif (ins & 0x0FF00000) == 0x03500000 and (ins & 0xFF) == imm:
            hits.append(off)
    return hits


def scan_ioctl_calls(name, blob):
    found = {110: [], 112: [], 117: [], 25: []}
    for off in range(0, len(blob) - 4, 4):
        ins = u32(blob, off)
        if (ins & 0x0FE00000) != 0x03A00000:
            continue
        imm = ins & 0xFF
        rot = (ins >> 8) & 0xF
        if rot:
            continue
        if imm in found:
            found[imm].append(off)
    print(name, {k: [hex(x) for x in v[:12]] for k, v in found.items()},
          {k: len(v) for k, v in found.items()})


def settings_body(spi, base):
    boot = spi[base:base + 512]
    bps = unpack_from("<H", boot, 11)[0]
    reserved = unpack_from("<H", boot, 14)[0]
    fats = boot[16]
    root_ents = unpack_from("<H", boot, 17)[0]
    fatsz = unpack_from("<H", boot, 22)[0]
    fat = spi[base + reserved * bps:base + (reserved + fatsz) * bps]
    root = base + (reserved + fats * fatsz) * bps
    data = root + root_ents * 32
    cluster = unpack_from("<H", spi, root + 26)[0]
    size = unpack_from("<I", spi, root + 28)[0]
    blob = bytearray()
    while cluster < 0xFF8:
        pos = data + (cluster - 2) * bps
        blob.extend(spi[pos:pos + bps])
        pair = unpack_from("<H", fat, cluster + cluster // 2)[0]
        cluster = (pair >> 4) if cluster & 1 else (pair & 0x0FFF)
    return blob[4:size]


def main():
    spi_path, extracted = Path(sys.argv[1]), Path(sys.argv[2])
    spi = spi_path.read_bytes()
    if sha256(spi).hexdigest() != SPI_HASH:
        die("SPI hash mismatch")
    audio = (extracted / "drv/audio.drv.sec0.dec").read_bytes()
    desk = (extracted / "mod/desktop.mod.sec0.dec").read_bytes()
    app = (extracted / "apps/app_root.axf.sec0.dec").read_bytes()
    packed = (extracted / "drv/audio.drv").read_bytes()
    if sha256(audio).hexdigest() != AUDIO_HASH:
        die("audio hash")
    if sha256(desk).hexdigest() != DESK_HASH:
        die("desktop hash")
    if sha256(app).hexdigest() != APP_HASH:
        die("app hash")

    dump_words(audio, 0x814, 20, "audio 0x814")
    dump_words(audio, 0x11C4, 28, "audio 0x11C4")
    dump_words(audio, 0x7A28, 16, "audio 0x7A28")
    dump_words(audio, 0x7B18, 32, "audio 0x7B18")
    dump_words(audio, 0xA4C, 16, "audio 0xA4C")
    dump_words(audio, 0x7B0, 8, "audio 0x7B0")
    dump_words(audio, 0x2140, 28, "audio CTRL dispatch")
    dump_words(desk, 0xD6A8, 24, "desk 0xD6A8")
    dump_words(desk, 0xD624, 32, "desk 0xD624")
    dump_words(desk, 0xD758, 40, "desk 0xD758")
    dump_words(desk, 0xD898, 20, "desk 0xD898")
    dump_words(desk, 0xC5AC, 60, "desk settings loader")
    dump_words(app, 0x5880, 16, "app 0x5880")
    dump_words(app, 0x2DC8, 48, "app 0x2DC8")
    dump_words(app, 0xE7E8, 32, "app 0xE7E8")
    dump_words(app, 0xF470, 24, "app 0xF470")
    dump_words(app, 0xF570, 16, "app 0xF570")
    dump_words(audio, 0x990, 8, "audio literals")
    dump_words(desk, 0xD8E8, 16, "desk after mute helper")
    dump_words(app, 0x808C0, 16, "app 0x808C0")
    dump_words(app, 0x85990, 16, "app 0x85990")

    print("initialized limits", [u32(packed, 0x6964 + 4 * i) for i in range(8)])
    body = settings_body(spi, 0x7E0000)
    print("record0 words", [u32(body, 0x2C + 4 * i) for i in range(8)])
    print("record secondary words", [u32(body, 0x2498 + 4 * i) for i in range(8)])
    print("record10 bytes", body[0x2470:0x2470 + 16].hex())

    mapped = []
    for request in range(61):
        mapped.append(map_volume(audio, packed, request))
    print("ARM MAP", mapped)
    expected = [0] + [2 * min(v, 30) - 1 for v in range(1, 61)]
    print("ARM matches 2*min-1", mapped == expected)

    # Custom table path, if the initialized flag is forced on in memory only.
    table_probe = map_volume(audio, packed, 15, custom=1)
    print("custom-flag probe request 15", table_probe)

    for name, blob in (
        ("audio", audio),
        ("desktop", desk),
        ("app_root", app),
    ):
        scan_ioctl_calls(name, blob)

    extra = extracted
    for path in sorted(extra.rglob("*.dec")):
        if path.name in {
            "audio.drv.sec0.dec",
            "desktop.mod.sec0.dec",
            "app_root.axf.sec0.dec",
        }:
            continue
        blob = path.read_bytes()
        hits = []
        for imm in (110, 112, 117):
            found = []
            for off in range(0, len(blob) - 4, 4):
                ins = u32(blob, off)
                if (ins & 0x0FE00000) == 0x03A00000 and (ins & 0xFF) == imm and ((ins >> 8) & 0xF) == 0:
                    found.append(off)
            if found:
                hits.append((imm, [hex(x) for x in found[:8]], len(found)))
        if hits:
            print("override scan", path.relative_to(extra), hits)

    # DVOL write selector 0xFF and PLAY volume restore sites.
    dump_words(audio, 0x7D20, 12, "audio DVOL candidate")
    dump_words(audio, 0x4328, 12, "audio PLAY restore")
    dump_words(audio, 0x4674, 12, "audio PLAY restore 2")
    dump_words(audio, 0x6D10, 8, "audio DVOL clear")
    def bl_target(pc, ins):
        imm = ins & 0xFFFFFF
        if imm & 0x800000:
            imm -= 0x1000000
        return pc + 8 + imm * 4

    print("desktop callers")
    for target in (0xD6A8, 0xD624, 0xD758, 0xD770, 0xD7D0, 0xD898, 0xD8C4, 0xC5AC):
        hits = []
        for off in range(0, len(desk) - 4, 4):
            ins = u32(desk, off)
            if (ins & 0x0F000000) == 0x0B000000 and bl_target(off, ins) == target:
                hits.append(hex(off))
        print(hex(target), hits[:20], "n", len(hits))
    print("audio callers of 0x11C4 and selector 0xFF")
    hits = []
    for off in range(0, len(audio) - 4, 4):
        ins = u32(audio, off)
        if (ins & 0x0F000000) == 0x0B000000 and bl_target(off, ins) == 0x11C4:
            hits.append(hex(off))
    print("11C4", hits)
    ff = []
    for off in range(0, len(audio) - 4, 4):
        ins = u32(audio, off)
        if (ins & 0x0FE00000) == 0x03A00000 and (ins & 0xFF) == 0xFF and ((ins >> 8) & 0xF) == 0:
            ff.append(hex(off))
    print("mov imm 0xFF", ff[:30], "n", len(ff))
    print("ANALYSIS_OK")


if __name__ == "__main__":
    main()
