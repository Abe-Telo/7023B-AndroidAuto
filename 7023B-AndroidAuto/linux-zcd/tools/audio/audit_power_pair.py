"""Read-only host-side 0x99/0x9A audit. Does not construct or send frames."""
from pathlib import Path
import sys

from audit_factory_audio import check, verified, word
from audit_factory_startup import module
from audit_normal_gain import settings_file
from audit_standby import bl_target, sequence
import audit_standby


def restore_paths(a, source, window):
    """Follow two conditional edges only. Assume intervening calls return."""
    for pc, value in ((0x93ccc, source), (0x93d58, window)):
        cmp, branch = word(a, pc), word(a, pc+4)
        check(cmp >> 12 == 0xe3500 and branch >> 24 in (10, 26), "wake comparison")
        rotate = 2*((cmp >> 8) & 15)
        imm = cmp & 255
        threshold = ((imm >> rotate) | (imm << (32-rotate))) & 0xffffffff
        check(bl_target(pc+4, branch) == 0x93e34, "wake skip destination")
        if (value == threshold) == (branch >> 24 == 10):
            return (pc == 0x93d58, False)
    return True, True


def lifecycle(spi, d, a):
    init, _ = module(spi[0x24400:], 0x8e4, b"init.axf",
                     "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536")
    audit_standby.audit(init, a, d)
    # Distinguish app_root event 0 (99 then 82) from early init (PE2 then 82).
    sequence(init, 0x4b0, 0xeb00007d, 0xe3a03001, 0xe3a02000, 0xe3a01000,
             0xe28f0f65, 0xef000e00)
    check(init[0x65c:].startswith(b"\\drv\\audio.drv\0"), "first driver after PE2")
    sequence(init, 0x5d0, 0xe1f00000)
    sequence(init, 0x4f8, 0xe59f40d0, 0xe5940644, 0xe12fff30, 0xe5940000, 0xe12fff30)
    sequence(a, 0xda48, 0xc044)
    sequence(a, 0xd914, 0xe59f012c, 0xef000143)
    sequence(a, 0xc598, 0x2124, 0x2001)
    sequence(a, 0xc080, 0xe3500000, 0x0a000068)
    sequence(a, 0xc250, 0xe3550000, 0x1a000002)
    sequence(a, 0xb708, 0xe1f00000)
    sequence(a, 0xc26c, 0xe51f0b6c, 0xe3a01000, 0xe5902620, 0xe3a00099, 0xe12fff32,
             0xe51f0b80, 0xe3a01000, 0xe5902620, 0xe3a00082, 0xe12fff32)
    sequence(init, 0x8eb0, 0xe1f00000)
    sequence(init, 0x932c, 0xe51f7484)
    sequence(init, 0x9d64, 0xe3a00064, 0xef00010e)
    print("Init: PE2 high immediately before audio driver request. App entry: 99 then 82.")
    print("Standby and shutdown: mute request before PE2 low before 9A. Shutdown adds 98.")
    # Window creation installs the standby callback and writes the live ID.
    check(a[0x94094:].startswith(b"app_standby_win\0"), "standby name")
    sequence(a, 0x940a4, 0x9397c)
    sequence(a, 0x93f78, 0xe3a00c97, 0xe1cd04bc, 0xe59f011c, 0xef000143)
    sequence(a, 0x93fc8, 0xe51f0820, 0xe590100c, 0xe3a00002, 0xe12fff31,
             0xe1a07000, 0xe3a00c97, 0xe5870080, 0xe5870084, 0xe3a01c97,
             0xe3a00000, 0xebfdba0c, 0xe3a00c97, 0xe5870088)
    sequence(a, 0x93994, 0xe3500000, 0x0a000009, 0xe3500001, 0x0a000085)
    sequence(a, 0x93a6c, 0xe598011c, 0xe3500000, 0x1a000004)
    sequence(a, 0x93bd4, 0xe51f042c, 0xe590100c, 0xe3a00002, 0xe12fff31, 0xe1a09000)
    sequence(a, 0x93d30, 0xe597011c, 0xe3500000, 0x1a000005)
    sequence(a, 0x93d54, 0xe5990080, 0xe3500c97, 0x1a000034, 0xe3a00032, 0xef00010e)
    sequence(a, 0x93e18, 0xe59105e4, 0xe12fff30, 0xe1a0a000,
             0xe51f067c, 0xe5901604, 0xe1a0000a, 0xe12fff31)
    sequence(d, 0xc824, 0xea00000b)
    sequence(d, 0xc858, 0xe2810b02, 0xe2800018, 0xe8bd8010)
    sequence(d, 0x8460, 0xe3500000, 0x1a000002, 0xe3a0000a, 0xeb0010da, 0xe5c04002)
    for base in (0x7e0000, 0x7f0000):
        body = settings_file(spi, base)[4:]
        check(word(body, 0x2c+0x11c) == 1, "display branch flag")
        check(body[0x2470+2] == 0x43, "saved source")
        sequence(body, 0x818+0x80, 0x3001, 0x3001, 0x3001)
    for src in range(256):
        for win in (0x3001, 0x9700, 0, 0x9701):
            check(restore_paths(a, src, win) == (src != 0x43, src != 0x43 and win == 0x9700),
                  "source/window distinction")
    print("1024 restore cases: cache 43 skips 99 and PE2 high together.")
    print("Otherwise 99 precedes PE2 high. Only the later Aux restore tests window 9700.")
    print("Stored 43/3001 can change to 49/9700 during standby. Runtime values unknown.")


def transport(u, d, a):
    sequence(d, 0x620, 0xe1f0d00c)
    sequence(d, 0xd010, 0xe1a06001, 0xe1a05000)
    sequence(d, 0xd02c, 0xe1a03006, 0xe1a02005, 0xe3a01002, 0xe1a00004, 0xeb0007d6)
    sequence(u, 0x40, 0xe1a06002, 0xe1a05003)
    sequence(u, 0x5c, 0xea000016)
    # No payload pointer supplied: r1 remains zero. Both command IDs are
    # below 0x9D, failing each special-case comparison and reaching 0x194.
    sequence(u, 0xbc, 0xe3560000, 0xe3a00000, 0xe3a01000, 0x0a000002,
             0xe3550000, 0x15d51000, 0xe20600ff)
    sequence(u, 0xd8, 0xe350009d, 0x0a000023, 0xca00000a, 0xe3500081,
             0x0a000013, 0xe350008d, 0x0a000017, 0xe3500095, 0x0a000019,
             0xe350009b, 0x1a000023)
    sequence(u, 0x194, 0xeb000994, 0xeaffffef)
    sequence(u, 0x27f0, 0xe1a06001, 0xe1a05000)
    sequence(u, 0x2824, 0xe3a01001, 0xe5c01002, 0xe5c05003, 0xe3a01002, 0xe5c06004)
    sequence(u, 0x285c, 0xebfffe3a, 0xe8bd4070, 0xeafff6cf)
    sequence(u, 0x15c, 0xe3a04000)
    print("TX decisions: both use generic ioctl 2, one zero parameter, no ACK wait here.")

    # Full-byte echoes take the default branch in this RX dispatcher.
    sequence(u, 0x1248, 0xe5da0001, 0xe350001c, 0x0a0001ec, 0xca000010)
    sequence(u, 0x129c, 0xe3500033, 0x0a000231, 0xca00001f)
    sequence(u, 0x1328, 0xe3500041, 0x0a000224, 0xca000016)
    sequence(u, 0x1390, 0xe3500042, 0x0a000224, 0xe3500050, 0x1a00025d)
    # Test the tempting bit-7-cleared reply hypothesis independently.
    sequence(u, 0x1258, 0xe240000f, 0xe350000c, 0x908ff100)
    for cmd, dest in ((0x19, 0x19ac), (0x1a, 0x1d18)):
        pc = 0x1268 + (cmd-15)*4
        check(bl_target(pc, word(u, pc)) == dest, "RX dispatch")
    sequence(u, 0x19ac, 0xe51f0034, 0xe3a0201e, 0xe3a01000, 0xeb000911)
    sequence(u, 0x19d4, 0xe51f205c)
    sequence(u, 0x19e4, 0x35d33003, 0x37c23000)
    sequence(u, 0x19f8, 0xe59f03e8, 0xe3a01001, 0xef000f07)
    sequence(u, 0x1de8, 0x02000006)
    check(word(u, 0x1980) == word(u, 0x2e0) == 0xe2806232, "shared name buffer")
    sequence(u, 0x54+11*4, 0xea000064)
    sequence(u, 0x218, 0xe59f00c0, 0xeb000ecc, 0xe3500000, 0x0a00001e,
             0xe59f10b0, 0xe3a0201e, 0xe1a00005, 0xeb000ef5,
             0xe59f10a0, 0xe28f00a0, 0xeb000e79)
    check(u[0x2e4:].startswith(b"ph name=%s\n\0"), "UART name label")
    sequence(d, 0x6fc, 0xe1f08848)
    check(d[0x88f8:].startswith(b"b:\\USER\\UART_COM\0"), "UART device")
    sequence(d, 0x889c, 0xe1a03005, 0xe3a02000, 0xe3a0100b, 0xe1a00004, 0xeb0019ba)
    sequence(a, 0x12c7c, 0xe1f00000)
    sequence(a, 0x12514, 0xe3a0201e, 0xe3a01000, 0xe59f0764, 0xeb021b8b,
             0xe59f0750, 0xe59016fc, 0xe59f0754, 0xe12fff31)
    print("RX 99/9A reach the unmatched-command handler. RX 1A enters that same handler.")
    print("RX 19: phone-name buffer, notification 02000006, ioctl 11.")


def load_image(spi):
    fs = spi[0x24400:]
    app, _ = module(fs, 0x438, b"app_root.axf",
                    "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    desk, _ = module(fs, 0x1228, b"desktop.mod",
                     "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    uart, _ = module(spi[316432:], 0xa14, b"uart_com.drv",
                     "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e")
    return uart, desk, app


if __name__ == "__main__":
    spi = verified(Path(sys.argv[1]),
                   "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    uart, desk, app = load_image(spi)
    transport(uart, desk, app)
    lifecycle(spi, desk, app)
