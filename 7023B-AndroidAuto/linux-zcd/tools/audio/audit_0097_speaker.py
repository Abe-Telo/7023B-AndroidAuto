"""Inspect the saved PC copy of 0097 p2. No mount, device access or image writes."""
from hashlib import sha256
from pathlib import Path
import stat
import re
import struct
import subprocess
import sys
import tempfile
import zlib


BOOT = "/boot/ostree/buildroot-d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf/"
NODE = "/soc/codec@1c23c00"


def require(condition, message):
    if not condition:
        raise ValueError(message)


def inspect_kernel(kernel):
    require(sha256(kernel).hexdigest() ==
            "99d704bae63bb15202296fa264e905314212e9b6daafa5bb05ae7cb40d43d508", "kernel")
    image = zlib.decompress(kernel[27605:], 31)

    def words(offset, *values):
        actual = struct.unpack_from("<" + "I" * len(values), image, offset)
        require(actual == values, f"ARM image mismatch at {offset:#x}")

    # Uncompressed Image offsets, kernel virtual base 0xc0008000.
    words(0x4d334c, 0xc0729766, 0xc07a90f4, 0xc07a922c, 0xc072977a)
    require(image.startswith(b"F1C100s Audio Codec\0", 0x721766), "card")
    words(0x7a122c + 5 * 0xb4 + 4, 0xc072898e)
    require(image.startswith(b"Speaker\0", 0x72098e), "speaker")
    words(0x7a15f4, 6, 0xc04db1bc)  # event flags and callback
    words(0x4d41e4, 0xc0729950)
    require(image.startswith(b"allwinner,pa\0", 0x721950), "PA lookup")
    # GPIO setter, on-event check, mov r0,#700 and msleep.
    words(0x4d31dc, 0xebf855e4, 0xe3540000, 0x0a000001, 0xe3a00faf, 0xebee7623)
    words(0x7a30d0, 0xc0729d37, 0, 0xc0729d3d)
    require(image.startswith(b"HPCOM\0HPCOM Protection\0", 0x721d37), "supplies")
    words(0x7a3cd0, 0x20, 22, 3, 3, 0)
    words(0x7a3c1c, 0x20, 21)


def main(saved):
    require(stat.S_ISREG(saved.stat().st_mode) and saved.suffix == ".ext4", "PC image required")
    require(saved.stat().st_size == 536870912, "p2 size")
    digest = sha256()
    with saved.open("rb") as src:
        for block in iter(lambda: src.read(1048576), b""):
            digest.update(block)
    require(digest.hexdigest() ==
            "8bca92dc48f4bbab2d1dc18c102ec3d05a03a89f476d230f0975ab93912d889c", "p2")

    def read(name):
        return subprocess.check_output(["debugfs", "-R", "cat " + BOOT + name, saved])

    inspect_kernel(read("vmlinuz-6.18.42"))
    dtb = read("devicetree-6.18.42")
    require(sha256(dtb).hexdigest() ==
            "5363cb7e06c15b240ee0179492c27c9e0f6f73eee67c20df9ae42d2db40203ac", "dtb")
    with tempfile.TemporaryDirectory() as tmp:
        path = Path(tmp) / "saved.dtb"
        path.write_bytes(dtb)
        props = subprocess.check_output(["fdtget", "-p", path, NODE], text=True).split()
        require(not any(p in props for p in ("allwinner,pa", "allwinner,pa-gpio", "allwinner,pa-gpios")),
                "PA GPIO present")
        # Include numeric phandles. A string search for PE2 alone misses GPIO consumers.
        dts = subprocess.check_output(["dtc", "-q", "-I", "dtb", "-O", "dts", path], text=True)
        require('"PE2"' not in dts and "gpio-hog;" not in dts, "pin or hog changed")
        controller = re.findall(r"[^{}]*gpio-controller;[^{}]*", dts)
        require(len(controller) == 1 and "phandle = <0x13>" in controller[0]
                and "#gpio-cells = <0x03>" in controller[0], "PIO controller")
        expected = {"knob_pf": [5, 4, 5, 5], "knob_pe": [4, 10, 4, 9]}
        consumers = re.findall(r"^\s*([\w,.-]*gpios?)\s*=", dts, re.M)
        require(consumers == ["gpios", "gpios"], "unexpected GPIO references")
        for name, pins in expected.items():
            node = "/soc/" + name
            require(subprocess.check_output(["fdtget", path, node, "compatible"],
                                            text=True).strip() == "rotary-encoder", name)
            cells = subprocess.check_output(["fdtget", "-t", "u", path, node, "gpios"],
                                            text=True).split()
            require(list(map(int, cells)) == [19, *pins[:2], 0, 19, *pins[2:], 0], name)
        routes = subprocess.check_output(
            ["fdtget", "-t", "s", path, NODE, "allwinner,audio-routing"], text=True)
        require(routes.strip() == "Headphone HP Headphone HPCOM Speaker HP MIC Mic", "routes")
    print("Explicit GPIO consumers: knob_pf PF4/PF5, knob_pe PE10/PE9. No PE2 pin group or GPIO hog.")
    print("0097 Speaker <- HP, no codec PA GPIO assigned, power-on sleep 700 ms")
    print("Headphone <- HPCOM <- HPCOM Protection, OM_DACA mask 0x00E00000")
    print("Electrical output, A5 ownership and physical amplifier enable unknown")


if __name__ == "__main__":
    main(Path(sys.argv[1]))
