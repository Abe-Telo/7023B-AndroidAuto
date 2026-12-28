"""Compare a local SPI backup with the host-built frame library and saved logs only."""
from argparse import ArgumentParser
from ctypes import CDLL, c_int, c_size_t, c_ubyte, c_void_p, create_string_buffer
from hashlib import sha256
from pathlib import Path
from subprocess import run
from tempfile import TemporaryDirectory
from audit_uart_inventory import EXPECTED, SPI, UART, module, require, word


def verify_factory(spi):
    require(sha256(spi).hexdigest() == SPI, "SPI hash")
    require(spi[0x2840c:].startswith(b"ZCD7106-6925C-V2.0\0"), "platform")
    u, _ = module(spi[316432:572432], 0xa14, b"uart_com.drv", UART)
    k, _ = module(spi[316432:572432], 0x468, b"key_ic.drv",
                  "d9b830883d15ce3993b9c0918558e5ddcbefe7217ca74975eefee5371de65268")
    a, _ = module(spi[0x24400:], 0x438, b"app_root.axf",
                  "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")

    def check(code, pc, *words):
        for i, value in enumerate(words):
            off = pc + 4*i
            require(word(code, off) == value, f"instruction mismatch {off:x}")

    check(u, 0x15e4, 0xe5c512a9)
    check(k, 0x1320, 0xe35c001b, 0x05d02001, 0x05c12004, 0x05d00002, 0x05c10005)
    check(k, 0xc0, 0xe3510013, 0x05d40005, 0x05d41004, 0x01800401)
    check(a, 0x8fffc, 0xe3a01013, 0xe1a00009, 0xeb002170, 0xe1a08800, 0xe1a08828)
    check(a, 0x90018, 0xe20830ff, 0xe1a02448, 0xe28f1f5d, 0xe28d0060, 0xeb0024f5)
    require(a[0x9018c:].startswith(b"b:\\input\\key_ic\0V%02d.%02d\0"), "display")
    check(u, 0x7a4, 0xe5d002a9, 0xe20000bf, 0xe3500081, 0x13500082)
    check(u, 0x2acc, 0xebfff733, 0xe3500000, 0x128f0f4a, 0x1a000003)
    require(u[0x2ad4+8+0x128:].startswith(b"f:\\hsn_6925.bfu\0"), "family string")
    check(u, 0x2814, 0xe3a01055, 0xe5c01000, 0xe3a010aa, 0xe5c01001,
          0xe3a01001, 0xe5c01002, 0xe5c05003, 0xe3a01002, 0xe5c06004,
          0xe7d02001, 0xe2811001, 0xe20110ff, 0xe0822004, 0xe3510005,
          0xe20240ff, 0x3afffff8, 0xe2641000, 0xe5c01005, 0xebfffe3a)
    print("SPI version display, family selector and one-byte builder verified")


def compare(lib, root):
    lib.zcd_mcu_build.argtypes = [c_ubyte, c_void_p, c_ubyte, c_void_p, c_size_t]
    lib.zcd_mcu_build.restype = c_size_t
    lib.zcd_mcu_checksum_ok.argtypes = [c_void_p, c_size_t]
    lib.zcd_mcu_checksum_ok.restype = c_int
    buf = create_string_buffer(260)

    def verify(packet):
        require(lib.zcd_mcu_checksum_ok(packet, len(packet)), "C validation")
        n = lib.zcd_mcu_build(packet[3], packet[4:-1], packet[2], buf, len(buf))
        require(buf.raw[:n] == packet, "C serialization")

    # Arithmetic model of U2814..U285C. No serial transport is linked.
    for cmd in range(256):
        for value in range(256):
            verify(bytes((85, 170, 1, cmd, value, (-1-cmd-value) & 255)))
    total = 0
    for rev, expected in EXPECTED.items():
        path, = root.glob(f"ZCD7106-*-{rev}/mcu-svc-rx.bin")
        data = path.read_bytes()
        i = count = 0
        while i < len(data):
            require(len(data)-i >= 5, "short capture")
            n = data[i+2]+5
            verify(data[i:i+n])
            i += n
            count += 1
        require(count == expected, rev)
        total += count
        if rev == "0102":
            history = path.with_name("mcu-tx-history.txt").read_text().splitlines()
            require(len(history) == 14, "TX count")
            for line in history:
                verify(bytes.fromhex(line.split(maxsplit=1)[1]))
    print(f"C frame library OK: 65536 arithmetic cases, {total} RX, 14 TX records")


if __name__ == "__main__":
    parser = ArgumentParser()
    parser.add_argument("spi", type=Path)
    parser.add_argument("saved", type=Path)
    args = parser.parse_args()
    verify_factory(args.spi.read_bytes())
    with TemporaryDirectory() as temp:
        so = Path(temp) / "frames.so"
        source = Path(__file__).resolve().parents[1] / "mcu/zcd_mcu_frame.c"
        run(["cc", "-std=c99", "-shared", "-fPIC", str(source), "-o", str(so)], check=True)
        compare(CDLL(str(so)), args.saved)
