"""Independent 0098 gain recalculation from kernel TLV and live registers."""
from pathlib import Path
import math
import struct
import sys
import wave

# suniv DAC Playback Volume: invert=1, TLV -73.08 dB + 1.16 dB/step, max 63.
# suniv Headphone Playback Volume: invert=0, TLV -63.00 dB + 1.00 dB/step.


def dac_db(dvol):
    return -73.08 + (63 - dvol) * 1.16


def hp_db(hpvol):
    return -63.00 + hpvol * 1.00


def wav_peak_dbfs(path):
    with wave.open(str(path), "rb") as wav:
        frames = wav.readframes(wav.getnframes())
    samples = struct.unpack("<" + "h" * (len(frames) // 2), frames)
    peak = max(abs(x) for x in samples) / 32768.0
    return 20.0 * math.log10(peak)


def factory_hpvol(ui):
    if ui <= 0:
        return 0
    return 2 * min(ui, 30) - 1


def main():
    dpc = 0x8002B000
    om = 0xCCE68614
    dvol = (dpc >> 12) & 63
    hpvol = om & 63
    dac_en = (dpc >> 31) & 1
    lhpis = (om >> 24) & 1
    rhpis = (om >> 25) & 1
    wav = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / "overlay/usr/share/sounds/zcd-tone-low.wav"
    peak = wav_peak_dbfs(wav)
    dac = dac_db(dvol)
    hp = hp_db(hpvol)
    combined = dac + hp
    factory = hp_db(factory_hpvol(20))
    print(f"dac_en={dac_en} dvol={dvol} hpvol={hpvol} lhpis={lhpis} rhpis={rhpis}")
    print(f"dac_db={dac:.2f} hp_db={hp:.2f} combined_db={combined:.2f}")
    print(f"wav_peak_dbfs={peak:.2f} estimated_hp_dbfs={peak + combined:.2f}")
    print(f"factory_ui20_hpvol={factory_hpvol(20)} factory_hp_db={factory:.2f}")
    print(f"linux_vs_factory_hp_delta_db={hp - factory:.2f}")
    assert dac_en == 1
    assert dvol == 43
    assert hpvol == 20
    assert lhpis == 0 and rhpis == 0
    assert abs(dac + 49.88) < 0.02
    assert abs(hp + 43.00) < 0.02
    assert abs(combined + 92.88) < 0.03
    assert abs(peak + 18.27) < 0.05
    print("GAIN_0099_OK model matches 0098 registers. Gain was not raised.")
    print("Gain alone cannot explain silence: 0073 used higher DAC/HP and stayed silent.")
    print("Future gain experiment remains DISABLED pending separate approval.")


if __name__ == "__main__":
    main()
