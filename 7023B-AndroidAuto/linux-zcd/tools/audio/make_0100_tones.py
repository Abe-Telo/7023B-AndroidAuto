"""Build two-second 48 kHz copies of the conservative diagnostic tones."""
from pathlib import Path
import struct
import wave

ROOT = Path(__file__).resolve().parents[2]
SOUNDS = ROOT / "overlay" / "usr" / "share" / "sounds"


def double_wav(src, dest):
    with wave.open(str(src), "rb") as wav:
        params = wav.getparams()
        frames = wav.readframes(wav.getnframes())
        n = wav.getnframes()
        rate = wav.getframerate()
    if rate != 48000 or n != 48000:
        raise SystemExit(f"{src} is not a one-second 48 kHz tone")
    dest.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(dest), "wb") as wav:
        wav.setparams(params)
        wav.writeframes(frames + frames)
    with wave.open(str(dest), "rb") as wav:
        if wav.getnframes() != 96000:
            raise SystemExit(f"{dest} is not 96000 frames")
        samples = struct.unpack("<" + "h" * (wav.getnframes() * wav.getnchannels()),
                                wav.readframes(wav.getnframes()))
    peak = max(abs(x) for x in samples)
    print(f"{dest.name} frames=96000 peak={peak}")


def main():
    mapping = (
        ("zcd-tone-low.wav", "zcd-tone-2s.wav"),
        ("zcd-tone-left.wav", "zcd-tone-left-2s.wav"),
        ("zcd-tone-right.wav", "zcd-tone-right-2s.wav"),
    )
    overlay = ROOT / "rootfs-overlay" / "usr" / "share" / "sounds"
    overlay.mkdir(parents=True, exist_ok=True)
    for src_name, dest_name in mapping:
        src = SOUNDS / src_name
        dest = SOUNDS / dest_name
        double_wav(src, dest)
        (overlay / dest_name).write_bytes(dest.read_bytes())
    print("TONES_0100_OK")


if __name__ == "__main__":
    main()
