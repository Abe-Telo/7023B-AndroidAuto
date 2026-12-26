"""Check saved factory playback code against the nominal 0096 gain model only."""
import argparse
from pathlib import Path

from audit_factory_audio import codec_db, verified
from audit_standby import sequence


def inspect(a):
    # The +0x30 setup and +0x38 start entries are distinct.
    sequence(a, 0x1984, 0xe06007f4, 0xe0600800, 0xe0600804)
    sequence(a, 0xb3c, 0xe59f0e48, 0xe5810038)
    sequence(a, 0x18a8, 0xe59f00dc, 0xe5810038)
    sequence(a, 0x7fc, 0xea001902, 0xea001977, 0xea0019c3)
    sequence(a, 0x6b18, 0x01c23c00, 0xe06100d4)
    sequence(a, 0x6c14, 0xe3500001, 0xe5916004, 0x0a000038)
    sequence(a, 0x6d10, 0xe5960000, 0xe3800102, 0xe5860000,
             0xe5960000, 0xe3c00a3f, 0xe5860000)
    # Interface 1 with a zero software flag replaces only the low six bits.
    sequence(a, 0x6f1c, 0xe51f6408, 0xe1a04000, 0xe5960004, 0xe3540001, 0x0a000008)
    sequence(a, 0x6f58, 0xe2804020, 0xe5960008, 0xe3500000, 0x1a000006,
             0xe5940000, 0xe3c0003f, 0xe380003b, 0xe5840000,
             0xeb0018c1, 0xe3a00001, 0xe5860008)
    for pc, op in ((0x6fa0, 0xe3800302), (0x6fb0, 0xe3800301),
                   (0x6fc0, 0xe3c00401), (0x6fcc, 0xe3c00402),
                   (0x6fe8, 0xe3800101), (0x6ff4, 0xe3800102)):
        sequence(a, pc, op, 0xe5840000)
    print("Factory interface 1 setup clears DVOL. Conditional start sets HPVOL 59.")
    print("Nominal relative dB only, excluding WAV, AuxDevice and downstream hardware")
    for label, dvol, hp in (("conditional factory fields", 0, 59),
                            ("0096 requested fields", 63-20, 20)):
        # Hold routing constant in the model. No register readback is implied.
        dac, analog = codec_db((1 << 31) | (dvol << 12), 0xcc008000 | hp)
        print(f"{label}: DAC {dac:.2f}, HP {analog:.2f}, combined {dac+analog:.2f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("audio_section", type=Path)
    inspect(verified(parser.parse_args().audio_section,
                     "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550"))
