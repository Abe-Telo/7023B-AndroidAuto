"""Build left-only and right-only copies of the existing low tone."""
from pathlib import Path
import struct
import wave

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "overlay" / "usr" / "share" / "sounds" / "zcd-tone-low.wav"


def split(src, dest, keep):
    with wave.open(str(src), "rb") as wav:
        params = wav.getparams()
        frames = wav.readframes(wav.getnframes())
    samples = list(struct.unpack("<" + "h" * (len(frames) // 2), frames))
    peak = max(abs(x) for x in samples)
    out = []
    for i in range(0, len(samples), 2):
        left, right = samples[i], samples[i + 1]
        if keep == "left":
            out.extend((left if left != 0 else right, 0))
        else:
            out.extend((0, right if right != 0 else left))
    # Keep the original peak on the live channel.
    live = [abs(x) for x in out if x != 0]
    if live and max(live) != peak:
        scale = peak / max(live)
        out = [int(round(x * scale)) if x else 0 for x in out]
    dest.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(dest), "wb") as wav:
        wav.setparams(params)
        wav.writeframes(struct.pack("<" + "h" * len(out), *out))


def main():
    sounds = SRC.parent
    split(SRC, sounds / "zcd-tone-left.wav", "left")
    split(SRC, sounds / "zcd-tone-right.wav", "right")
    overlay = ROOT / "rootfs-overlay" / "usr" / "share" / "sounds"
    if overlay.exists() or True:
        overlay.mkdir(parents=True, exist_ok=True)
        for name in ("zcd-tone-low.wav", "zcd-tone-left.wav", "zcd-tone-right.wav"):
            data = (sounds / name).read_bytes()
            (overlay / name).write_bytes(data)
    print("TONES_0099_OK")


if __name__ == "__main__":
    main()
