#!/bin/bash
set -eu
cd /src
apt-get update -qq
apt-get install -y -qq gcc-arm-linux-gnueabi gcc python3 >/dev/null
set -eu
gcc -Wall -Wextra -o /tmp/font_test /src/font_test.c
/tmp/font_test
arm-linux-gnueabi-gcc -marm -mcpu=arm926ej-s -ffreestanding -fno-builtin \
  -fno-stack-protector -fno-pic -fno-pie -Os -Wall -Wextra -nostdlib -nostartfiles \
  -Wl,-T,/src/link.ld -Wl,--no-undefined -Wl,--build-id=none -Wl,-no-pie \
  start.S spl.c -o spl.elf
arm-linux-gnueabi-objcopy -O binary spl.elf spl.bin
arm-linux-gnueabi-nm -n spl.elf > spl.nm
python3 - <<'PY'
import struct
end = None
for line in open("spl.nm"):
    parts = line.split()
    if len(parts) >= 3 and parts[-1] == "_end":
        end = int(parts[0], 16)
if end is None or end > 0x4000:
    raise SystemExit("slot overflow end=%s" % end)
data = open("spl.bin", "rb").read()
size = (max(len(data), end) + 511) & ~511
if size > 16384:
    raise SystemExit("image %d exceeds 16 KiB" % size)
raw = bytearray(data + bytes(size - len(data)))
struct.pack_into("<I", raw, 12, 0x5F0A6C39)
struct.pack_into("<I", raw, 16, size)
total = 0
for i in range(0, size, 4):
    total = (total + struct.unpack_from("<I", raw, i)[0]) & 0xFFFFFFFF
struct.pack_into("<I", raw, 12, total)
words = set(struct.unpack_from("<%dI" % (size // 4), raw))
banned = (
    (0x01C19000, "usb"),
    (0x81700000, "uboot load"),
    (0x01C20890, "pe0-7 cfg"),
)
for bad, name in banned:
    if bad in words:
        raise SystemExit("forbidden word %s" % name)
need = (
    0x80100D11, 0xA7CEC942, 0x00570008, 0x00000FFF,
    0x80001000, 0x00020000, 0x80041010, 0x000031C0, 0x81000003,
    0x00FFFFFF, 0x01C20C00,
)
for word in need:
    if word not in words:
        raise SystemExit("missing factory word %08x" % word)
if raw[4:12] != b"eGON.BT0" or b"DRM31-20261216A" not in raw:
    raise SystemExit("header or build id missing")
if b"before size" in raw or b"dram_size" in raw:
    raise SystemExit("size probe text is in the image")
if b"STAGE FAIL" not in raw:
    raise SystemExit("stage failure text missing")
if b"RED KICK" in raw or b"GREEN LOAD" in raw or b"SPLIT" in raw or b"GREEN" in raw:
    raise SystemExit("old screen text is in the image")
if b"lcd white" in raw or b"drm04 done" in raw or b"drm05 done" in raw or b"drm06 done" in raw or b"drm07 done" in raw or b"drm09 done" in raw or b"drm10 done" in raw or b"drm11 done" in raw or b"drm12 done" in raw or b"drm13 done" in raw or b"drm14 done" in raw or b"drm15 done" in raw or b"drm16 done" in raw or b"spi span" in raw:
    raise SystemExit("old test text is in the image")
if 0x800001A0 in words or 0x800000A0 not in words:
    raise SystemExit("start delay is not the script value 10")
if 0x81002C03 not in words:
    raise SystemExit("video pll word missing")
if 0x042A0021 not in words:
    raise SystemExit("vertical timing word missing")
if 0x041A0021 in words:
    raise SystemExit("old 525-line timing is still present")
open("sram-drm31.img", "wb").write(raw)
print("checksum %08x size %d end %#x" % (total, len(raw), end))
PY
arm-linux-gnueabi-gcc -marm -mcpu=arm926ej-s -ffreestanding -fno-builtin \
  -fno-stack-protector -fno-pic -fno-pie -Os -Wall -Wextra -nostdlib -nostartfiles \
  -Wl,-T,/src/link-stage.ld -Wl,--no-undefined -Wl,--build-id=none -Wl,-no-pie \
  -Wl,-Map=stage2.map \
  stage2.c -o stage2.elf
arm-linux-gnueabi-objcopy -O binary stage2.elf stage2.bin
arm-linux-gnueabi-nm -n stage2.elf > stage2.nm
arm-linux-gnueabi-objdump -d stage2.elf > stage2.dis
python3 - <<'PY'
import re, struct, binascii
elf = open("stage2.elf", "rb").read()
if elf[:4] != b"\x7fELF":
    raise SystemExit("stage2 is not an ELF file")
entry = struct.unpack_from("<I", elf, 24)[0]
phoff = struct.unpack_from("<I", elf, 28)[0]
phentsize = struct.unpack_from("<H", elf, 42)[0]
phnum = struct.unpack_from("<H", elf, 44)[0]
loads = []
for i in range(phnum):
    off = phoff + i * phentsize
    p_type, p_offset, p_vaddr, p_paddr, p_filesz = struct.unpack_from("<IIIII", elf, off)
    if p_type == 1 and p_filesz:
        loads.append((p_vaddr, p_offset, p_filesz))
if not loads:
    raise SystemExit("stage2 has no load segment")
loads.sort()
load_at = loads[0][0]
script = open("link-stage.ld").read()
origin = int(re.search(r"\.\s*=\s*(0x[0-9A-Fa-f]+)\s*;", script).group(1), 16)
limit = int(re.search(r"_stage_end\s*<=\s*(0x[0-9A-Fa-f]+)", script).group(1), 16)
if entry != load_at or entry != origin or not (origin <= entry < limit):
    raise SystemExit("entry %#x load %#x linker %#x" % (entry, load_at, origin))
def sym_addr(name):
    for line in open("stage2.nm"):
        parts = line.split()
        if len(parts) >= 3 and parts[-1] == name:
            return int(parts[0], 16)
    raise SystemExit("symbol %s missing from nm" % name)
main_at = sym_addr("stage_main")
arrived_at = sym_addr("arrived")
if main_at != entry:
    raise SystemExit("stage_main %#x is not the ELF entry %#x" % (main_at, entry))
map_at = None
for line in open("stage2.map"):
    parts = line.split()
    if parts and parts[-1] == "stage_main":
        map_at = int(parts[0], 16)
        break
if map_at != entry:
    raise SystemExit("linker map stage_main %s is not the ELF entry %#x" % (map_at, entry))
dis = open("stage2.dis").read().splitlines()
labels = []
for line in dis:
    m = re.match(r"([0-9a-fA-F]+)\s+<([^>]+)>:", line)
    if m:
        labels.append((int(m.group(1), 16), m.group(2)))
if not labels or labels[0] != (entry, "stage_main"):
    raise SystemExit("disassembly does not start at stage_main")
body = []
seen = False
for line in dis:
    m = re.match(r"([0-9a-fA-F]+)\s+<([^>]+)>:", line)
    if m:
        if seen:
            break
        if m.group(2) == "stage_main" and int(m.group(1), 16) == entry:
            seen = True
        continue
    if seen:
        body.append(line)
first_bl = None
for line in body:
    m = re.search(r":\s+([0-9a-fA-F]{8})\s+bl\s+([0-9a-fA-F]+)\s+<([^>]+)>", line)
    if m:
        first_bl = (int(m.group(2), 16), m.group(3))
        break
if first_bl != (arrived_at, "arrived"):
    raise SystemExit("first call from stage_main is %s, not arrived" % (first_bl,))
bls = []
for line in body:
    m = re.search(r":\s+([0-9a-fA-F]{8})\s+bl\s+([0-9a-fA-F]+)\s+<([^>]+)>", line)
    if m:
        bls.append((int(m.group(2), 16), m.group(3)))
gate_at = sym_addr("open_dram_port")
if len(bls) < 2 or bls[1] != (gate_at, "open_dram_port"):
    raise SystemExit("second call from stage_main is %s, not open_dram_port" % (bls[1:][:1],))
data = open("stage2.bin", "rb").read()
file_word = struct.unpack_from("<I", elf, loads[0][1])[0]
bin_word = struct.unpack_from("<I", data, 0)[0]
if file_word != bin_word:
    raise SystemExit("raw binary does not start with the ELF entry instruction")
if len(data) == 0 or len(data) > 32768:
    raise SystemExit("stage2 size %d" % len(data))
if struct.pack("<I", 0x01C20100) not in data:
    raise SystemExit("stage2 is missing the display DRAM gate address")
dis_text = open("stage2.dis").read()
if "0x81000000" not in dis_text:
    raise SystemExit("stage2 is missing the CPU framebuffer address")
if "0x10000000" not in dis_text:
    raise SystemExit("stage2 is missing the active-high data-enable polarity")
if "0x18000000" in dis_text:
    raise SystemExit("stage2 still inverts data enable")
if dis_text.count("cr7, cr14, {1}") != 1:
    raise SystemExit("stage2 cache clean is missing or unrolled")
if "cr7, cr10, {4}" not in dis_text:
    raise SystemExit("stage2 is missing the write-buffer drain")
if "0x810bb800" not in dis_text:
    raise SystemExit("stage2 cache flush does not cover the framebuffer")
spl = open("spl.bin", "rb").read()
for word, name in ((origin, "linker origin"), (limit, "linker limit")):
    if struct.pack("<I", word) not in spl:
        raise SystemExit("boot image is missing the %s from the linker script" % name)
crc = binascii.crc32(data) & 0xFFFFFFFF
hdr = bytearray(512)
struct.pack_into("<IIII", hdr, 0, 0x32534D44, len(data), crc, entry)
nsec = (len(data) + 511) // 512
pack = hdr + data + bytes(nsec * 512 - len(data))
if len(pack) > 9 * 512:
    raise SystemExit("pack %d exceeds the 9 stage sectors" % len(pack))
open("stage2.pack", "wb").write(pack)
print("entry %08x stage_main %08x map %08x first-call arrived second-call open_dram_port" % (entry, main_at, map_at))
print("stage2 bytes %d crc %08x pack %d" % (len(data), crc, len(pack)))
PY
