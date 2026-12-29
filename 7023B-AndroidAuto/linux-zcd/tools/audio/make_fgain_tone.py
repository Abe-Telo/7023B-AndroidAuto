"""Build the conservative Factory Gain Comparison tone. Offline only."""
from pathlib import Path
import math
import struct
import wave

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "overlay" / "usr" / "share" / "sounds" / "zcd-tone-2s.wav"
DESTS = (
    ROOT / "overlay" / "usr" / "share" / "sounds" / "zcd-tone-fgain-2s.wav",
    ROOT / "rootfs-overlay" / "usr" / "share" / "sounds" / "zcd-tone-fgain-2s.wav",
)
RATE = 48000
FRAMES = 96000
FADE = 2400  # 50 ms
PEAK = 4000


def main():
    with wave.open(str(SRC), "rb") as wav:
        if wav.getnchannels() != 2 or wav.getframerate() != RATE or wav.getnframes() != FRAMES:
            raise SystemExit("source tone is not 2 s stereo 48 kHz")
        samples = list(struct.unpack("<" + "h" * (FRAMES * 2), wav.readframes(FRAMES)))
    out = []
    for i in range(FRAMES):
        if i < FADE:
            gain = i / FADE
        elif i >= FRAMES - FADE:
            gain = (FRAMES - 1 - i) / FADE
        else:
            gain = 1.0
        for ch in range(2):
            value = int(round(samples[i * 2 + ch] * gain))
            if value > PEAK:
                value = PEAK
            elif value < -PEAK:
                value = -PEAK
            out.append(value)
    peak = max(abs(x) for x in out)
    if peak > PEAK or out[0] != 0 or out[-1] != 0:
        raise SystemExit(f"fade tone failed peak={peak} first={out[0]} last={out[-1]}")
    blob_params = (2, 2, RATE, FRAMES, "NONE", "not compressed")
    payload = struct.pack("<" + "h" * len(out), *out)
    for dest in DESTS:
        dest.parent.mkdir(parents=True, exist_ok=True)
        with wave.open(str(dest), "wb") as wav:
            wav.setnchannels(2)
            wav.setsampwidth(2)
            wav.setframerate(RATE)
            wav.writeframes(payload)
        print(f"{dest.name} frames={FRAMES} peak={peak} fade_ms=50")
    print("FGAIN_TONE_OK")


if __name__ == "__main__":
    main()
