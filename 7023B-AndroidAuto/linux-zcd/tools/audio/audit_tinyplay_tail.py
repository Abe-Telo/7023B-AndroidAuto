"""Offline tinyplay tail audit. Reads preserved archives and kernel source only."""
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
import gzip
import io
import math
import subprocess
import sys
import wave

TINYPLAY = "9e514883c28ea3538a55796418fa2f241e0e93330b4ecf6f9bb90b1a405e2c87"
TINYALSA = "66800621cbb39a71988551faec2a96c711c45ff04f7ab2405150595939bf188c"
WAV = "7beb68e4386a7d49ad73d9a73970fcf0450eea6745c87a339025992a97a68613"
NATIVE = "e45116a7ae839e68eda24aebae488655fa7ec1c6be16f6cf61e6464a215f000f"
ARCHIVES = {
    "0096": "ae00b17917ca6aefb5f681ac78f78d477e9142961b1aa73ba00b56512081b795",
    "0097": "fd12f0ed553dc396ff709b1f6bbdee267f1daf591302402c3d3aee1d1758f989",
}


def die(msg):
    raise SystemExit(msg)


def word(blob, off):
    return unpack_from("<I", blob, off)[0]


def member(archive, name, digest):
    data = subprocess.check_output(
        ["cpio", "-i", "--quiet", "--to-stdout", name], input=archive)
    if sha256(data).hexdigest() != digest:
        die(name)
    return data


def audit_archive(path, rev):
    raw = path.read_bytes()
    if sha256(raw).hexdigest() != ARCHIVES[rev]:
        die(f"{rev} archive hash")
    archive = gzip.decompress(raw)
    play = member(archive, "usr/bin/tinyplay", TINYPLAY)
    lib = member(archive, "lib/libtinyalsa.so.2.0.0", TINYALSA)
    wav = member(archive, "usr/share/sounds/zcd-tone-low.wav", WAV)
    with wave.open(io.BytesIO(wav)) as handle:
        if handle.getparams()[:4] != (2, 2, 48000, 48000) or handle.getnframes() != 48000:
            die("wav format")
        frames = handle.getnframes()

    # Main stores requested period 1024 and count 2, then passes that config on.
    # The separate initializer at 0x1880 zeros period fields and is not this path.
    if word(play, 0xCA8) != 0xE3A03B01 or word(play, 0xCAC) != 0xE58D3054:
        die("period default")
    if word(play, 0xCB8) != 0xE3A03002 or word(play, 0xCC4) != 0xE58D3058:
        die("count default")
    if word(play, 0xF44) != 0xEB000263 or word(play, 0x1B0C) != 0xEBFFFC15:
        die("open path")
    # Short nonnegative writes are accepted and the file counter drops by bytes read.
    if [word(play, off) for off in (0x20EC, 0x20F0, 0x20F4, 0x20FC)] != [
            0xEBFFFA79, 0xE3500000, 0xBA000006, 0xE0455004]:
        die("short write")
    # pcm_wait return is ignored. A write error still reaches wait and returns 0.
    if [word(play, off) for off in (0x20BC, 0x20C8, 0x2134)] != [
            0xEBFFFA91, 0xE3A00000, 0xEAFFFFDE]:
        die("wait or error return")
    if word(play, 0x1CA8) != 0xEBFFFBBD:
        die("close")
    if word(lib, 0x50EC) != 0xE3A0302D or word(lib, 0x514C) != 0xE12FFF35:
        die("poll")
    if word(lib, 0x57AC) != 0xEAFFFF46 or word(lib, 0x5600) != 0xE59D0000:
        die("writei return")
    if word(lib, 0x4D28) != 0xE59F103C or word(lib, 0x4D6C) != 0x00004143:
        die("drop ioctl")

    period, count = 1024, 2
    minimum = frames - (count - 1) * period
    tick = math.ceil(minimum / period) * period
    if (minimum, tick, frames - tick) != (46976, 47104, 896):
        die("queue model")
    print(f"{rev}: requested period {period} count {count}, {frames} frames. "
          f"Conditional minimum consumed {minimum}. "
          f"Period-aligned example {tick} consumed, {frames - tick} queued. "
          "Drain unknown. Write errors can still return 0.")


def main():
    root = Path(sys.argv[1])
    native = (root / "build/linux-headers-custom/sound/core/pcm_native.c").read_bytes()
    if sha256(native).hexdigest() != NATIVE:
        die("kernel hash")
    release = native.split(b"void snd_pcm_release_substream(")[1].split(b"\n}")[0]
    if b"if (avail >= runtime->control->avail_min)" not in native:
        die("poll is not drain")
    if b"snd_pcm_drop(substream);" not in release:
        die("release drop")
    archive_dir = root / "archive-pre-0097-rebuild"
    for rev in ("0096", "0097"):
        audit_archive(archive_dir / f"zcd-{rev}.cpio.gz", rev)
    print("TINYPLAY_TAIL_AUDIT_OK")


if __name__ == "__main__":
    main()
