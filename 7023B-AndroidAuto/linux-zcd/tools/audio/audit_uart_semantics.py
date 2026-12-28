"""Read-only PR16 follow-up. Never print captured text, phone data or addresses."""
from argparse import ArgumentParser
from itertools import groupby
from pathlib import Path
from hashlib import sha256
from audit_uart_inventory import SPI, UART, EXPECTED, module, require, word


def firmware(path):
    data = path.read_bytes()
    require(sha256(data).hexdigest() == SPI, "SPI mismatch")
    u, _ = module(data[316432:572432], 0xa14, b"uart_com.drv", UART)
    app, _ = module(data[0x24400:], 0x438, b"app_root.axf",
                    "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    for pc, expected in {
        0x260: 0xe59f4074, 0x2dc: 0xe2805f18, 0x268: 0xe28f0084,
        0x278: 0xe3a02006, 0x1a58: 0xe5c21026,
        0x196c: 0xe28046d0, 0x2cc: 0xe28046d0, 0x2d0: 0xe28046b6,
        0x2b80: 0xe28046d0, 0x2b84: 0xe28046b6,
        0x14ec: 0xe241201a, 0x220c: 0xe5c01008,
        0x1c4c: 0xe3a01018, 0x1c64: 0xe3a0103c, 0x1c74: 0xe356001e,
        0x28a8: 0xe3a010a8, 0x28b0: 0xe5c06004,
        0x6b4: 0xe28046ac, 0x1e24: 0xe28046b6, 0x1d14: 0x05c10005,
    }.items():
        require(word(u, pc) == expected, f"U{pc:04x} got {word(u,pc):08x}")
    require(u[0x268+8+0x84:0x2fa] == b"V7.33\0", "ioctl 14")
    require(app[0x11a8+8+0x220:].startswith(b"touch %d %d %d"), "touch")
    k, _ = module(data[316432:572432], 0x468, b"key_ic.drv",
                  "d9b830883d15ce3993b9c0918558e5ddcbefe7217ca74975eefee5371de65268")
    require(word(k, 0x1a98) == 0xe0a01238 and word(k, 0x123c) == 0xe5d0c000,
            "KEY_IC callback")
    require(word(k, 0x1290) == 0xe35c0010 and word(k, 0x1298) == 0xe35c0011
            and word(k, 0x1338) == 0xe35c001c, "key dispatch")
    require(word(u, 0x199c) + 196 == word(u, 0x1998) == word(u, 0x19a4) - 196
            and word(u, 0x19a4) == word(u, 0x2f0), "paired buffers")
    require(word(app, 0xa44) == 0xe3a01010, "ioctl 16")
    for pc in [0xdac, 0xe00, 0x1268]:
        require(word(app, pc) == (0xeb000000 | (((0x9f4-pc-8)//4) & 0xffffff)), "A8 caller")
    print("V7.33 state, version, time fields, table and touch callers OK")


def inspect(data, rev):
    i = clocks = frames = text = numbers = 0
    total, pos, markers = [], [], []
    while i < len(data):
        packet = data[i:i+5+data[i+2]] if i+5 <= len(data) else b""
        require(packet[:2] == b"\x55\xaa" and len(packet) == 5+packet[2]
                and sum(packet[2:]) % 256 == 0, f"{rev} bad frame {i}")
        i += len(packet)
        frames += 1
        cmd, p = packet[3], packet[4:-1]
        clocks += cmd == 0x12
        if cmd in (0x30, 0x31, 0x32):
            try:
                printable = p.decode("utf8").isprintable()
            except UnicodeDecodeError:
                printable = False
            require(p and p[0] > len(p) and printable, "metadata")
            text += 1
            markers.append((clocks, cmd))
        if cmd == 0x15:
            require(len(p) == p[0]+2 and p[1:-1].removeprefix(b"+").isdigit()
                    and p[-1] in (0, 1), "number shape")
            numbers += 1
        if cmd in (0x33, 0x34):
            require(len(p) == 2 and p[1] < 60, "time shape")
            (total if cmd == 0x33 else pos).append((clocks, 60*p[0]+p[1]))
    require(frames == EXPECTED[rev], "wrong capture")
    segments = [(next(g)[0], v) for v, g in groupby(total, lambda t: t[1])]
    if rev == "0102":
        require([v for _, v in segments] == [315, 213, 242, 264, 165], "durations")
        for tick, _ in segments[1:]:
            require({k for t,k in markers if tick <= t <= tick+2} == {48,49,50}, "text group")
            require(any(tick <= t <= tick+5 and v == 1 for t,v in pos), "restart")
    print(rev, "text", text, "number-shaped", numbers, "times", len(total)+len(pos),
          "duration runs in seconds", [v for _,v in segments])
    return text, numbers, len(total)+len(pos)


if __name__ == "__main__":
    cli = ArgumentParser()
    cli.add_argument("spi", type=Path)
    cli.add_argument("saved", type=Path)
    args = cli.parse_args()
    firmware(args.spi)
    results = []
    for rev in EXPECTED:
        file, = args.saved.glob(f"ZCD7106-*-{rev}/mcu-svc-rx.bin")
        results.append(inspect(file.read_bytes(), rev))
    totals = list(map(sum, zip(*results)))
    require(totals == [25, 329, 6324], "unexpected event counts")
    print("Totals", totals)
