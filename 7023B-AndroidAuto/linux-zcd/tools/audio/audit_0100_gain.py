"""Recalculate 0099 live gain from saved mixer and codec registers."""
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


def decode(dpc, om):
    return {
        "dvol": (dpc >> 12) & 63,
        "dac_en": (dpc >> 31) & 1,
        "hpvol": om & 63,
        "lhpis": (om >> 24) & 1,
        "rhpis": (om >> 25) & 1,
        "lmute": (om >> 26) & 1,
        "rmute": (om >> 27) & 1,
    }


def report(tag, dpc, om, peak, dac_applies):
    fields = decode(dpc, om)
    dac = dac_db(fields["dvol"]) if dac_applies else 0.0
    hp = hp_db(fields["hpvol"])
    combined = dac + hp
    print(
        f"{tag} DAC_DPC=0x{dpc:08X} OM_DACA=0x{om:08X} "
        f"dac_en={fields['dac_en']} dvol={fields['dvol']} hpvol={fields['hpvol']} "
        f"lmute={fields['lmute']} rmute={fields['rmute']} "
        f"dac_db={dac:.2f} hp_db={hp:.2f} combined_db={combined:.2f} "
        f"estimated_hp_dbfs={peak + combined:.2f} dac_applies={int(dac_applies)}"
    )
    return fields, combined


def main():
    wav = Path(sys.argv[1]) if len(sys.argv) > 1 else (
        Path(__file__).resolve().parents[2] / "overlay/usr/share/sounds/zcd-tone-low.wav"
    )
    peak = wav_peak_dbfs(wav)
    print(f"wav_peak_dbfs={peak:.2f}")
    dac_fields, dac_combined = report("0099-dac-first-running", 0x8002B000, 0xCCE48414, peak, True)
    mix_fields, mix_combined = report("0099-mixer-first-running", 0x8002B000, 0xFDE28214, peak, True)
    fm_fields, fm_combined = report("0099-fm-analog", 0x8002B000, 0x3F048414, peak, False)
    factory20 = hp_db(factory_hpvol(20))
    factory57 = hp_db(factory_hpvol(57))
    print(f"factory_ui20_hpvol={factory_hpvol(20)} factory_hp_db={factory20:.2f}")
    print(f"factory_play57_hpvol={factory_hpvol(57)} factory_hp_db={factory57:.2f}")
    print(f"linux_vs_factory_ui20_hp_delta_db={hp_db(20) - factory20:.2f}")
    assert dac_fields["dac_en"] == 1
    assert dac_fields["dvol"] == 43
    assert dac_fields["hpvol"] == 20
    assert dac_fields["lmute"] == 1 and dac_fields["rmute"] == 1
    assert mix_fields["dvol"] == 43 and mix_fields["hpvol"] == 20
    assert fm_fields["hpvol"] == 20
    assert abs(dac_combined + 92.88) < 0.03
    assert abs(mix_combined + 92.88) < 0.03
    assert abs(peak + 18.27) < 0.05
    print("GAIN_0100_OK 0099 live DAC and mixer remain -92.88 dB nominal.")
    print("FM analog bypasses DAC digital attenuation and still uses HPVOL 20.")
    print("Switch On set lmute/rmute; that is not a muted headphone finding.")
    print("Gain alone cannot explain complete silence: FM bypassed DAC and stayed silent.")
    print("0073 used higher DAC/HP and stayed silent.")
    print("Future gain experiment remains DISABLED pending separate approval.")
    print("Safe future investigation: listen-only factory UART capture, then a separately")
    print("authorized stepped HPVOL/DVOL compare at the existing ceiling, never above 30.")


if __name__ == "__main__":
    main()
