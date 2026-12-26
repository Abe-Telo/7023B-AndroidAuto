"""Check factory display GPIO calls against the PE2 standby hypothesis, offline."""
import argparse
from collections import Counter
from hashlib import sha256
import re
from pathlib import Path
import struct

from audit_factory_audio import check, verified, word
from audit_standby import sequence

def modules(iso):
    # Input is the exact hash-checked MINFS image, not a general archive reader.
    fs = iso.index(b"MINFS")
    def walk(start,length):
        i = fs+start
        while i+20 <= fs+start+length:
            pos, size, orig, entry, flags, namesz, extra = struct.unpack_from("<III4H", iso, i)
            if entry < 20: break
            name = iso[i+20:i+20+namesz].decode()
            if flags & 1:
                yield from walk(pos,size)
            elif name.endswith((".drv",".mod")):
                for j in range(i+entry-extra,i+entry,32):
                    off,n,raw,span,base,kind,attr,codec=struct.unpack_from("<8I",iso,j)
                    if not n or base==0xffff0000: continue
                    data = iso[fs+pos+off:fs+pos+off+n]
                    if codec==2:
                        import lzma
                        check(data[0] == 0x5d, name)
                        filt = dict(id=lzma.FILTER_LZMA1, dict_size=int.from_bytes(data[1:5],"little"),
                                    lc=3, lp=0, pb=2)
                        decoder = lzma.LZMADecompressor(format=lzma.FORMAT_RAW, filters=[filt])
                        data = decoder.decompress(data[5:], max_length=raw)
                    check(len(data) == raw, name)
                    yield name,base,data
            i+=entry
    yield from walk(*struct.unpack_from("<II",iso,fs+8))


def calls(data, targets):
    """Aligned ARM B and BL only. Do not infer anything about indirect calls."""
    for pc in range(0, len(data)-3, 4):
        ins = word(data, pc)
        if ins >> 28 == 15 or (ins >> 25 & 7) != 5:
            continue
        delta = (ins & 0x7fffff) - (ins & 0x800000)
        target = pc+8+4*delta
        if target in targets:
            yield pc, target


def pins(data):
    for pc, target in calls(data, (0x18b4, 0x1d28, 0x1fb0)):
        check(pc >= 8, "missing GPIO arguments")
        bank, pin = word(data, pc-4), word(data, pc-8)
        check(bank >> 8 == 0xe3a000 and pin >> 8 == 0xe3a010, hex(pc))
        yield target, bank & 255, pin & 255


def display(iso):
    check(sha256(iso).hexdigest() ==
          "9bb4e5e8e810363b761f35230c089446088046966d4b20cb7f9c0758f5b3b678", "ramdisk")
    sections = list(modules(iso))
    hits = [(name, base+i) for name, base, data in sections
            for i in range(0, len(data)-3, 4)
            if word(data, i) in (0xf1c20800, 0x01c20800)]
    print(len(set(name for name, _, _ in sections)), "modules, PIO base literals", hits)
    check(hits == [("display.drv", 0xe03019a8)], "review PIO usages")
    d = next(data for _, base, data in sections if base == 0xe0300000)
    sequence(d, 0x195c, 0xe1c22114, 0xe1822114, 0xe5832000)
    sequence(d, 0x1dd0, 0xe1c22114, 0xe5832000)
    sequence(d, 0x205c, 0xe0035115, 0xe1a00135)
    found = list(pins(d))
    print("display GPIO calls", [(hex(t), b, p) for t,b,p in found])
    expected = [(0x18b4, 5, 12)] + [(0x1d28, 4, p) for p in range(1,20) if p != 12]
    check(found == expected + [(0x1d28, 5, 12)], "review display calls")


def branches(app, desktop):
    sequence(desktop, 0x40, 0xe1f08e20)
    sequence(desktop, 0x50, 0xe1f0924c, 0xe1f092fc)
    check(desktop[0x908c:0x909c] == b"b:\\DISP\\DISPLAY\0", "display path")
    sequence(desktop, 0x8e3c, 0xe28f0f92)
    sequence(desktop, 0x925c, 0xe24f0f76)
    sequence(desktop, 0x9304, 0xe24f0d0a)
    sequence(app, 0x93a6c, 0xe598011c, 0xe3500000, 0x1a000004,
             0xe51f12d0, 0xe5910054, 0xe12fff30)
    sequence(app, 0x93d30, 0xe597011c, 0xe3500000, 0x1a000005,
             0xe51f1594, 0xe5910040, 0xe12fff30, 0xe51f15a0, 0xe5910050, 0xe12fff30)
    sequence(desktop, 0x5e0, 0xe1f08280)
    sequence(desktop, 0x8284, 0xe3a0000a, 0xeb001153, 0xe5d00002)
    sequence(desktop, 0x600, 0xe1f08408)
    sequence(desktop, 0x8454, 0xe3a01004, 0xe1a00005, 0xeb001ace, 0xe3500000,
             0x1a000002, 0xe3a0000a, 0xeb0010da, 0xe5c04002)
    print("Conditional LCD branches and source cache verified")


def logs(root):
    if not root.is_dir():
        print("logs not supplied; register check skipped")
        return
    probe = root / "0081-ext" / "board-probe.log"
    paths = []
    if probe.is_file():
        paths.append(probe)
    paths.extend(sorted(root.glob("00*/menu.log")))
    if not paths:
        print("logs not supplied; register check skipped")
        return
    for path in paths:
        data = path.read_bytes()
        cfg = Counter((int(x,16) >> 8) & 7 for x in re.findall(rb"PE_CFG0=0x([0-9a-fA-F]+)", data))
        bit = Counter((int(x,16) >> 2) & 1 for x in re.findall(rb"PE_DAT=0x([0-9a-fA-F]+)", data))
        if cfg or bit:
            print(path.parent.name, "mux counts", dict(cfg), "DAT bit counts", dict(bit))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("extracted", type=Path)
    parser.add_argument("backup", type=Path)
    parser.add_argument("--logs", type=Path)
    args = parser.parse_args()
    spi = verified(args.backup, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    iso = (args.extracted / "ramdisk.iso").read_bytes()
    check(spi[316432:316432+len(iso)] == iso, "SPI ramdisk mismatch")
    display(iso)
    branches(verified(args.extracted / "apps/app_root.axf.sec0.dec",
                      "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b"),
             verified(args.extracted / "mod/desktop.mod.sec0.dec",
                      "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce"))
    logs(args.logs or Path(__file__).resolve().parents[2] / "logs")
    print("No electrical or MCU pin attribution.")
