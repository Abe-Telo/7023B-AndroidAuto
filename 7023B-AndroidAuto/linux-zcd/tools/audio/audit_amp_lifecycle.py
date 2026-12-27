"""Read-only comparison of factory GPIO transitions and desktop audio requests.

Use a PC backup. Only inspect bytes and model branches, never open a device.
"""
from pathlib import Path
import sys

from audit_factory_audio import calls, check, trace_gate, verified, word
from audit_factory_startup import module
from audit_power_pair import lifecycle, load_image, restore_paths
from audit_standby import bl_target, sequence


def power_stub(fs):
    # This particular MINFS driver stores uncompressed ARM code.
    sequence(fs, 0x5a4, 0x11e7c, 0xb4, 0x1cc, 0x600a0, 0x800009)
    check(fs[0x5b8:0x5c1] == b"power.drv", "power module")
    sequence(fs, 0x5c4, 0, 0x64, 0x64, 0x64, 0xe1300000, 1, 6, 0)
    b = fs[0x11e7c:0x11f30]
    # Entire 100-byte text. Five short functions, one literal, seven stubs.
    ret = 0xe12fff1e
    zero = 0xe3a00000
    sequence(b, 0, 0xe59f0020, ret, zero, ret, zero, ret, 0xe0000192, ret,
             zero, ret, 0xe1300084, *((zero, ret) * 7))
    sequence(b, 0x64, *(0xe1300000 + 8*n for n in range(5)))
    sequence(b, 0x98, *(0xe130002c + 8*n for n in range(7)))
    print("Ramdisk power.drv: no store, system call or outbound call in its text.")


def direct_calls(blob, target):
    return [p for p in range(0, len(blob)-3, 4)
            if word(blob, p) >> 24 == 0xeb and bl_target(p, word(blob, p)) == target]


def startup(i, d):
    # lifecycle() checks PE2 and audio.drv at 4B0 and the desktop base in r4.
    sequence(i, 0x4dc, 0xe3500000, 0x1a000002, 0xe28f0d05, 0xef000e00,
             0xea000001, 0xe28f0f53, 0xef000e00)
    sequence(i, 0x50c, 0xe5942620, 0xe3a01000, 0xe3a00082, 0xe12fff32, 0xeb002878)
    check(bl_target(0x51c, word(i, 0x51c)) == 0xa704, "resource setup")
    sequence(i, 0xa704, 0xe92d41fc, 0xe59f5248)
    sequence(i, 0xa958, 0xe1f00000)
    # Font result zero and nonzero converge on the same request.
    sequence(i, 0xa760, 0xe3500000, 0xe59f7208, 0xe5870000, 0x1a000002,
             0xe5960350, 0xe12fff30, 0xe5870000, 0xe5951628, 0xe3a00000, 0xe12fff31)
    sequence(i, 0x548, 0xeb00007b)
    sequence(i, 0x778, 0xe59412a0, 0xe28f004c, 0xe12fff31)
    check(i[0x7d0:].startswith(b"application://app_root\0"), "application target")
    sequence(d, 0x2a0, 0xe1f0645c)
    for alt in (0, 1):
        for inhibit in (0, 1):
            check(trace_gate(d, 0, inhibit, (18, 23), alt) == 0x83, "boot mute")
    print("Init path assuming returning calls: PE2 high, audio driver request, 82, 83, app_root request.")


def header(i):
    # Registration associates a named window with the message procedure.
    sequence(i, 0x2cb0, 0xe59f0208, 0xe58d5018, 0xe58d0014, 0xe28f0c02,
             0xe58d0004, 0xe51f07e0, 0xe58d400c, 0xe5901580, 0xe28d0004, 0xe12fff31)
    sequence(i, 0x2ec0, 0xe17026cc)
    check(i[0x2ec4:].startswith(b"headbar\0"), "callback name")
    sequence(i, 0x26cc, 0xe92d4ff0, 0xe1a04000, 0xe5900000, 0xe59f93f0, 0xe3a07000,
             0xe247657a, 0xe5961070, 0xe3500007, 0xe24dd03c, 0xe289a005, 0x0a00005e)
    sequence(i, 0x2874, 0xe5940008, 0xe12fff31, 0xe1a05000, 0xe594000c, 0xe1a01800,
             0xe1a01841, 0xe59f8238, 0xe3510001, 0x0a000019, 0xe59fb278, 0xe3510002, 0x0a00005c)
    sequence(i, 0x2acc, 0xe1f00000)
    sequence(i, 0x2a18, 0xe1b00840, 0x0a000047, 0xe3500001, 0x1a000061)
    for pc, target in ((0x26f4, 0x2874), (0x28a0, 0x2a18), (0x2a1c, 0x2b40)):
        check(bl_target(pc, word(i, pc)) == target, "headbar branch")
    sequence(i, 0x2a50, 0xe5940010, 0xe5981604, 0xe20000ff, 0xe12fff31,
             0xe5940010, 0xe5981628, 0xe3500000, 0x13a00001, 0x03a00000, 0xe12fff31)
    print("2A50 is conditional headbar event 7, +12=0x10002. Level uses low byte, ON tests full word.")


def video(a, d):
    # Same BT-derived state as B864. Each comparison samples it afresh.
    sequence(a, 0x98008, 0xc9f50)
    sequence(a, 0xb700, 0xc9f50)
    sequence(a, 0x97ae4, 0xe1f00000)
    check(a[0x97fa8:].startswith(b"app_videoin\0"), "video-in name")
    # PC+8 - 0x3bc points to the name. PC+8 - 0x368 points to the callback.
    sequence(a, 0x9835c, 0xe24f0fef, 0xe58d0000, 0xe5940004, 0xe58d0008,
             0xe24f0fda, 0xef000143, 0xe58d0010, 0xe58d4014, 0xe3a00b26)
    sequence(a, 0x9800c, 0xe92d41f0, 0xe1a04000, 0xe5940000, 0xe3500003,
             0x0a0000a7, 0xca000004, 0xe3500000, 0x0a000009)
    sequence(a, 0x980f8, 0xebffff85)
    sequence(a, 0x97f3c, 0xe59f00c4, 0xe5900000, 0xe3500004, 0x3a000004)
    sequence(a, 0x97f5c, 0xea000003)
    sequence(a, 0x98120, 0xe51f0120, 0xe5900000, 0xe3500004, 0x3a000008)
    sequence(a, 0x98150, 0xea000007)
    sequence(a, 0x98174, 0xe51f1698, 0xe59105e4, 0xe12fff30, 0xe1a08000,
             0xe51f06a8, 0xe5901604, 0xe1a00008, 0xe12fff31)
    sequence(d, 0x6e4, 0xe1f08c6c, 0xe1f08c7c)
    sequence(d, 0x8c6c, 0xe51f13b0, 0xe5810000)
    on = dict(calls(a, 0x628))
    alt = dict(calls(a, 0x6e4))
    check([on[p] for p in (0x97f50, 0x97f64, 0x98144, 0x98168)] == [1, 0, 1, 0], "video requests")
    check([alt[p] for p in (0x98134, 0x98158)] == [1, 0], "level selector")
    check(direct_calls(a, 0x418b8) == [0x93a58], "direct low helper callers")
    check(direct_calls(a, 0x4196c) == [0x93cf0], "direct high helper callers")
    check(restore_paths(a, 0x49, 0x9700) == (True, True), "successful standby cache")
    check(restore_paths(a, 0x43, 0x9700) == (False, False), "shutdown cache")
    print("Video-in re-evaluates ON twice at BT-derived state >=4. Known PE2 BL sites only in standby/wake.")


if __name__ == "__main__":
    spi = verified(Path(sys.argv[1]),
                   "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498")
    _, desk, app = load_image(spi)
    init, _ = module(spi[0x24400:], 0x8e4, b"init.axf",
                     "f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536")
    lifecycle(spi, desk, app)
    power_stub(spi[316432:])
    startup(init, desk)
    header(init)
    video(app, desk)
    print("AMP_LIFECYCLE_OK. No physical enable, delivery or A5 ownership inferred.")
