"""Audit extracted diagnostic text only. Never infer speaker sound from a register."""
import argparse
import re
from collections import defaultdict
from pathlib import Path


def describe(dpc, om):
    if not dpc & (1 << 31):
        return "DAC_OFF"
    if (om & 0xcc008000) != 0xcc008000 or om & 63 == 0:
        return "DAC_OR_HP_DISABLED"
    if not om & 0x03000000:
        return "DIRECT_DAC"
    if (om & 0x03000000) != 0x03000000:
        return "SPLIT_MUX"
    if (om & 0x30000000) != 0x30000000:
        return "MIXER_OFF"
    return {0x060600: "FM_PLUS_DAC", 0x040400: "FM_ONLY",
            0x020200: "DAC_MIXER"}.get(om & 0x1f1f00, "OTHER_MIX")


def report(root):
    starts = defaultdict(list)
    for line in (root / "commands.log").read_text(errors="replace").splitlines():
        m = re.search(r"id=(\w+) try=(\d+) stage=\w+ mode=hardware PLAY start pid=(\d+)", line)
        if m:
            starts[m[3]].append((m[1], m[2], line.endswith(" route=dac")))
    text = (root / "audio-commands.log").read_text(errors="replace")
    intervals = defaultdict(list)
    for chunk in re.split(r"(?m)^PLAY READY wait pid=", text)[1:]:
        intervals[chunk.split()[0]].append(chunk)
    for pid, entries in starts.items():
        if len(entries) != 1 or len(intervals[pid]) != 1:
            print(pid, "missing/ambiguous interval")
            continue
        stage, attempt, direct = entries[0]
        data = intervals[pid][0]
        m = re.search(r"REGISTER first-running DAC_DPC=(0x\w+) OM_DACA=(0x\w+) pcm_playback=(\w+)", data)
        if not m or m[3] != "ACTIVE" or not re.search(
                rf"PCM INTERVAL first-running classification=ACTIVE .* owner={pid}->{pid} pid={pid}\b", data):
            print(pid, stage, "unconfirmed interval")
            continue
        dpc, om = int(m[1], 16), int(m[2], 16)
        path = describe(dpc, om)
        expected = {"f_daconfm": "FM_PLUS_DAC", "a_mixer": "DAC_MIXER"}.get(stage)
        if stage == "f_daconfm" and direct:
            expected = "DIRECT_DAC"
        alert = " ROUTE_MISMATCH" if expected and path != expected else ""
        print(f"{pid} {stage} try={attempt} {om:#010x} {path} DVOL={(dpc >> 12) & 63} "
              f"HPVOL={om & 63}{alert}")


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("extracted_session", type=Path)
    report(p.parse_args().extracted_session)
