"""Static cross-source mute audit of saved SPI and optional local 0096 logs."""
from pathlib import Path
import sys
from struct import unpack_from

from audit_factory_audio import calls, check, trace_gate, verified, word
from audit_factory_startup import expand, module
from audit_normal_gain import saved_settings
from audit_standby import sequence


def audit_routes(app, d, fm, aux):
    # Two AUX paths and FM share the same delay argument. Its time unit
    # is deliberately not assumed. Music and BT have other orderings.
    select = dict(calls(app, 0x600))
    request = dict(calls(app, 0x628))
    for pc, source in ((0xe988, 0x41), (0xf8a4, 0x41), (0x309bc, 0x42)):
        check(select[pc] == source and request[pc+24] == 1, "source then enable")
        sequence(app, pc+12, 0xe3a00014, 0xef00010e)
    check(select[0x65a0c] == 0x49 and request[0x65a1c] == 1, "media enable")
    check(dict(calls(app, 0x64c))[0x12370] == 0 and request[0x12380] == 1
          and select[0x12390] == 0x50, "BT alternate order")
    # The intermediate FM operation is a stub in this radio's driver.
    check(dict(calls(app, 0x51c))[0x309ac] == 2, "FM slot argument")
    sequence(d, 0x51c, 0xe1f00b70)
    sequence(d, 0xba8, 0xe3500001, 0x05910000, 0x059f2318, 0x03a03000,
             0x0a000004, 0xe3500003, 0x159f230c, 0x059f230c)
    sequence(d, 0xed4, 0xfff1)
    sequence(d, 0xbd4, 0xe3a01008, 0xea0038ef)
    sequence(fm, 0x94+8*4, 0xea000034)
    sequence(fm, 0x18c, 0xe1a00005, 0xeb00056f, 0xeaffffeb)
    sequence(fm, 0x1754, 0xe3a00000, 0xe12fff1e)
    print("AUX/FM select then delay(20) then ON. FM ioctl 8 helper returns zero immediately.")

    # The factory dispatcher and both wrappers discard lower-layer status.
    sequence(aux, 0x118, 0xe590000c, 0xe351000f, 0xe202c0ff, 0x908ff101)
    sequence(aux, 0x13c, 0xea00000e, 0xea000011)
    for case, wrapper, target, end in ((0x17c, 0x10, 0xeb000279, 0xea00002b),
                                        (0x18c, 0x20, 0xeb00027f, 0xea000027)):
        sequence(aux, case, 0xe3500000, 0x11a0100c, 0x1bffffa1, end)
        sequence(aux, wrapper+4, target, 0xe3a00000, 0xe8bd8010)
    sequence(aux, 0x23c, 0xe3a00000, 0xe8bd8010)
    sequence(aux, 0xa1c, 0x1bffffc2)
    sequence(aux, 0xa64, 0xebffffb0)
    sequence(aux, 0x964, 0xe3a01044)
    sequence(aux, 0x98c, 0xeb0001ba)
    sequence(d, 0x8460, 0xe3500000, 0x1a000002, 0xe3a0000a, 0xeb0010da, 0xe5c04002)
    sequence(d, 0x84d4, 0xe3500000, 0x1a000006)
    print("Factory AuxDevice ioctl 4/5 success does not establish bus delivery.")


def standby(spi, app, d):
    # Distinguish the GPIO operation adjacent to PE2 from PE2 itself.
    check(dict(calls(app, 0x658))[0x93a60] == 8, "standby LED selector")
    sequence(d, 0x658, 0xe1f0b720)
    sequence(d, 0xb808, 0xe3550007, 0x908ff105, 0xea0000ea)
    pins = {}
    fex = spi[0x607c:]
    for i in range(word(fex, 0)):
        section, n, off = unpack_from("<32sII", fex, 16+40*i)
        if section.rstrip(b"\0") == b"lcd0_para":
            for j in range(n):
                key, value, kind = unpack_from("<32sII", fex, 4*off+40*j)
                if kind >> 16 == 4:
                    pins[key.rstrip(b"\0")] = unpack_from("<II", fex, 4*value)
    for pc, key, expected, write in ((0xb754, b"led_r", (4,20), 0xbbe4),
                                     (0xb79c, b"led_g", (4,21), 0xbc0c),
                                     (0xb7e4, b"led_b", (5,4), 0xbc34)):
        for r, addr, name in ((1, pc, key), (0, pc+4, b"lcd0_para")):
            ins = word(d, addr)
            check(ins >> 12 == 0xe28f0+r, "ADR")
            offset = (ins & 255) << (32 - 2*((ins >> 8) & 15))
            check(d[addr+8+offset:].startswith(name+b"\0"), "LED reference")
        check(pins[key] == expected, "LED pin")
        sequence(d, write-4, 0xe3a01000, 0xef001009)
    check(dict(calls(app, 0x600))[0x93aa4] == 0x49, "standby source")
    sequence(app, 0x93cc4, 0xe59105e0, 0xe12fff30, 0xe3500043, 0x0a000057)
    sequence(d, 0x8284, 0xe3a0000a, 0xeb001153, 0xe5d00002)
    sequence(app, 0x93d54, 0xe5990080, 0xe3500c97, 0x1a000034)
    sequence(app, 0x93e28, 0xe5901604, 0xe1a0000a, 0xe12fff31)
    check(not any(0x93cc4 <= pc < 0x93e70 for pc, _ in calls(app, 0x628)),
          "unexpected direct gate request in restore")
    print("Standby selector 8 targets PD20/PD21/PE4. Wake source check reads cached state.")


def audit(spi):
    fs = spi[0x24400:]
    app, _ = module(fs, 0x438, b"app_root.axf",
                    "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    d, packed = module(fs, 0x1228, b"desktop.mod",
                       "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    fm, _ = module(fs, 0xb24, b"fm.drv",
                   "84291829b18d20e781712e4dc40bde7931ce06bbb5f39251936577729bea0027")
    aux, _ = module(fs, 0xa80, b"AuxDevice.drv",
                    "4be5ea6fcd5a7f4f859fb3894e66dc1de9376ede73c0d47ce9ae2818b66904f3")
    audit_routes(app, d, fm, aux)
    standby(spi, app, d)
    u, _ = module(spi[316432:], 0xa14, b"uart_com.drv",
                  "95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e")
    sequence(fs, 0x1268, 0xc8f8, 0x205, 0x590, 0x590, 0xe1f22118)
    data = expand(packed[0xc8f8:0xc8f8+0x205], 0x590,
                  "f54d252156838180d97bfdd510134c7fb452cea3ceeb4a882176a034b0b92499")
    # These three variables are distinct from the PLAY volume setter enable.
    for literal, delta, address in ((0x88c4, 0, 0xe1f22184), (0xb6cc, 0, 0xe1f22208),
                                    (0xd890, 8, 0xe1f22270)):
        check(word(d, literal)+delta == address, "state reference")
        sequence(data, address-0xe1f22118, 0)
    sequence(d, 0x8c7c, 0xe51f03c0, 0xe5900000, 0xe3500001)
    sequence(d, 0xb5e0, 0xe59f00e4, 0xe5900000, 0xe3500001)
    sequence(d, 0x628, 0xe1f0d8fc, 0xe1f0d984)
    sequence(d, 0xd908, 0xe5810008)
    sequence(d, 0xd984, 0xe51f00fc, 0xe5900008, 0xe3500001)
    for base in (0x7e0000, 0x7f0000):
        levels = saved_settings(spi, base)[2][:2]
        check(levels == (18, 23), "record 10")
        for alt in (0, 1):
            for request in (0, 1):
                for inhibit in (0, 1):
                    decision = trace_gate(d, request, inhibit, levels, alt)
                    check(decision == (0x84 if request and not inhibit else 0x83),
                          "saved-level decision")
    print("Initial alternate, inhibit and cached request all zero. Both saved levels nonzero.")

    # FM receive: opened handle, desktop setter and driver ioctl 11.
    check(d[0xacc:].startswith(b"b:\\USER\\FM\0"), "FM device")
    sequence(d, 0x7f8, 0xe28f0fb3, 0xeb0039c1, 0xe5941000, 0xe3500000, 0xe5810000)
    sequence(d, 0xaa4, 0xe1f22118)
    sequence(d, 0x15e8, 0xe1f22118)
    sequence(app, 0x2cbc0, 0xe1f00000)
    sequence(app, 0x2c524, 0xe59f0694, 0xe5901554, 0xe1a00007, 0xe12fff31)
    sequence(d, 0x554, 0xe1f01340)
    sequence(d, 0x1344, 0xe59f529c)
    sequence(d, 0x13b8, 0xeb003171, 0xe1a07000, 0xe3a00000, 0xeb00314c,
             0xe5950000, 0xe1a03004, 0xe5900000, 0xe3a02000, 0xe3a0100b, 0xeb0036ee)
    sequence(d, 0x13ec, 0xe3a0001e, 0xef00010e, 0xe3570000, 0x13a00001, 0x1b00313e)
    sequence(fm, 0x8c, 0x908ff100)
    sequence(fm, 0x94+11*4, 0xea00000b)
    sequence(fm, 0xf4, 0xe1a00006, 0xeb0004ec)
    sequence(fm, 0x14b4, 0xe3a0100a, 0xeb000468, 0xe1a04000, 0xebffffc2)
    print("FM: cache request, request OFF, tune, delay(30), request ON only if saved ON.")

    # Both branches rejoin regardless of source setter return value.
    sequence(app, 0x1878, 0xe5d50008, 0xe3500002, 0x1a000004)
    sequence(app, 0x1894, 0xea000003)
    sources = dict(calls(app, 0x600))
    check((sources[0x1888], sources[0x189c]) == (0x49, 0x50), "source calls")
    check(dict(calls(app, 0x628))[0x18ac] == 1, "shared enable")
    sequence(d, 0x600, 0xe1f08408)
    sequence(d, 0x8450, 0xe1a02004, 0xe3a01004, 0xe1a00005, 0xeb001ace)
    print("Source 49/50: separate source ioctl and shared ON request.")

    # Writer result gets discarded even on a null port. No device is opened here.
    sequence(d, 0xd978, 0xebfffda3, 0xe3a00000, 0xe8bd8010)
    sequence(d, 0xd034, 0xe3a01002, 0xe1a00004, 0xeb0007d6)
    sequence(u, 0x194, 0xeb000994, 0xeaffffef)
    sequence(u, 0x15c, 0xe3a04000)
    sequence(u, 0x285c, 0xebfffe3a, 0xe8bd4070, 0xeafff6cf)
    sequence(u, 0x3b4, 0xef000117, 0xe3a00000)
    sequence(u, 0x2150, 0xe3e00000, 0xe5913010, 0xe3530000)
    sequence(u, 0x2170, 0x1a0003d2, 0xe12fff1e)
    print("Cached ON and return 0 cannot establish delivery, amplifier state or A5.")


def compare_0096(folder):
    audio = verified(folder / "audio-commands.log",
                     "99410ed82dc655aec6730002a4c421d8f4886cea17b646de7390b73a2db32fff")
    fm = verified(folder / "fm-commands.log",
                  "7b0f6d6f73dedee46195281a80d4b3680bd525205e7ba813c609efbddea3c760")
    prepare = audio.split(b"SNAPSHOT before-playback")[0]
    check(b"FACTORY MCU 0x83 mute and 0x84 unmute remain unsent" in prepare,
          "missing MCU exclusion")
    restore = prepare.split(b"reason=restore_speakers_and_master")[-1]
    acks = [int(line.split()[-1], 16) for line in restore.splitlines()
            if line.startswith(b"ack i2c 0x44 cmd")]
    check(acks == [0x49, 0x49, 0x80, 0xc0, 0xa0, 0xe0, 0x67, 0x77, 0x13, 0x67, 0x77],
          "0096 restore acknowledgements")
    check(b"aux result rc=0 plan-fm --vol 5" in fm, "0096 FM path")
    print("0096: 11 AuxDevice restore ACKs, MCU requests excluded. FM plan at 5, hearing unknown.")


if __name__ == "__main__":
    audit(verified(Path(sys.argv[1]),
                   "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"))
    if len(sys.argv) == 3:
        compare_0096(Path(sys.argv[2]))
