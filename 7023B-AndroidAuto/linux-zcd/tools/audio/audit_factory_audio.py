"""Read-only audit for ZCD7106. Inputs are saved files. No device I/O or TX."""
import argparse
from collections import Counter
from hashlib import sha256
from itertools import product
from math import log10
from pathlib import Path
import re
from struct import unpack_from, iter_unpack
import wave


def check(ok, what):
    if not ok:
        raise ValueError(what)


def verified(path, digest):
    data = path.read_bytes()
    check(sha256(data).hexdigest() == digest, f"unexpected evidence: {path.name}")
    return data


def word(blob, off):
    return unpack_from("<I", blob, off)[0]


def trace_gate(desk, request, inhibit, volumes, alternate):
    """Interpret only D8FC..D978. Intercept every external call, never execute it."""
    pc = 0xd8fc
    r0 = request
    for _ in range(48):
        ins = word(desk, pc)
        pc += 4
        if ins in (0xe51f1074, 0xe92d4010, 0xe5810008, 0xe3a01000):
            continue  # prologue, cached request and constant payload
        if ins in (0xe3500000, 0xe3500001, 0xe3540000):
            equal = (r4 if ins == 0xe3540000 else r0) == (ins & 255)
        elif ins == 0xe1b04000:
            r4 = r0
            equal = r4 == 0
        elif ins in (0xe5d40000, 0xe5d40001):
            r0 = volumes[ins & 1]
        elif ins >> 8 == 0xe3a000:
            r0 = ins & 255
        elif ins >> 24 in (0xea, 0xeb, 0x0a, 0x1a):
            target = pc + 4 + ((ins & 0x7fffff) - (ins & 0x800000)) * 4
            if ins >> 24 == 0xeb:
                if target == 0xd00c:
                    return r0
                r0 = {0xc7dc: int(volumes is not None),
                      0x8c7c: alternate, 0xb5e0: inhibit}[target]
            elif ins >> 24 == 0xea or equal == (ins >> 24 == 0x0a):
                pc = target
        else:
            raise ValueError(f"unrecognized gate instruction at {pc-4:#x}")
    raise ValueError("no gate decision")


def calls(app, slot):
    """Conservative ARM template. Only accept a proven desktop base in r0."""
    for pc in range(4, len(app) - 11, 4):
        if word(app, pc) != (0xe5901000 | slot):
            continue
        prev = pc - 4
        if pc == 0xfad0 and word(app, 0xfa78) == 0xea000014:
            prev = 0xfa74  # branch over the literal pool
        ins = word(app, prev)
        if ins & 0xff7ff000 != 0xe51f0000:
            continue
        literal = prev + 8 + (1 if ins & 0x800000 else -1) * (ins & 4095)
        if word(app, literal) != 0xe1f00000 or word(app, pc+8) != 0xe12fff31:
            continue
        mov = word(app, pc+4)
        if mov & 0xffffff00 == 0xe3a00000:
            yield pc, mov & 255


def audit_factory(root):
    app = verified(root / "apps/app_root.axf.sec0.dec",
                   "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    desk = verified(root / "mod/desktop.mod.sec0.dec",
                    "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    audio = verified(root / "drv/audio.drv.sec0.dec",
                     "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550")
    aux = verified(root / "drv/AuxDevice.drv.sec0.dec",
                   "4be5ea6fcd5a7f4f859fb3894e66dc1de9376ede73c0d47ce9ae2818b66904f3")
    slots = {0x5e4: 0x8294, 0x600: 0x8408, 0x604: 0x84a0,
             0x628: 0xd8fc, 0x62c: 0xd984, 0x648: 0xb5e0, 0x64c: 0xb5f8,
             0x67c: 0x86dc, 0x6e4: 0x8c6c, 0x6e8: 0x8c7c,
             0x6f4: 0x8754, 0x6f8: 0x87cc, 0x6fc: 0x8848}
    for slot, target in slots.items():
        check(word(desk, slot) == 0xe1f00000 + target, hex(slot))
    requests = dict(calls(app, 0x628))
    check(Counter(requests.values()) == {0: 43, 1: 30}, "request calls")
    for slot in (0x64c, 0x6e4):
        pairs = Counter((arg, requests[pc+16]) for pc, arg in calls(app, slot)
                        if pc+16 in requests)
        print(f"slot {slot:#x} followed by request: {dict(pairs)}")
    print("desktop 0x628 verified immediate calls", dict(Counter(requests.values())))
    decisions = Counter()
    for args in product((0, 1), (0, 1), [None, *product((0, 1, 20, 39), repeat=2)], (0, 1)):
        actual = trace_gate(desk, *args)
        check(actual == gate_request(*args), f"gate mismatch {args}")
        decisions[hex(actual)] += 1
    print("synthetic gate cases matched", dict(decisions))
    check(word(audio, 0x6d20) == 0xe3c00a3f, "DAC field clear")
    check(word(aux, 0x24) == 0xeb00027f, "ioctl 5 volume setter")
    check(word(aux, 0x64) == 0xeb000366, "ioctl 9 source modifier")


def bt_state(source, mode, previous=None, status_rc=None):
    """One app_root 0x1249c evaluation. None means unresolved, not zero."""
    if source <= 2:
        return 0
    if source == 3:
        return 2
    if source == 5:
        return 3
    if source != 4:
        return previous
    if mode == 2:
        if previous is None:
            return None
        if previous > 4:
            return previous
        if status_rc is None:
            return None
        return 7 if status_rc == 0 else 4
    return {3: 5, 4: 6, 6: 5}.get(mode, 2)


def gate_request(request, inhibit, volumes, alternate):
    """Command classification only. Assume stable factory state across reads."""
    if request == 0 or inhibit == 1:
        return 0x83
    if volumes is not None and volumes[int(alternate == 1)] == 0:
        return 0x83
    return 0x84


def codec_db(dpc, om):
    """Linux suniv TLVs, dB relative to the two controls at maximum."""
    if not dpc & (1 << 31) or om & 0xff008000 != 0xcc008000 or not (om & 63):
        raise ValueError("requires enabled direct stereo DAC, unmuted HP and nonzero HPVOL")
    return -1.16 * ((dpc >> 12) & 63), (om & 63) - 63


def audit_audio(out):
    driver = (out / "build/linux-headers-custom/sound/soc/sunxi/sun4i-codec.c").read_text()
    for scale in ("suniv_codec_dvol_scale, -7308, 116, 0",
                  "suniv_codec_hp_vol_scale, -6300, 100, 1",
                  "SUN4I_CODEC_DAC_DPC_DVOL, 0x3f, 1"):
        check(scale in driver, scale)
    tone = out / "card-read/0084-fat-return/zcd-tone-low.wav"
    verified(tone, "7beb68e4386a7d49ad73d9a73970fcf0450eea6745c87a339025992a97a68613")
    with wave.open(str(tone)) as w:
        check(w.getparams()[:4] == (2, 2, 48000, 48000), "PCM format")
        samples = list(iter_unpack("<hh", w.readframes(48000)))
    peaks = [max(map(abs, channel)) for channel in zip(*samples)]
    check(peaks == [4000, 4000], "tone peaks")
    peak = 20 * log10(peaks[0] / 32768)
    print(f"PCM peak {peak:.2f} dBFS. Estimates below exclude AuxDevice and amplifier.")
    menu = (out / "card-read/extract-0093-return/ZCD7106-20261225-0093/menu.log").read_text()
    starts = [m.start() for m in re.finditer("playing '/usr/share/sounds/zcd-tone-low.wav'", menu)]
    check(len(starts) == 2, "expected two 0093 starts")
    for pos in starts:
        acks = re.findall(r"ack i2c 0x44 cmd 0x([0-9a-fA-F]+)", menu[:pos])
        check(bytes(int(x, 16) for x in acks[-11:]) ==
              bytes.fromhex("49 49 80 c0 a0 e0 67 77 09 67 77"), "0093 AuxDevice plan")
    print("0093 last 11 AuxDevice ACKs before each playback matched")
    for rev, sub, marker in [
        ("0084", "r84", "codec dump during playback factory UI volume 20"),
        ("0093", "ZCD7106-20261225-0093", "REGISTER after-factory")]:
        log = (out / f"card-read/extract-{rev}-return" / sub / "audio-commands.log").read_text()
        section = log.split(marker, 1)[1]
        match = re.search(r"DAC_DPC=(0x\w+)\s+OM_DACA=(0x\w+)", section)
        check(match, f"missing snapshot for {rev}")
        dac, hp = codec_db(*(int(v, 16) for v in match.groups()))
        print(f"{rev}: DAC {dac:.2f}, HP {hp}, total {dac+hp:.2f} dB, "
              f"peak {peak+dac+hp:.2f} dB relative to full-scale path")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("extracted", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    audit_factory(args.extracted)
    audit_audio(args.output)
