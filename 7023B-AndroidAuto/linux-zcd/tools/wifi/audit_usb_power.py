"""Inspect regular backup files only. No device access, mount or radio operation."""
import hashlib
from pathlib import Path
import re
import struct
import subprocess
import sys
import tarfile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "audio"))
from audit_factory_startup import module


def check(ok, message):
    if not ok:
        raise ValueError(message)


def verified(path, digest):
    check(path.is_file(), "regular file required")
    data = path.read_bytes()
    check(hashlib.sha256(data).hexdigest() == digest, path.name)
    return data


def audit(backup, saved, package):
    spi = verified(backup, "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    base = 0x607c
    for off, expected in [(0x66a4, ["usb_global_enable", "usbc_num", "mode"]),
                          (0x66cc, ["usb_enable", "usb_port_type", "usb_detect_type", "usb_scan_delay"])]:
        name, count, start = struct.unpack_from("<32sII", spi, off)
        fields = {}
        for i in range(count):
            key, pos, kind = struct.unpack_from("<32sII", spi, base+4*start+40*i)
            check(kind == 0x10001, "noninteger field")
            fields[key.rstrip(b"\0").decode()] = struct.unpack_from("<I", spi, base+4*pos)[0]
        check(list(fields) == expected, "USB pin inventory changed")
        print(name.rstrip(b"\0").decode(), fields)
    code, _ = module(spi[0x24400:], 0x1028, b"usb_host0.drv",
                     "d3c2ad86384553411fe6f1d6dc1c2357f3078d5666b2384355aac10fadbca5b5")
    for pc, field in [(0x8428,b"usb_id_gpio"), (0x843c,b"usb_det_vbus_gpio"),
                      (0x8450,b"usb_drv_vbus_gpio")]:
        ins, svc = struct.unpack_from("<II", code, pc)
        check(ins >> 12 == 0xe28f1 and svc == 0xef001800, "config lookup")
        shift = 2*((ins >> 8) & 15)
        addr = pc+8+(((ins & 255)*0x100000001 >> shift) & 0xffffffff)
        check(code[addr:].startswith(field+b"\0"), "GPIO name")
    boot = next((saved/"p2-boot/ostree").glob("buildroot-*"))
    verified(boot/"vmlinuz-6.18.42","99d704bae63bb15202296fa264e905314212e9b6daafa5bb05ae7cb40d43d508")
    dtb = verified(boot/"devicetree-6.18.42","5363cb7e06c15b240ee0179492c27c9e0f6f73eee67c20df9ae42d2db40203ac")
    tree = subprocess.check_output(["dtc","-q","-I","dtb","-O","dts"],input=dtb)
    for node in (b"usb@1c13000",b"phy@1c13400"):
        block = tree.split(node+b" {",1)[1].split(b"};",1)[0]
        check(b'status = "okay"' in block and b'vbus' not in block.lower(), "USB node")
        if node.startswith(b"usb"):
            check(b'dr_mode = "host"' in block, "host role")
    for log in sorted((saved/"p3").glob("ZCD*/[bm]*.log")):
        if log.name not in ("board-probe.log","menu.log"):
            continue
        hits = re.findall(rb"1-1 vid=22d9 pid=(276[59]) speed=480",log.read_bytes())
        if hits:
            print(log.parent.name, log.name, len(hits), "phone samples")
    kit = package/"zcd-wifi-0108.tar.gz"
    verified(kit,"56fccb71736770dd66631807fdf29a6463c534f4df2242d2ca80e609ccf0ad52")
    with tarfile.open(kit) as archive:
        def get(name):
            return archive.extractfile(name).read()
        done=set()
        for filename in get("lib/zcd-net/order").decode().splitlines():
            data=get("lib/zcd-net/"+filename)
            check(b"vermagic=6.18.42 " in data,filename)
            deps=re.search(rb"\x00depends=([^\x00]*)",data)[1].decode()
            check(not deps or set(deps.split(",")) <= done, filename)
            done.add(filename[:-3].replace("-","_"))
        check(b"alias=usb:v2357p012D" in get("lib/zcd-net/rtw88_8822bu.ko"),"USB ID")
        check(b"firmware=rtw88/rtw8822b_fw.bin" in get("lib/zcd-net/rtw88_8822b.ko")
              and get("lib/firmware/rtw88/rtw8822b_fw.bin"),"firmware")
    print("USB_HOST_AUDIT_OK modules",len(done),"VBUS voltage and available current UNKNOWN")


if __name__ == "__main__":
    audit(*map(Path,sys.argv[1:]))
