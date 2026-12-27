"""Review copied AUDIO evidence on the PC. No device operations or writes."""
import argparse
import json
from pathlib import Path
import re


def review(menu, commands, watch, pid):
    taps = re.findall(r"tap heard .*?hit=(heard|notheard|skip|repeat) step=FUNCTIONAL UNMUTED", menu)
    result = {
        "hearing_taps": taps,
        "pcm": "NO_NATIVE_CAPTURE",
        "player_exit": re.findall(r"PLAYER exit rc=(\d+)", menu),
        "player_errors": re.findall(r"^(?:error playing sample|unable to open PCM|failed to open for pcm|error:).*", commands, re.M | re.I),
        "pe2_mux_pull_data": sorted(set(re.findall(
            r"PE2 .*?mux=(\d+) pull=(\d+) data=(\d+) registers_written=0", commands))),
        "drain": "UNKNOWN",
        "amplifier_enable": "UNKNOWN",
    }
    if not watch.strip():
        return result
    if (len(re.findall(r"^PCM SNAP ", watch, re.M)) != 1 or
            len(result["player_exit"]) > 1 or len(taps) > 1):
        result["pcm"] = "AMBIGUOUS_RUNS"
        return result

    def fields(prefix):
        lines = [line for line in watch.splitlines() if line.startswith(prefix)]
        return dict(re.findall(r"(\w+)=([^ ]+)", lines[0])) if len(lines) == 1 else {}

    first = fields("FIRST RUNNING ")
    summary = fields("PCM WATCH ")
    pair = fields("PCM POINTERS ")
    if not first or not pid.isdigit() or int(pid) <= 1 or first.get("owner") != pid:
        result["pcm"] = "NO_MATCHING_OWNER"
        return result
    regs = fields("REGISTER first-running ")
    result["first_registers"] = regs
    try:
        begin, peak = (int(summary[k]) for k in ("first_hw", "max_hw"))
        submitted, last, hw = (int(pair[k]) for k in ("max_appl", "last_appl", "last_hw"))
        if int(first["hw_ptr"]) != begin or min(begin, submitted, last, hw) < 0:
            raise ValueError()
    except (ValueError, KeyError):
        result["pcm"] = "INCOMPLETE_SAMPLE"
        return result
    result.update(first_hw=begin, peak_running_hw=peak, max_appl=submitted,
                  last_pair=[last, hw], expected_frames=48000, owner=pid,
                  xrun_seen=summary.get("xrun"), regression=pair.get("regression"),
                  total_frames_accepted="UNKNOWN")
    start = fields("PCM SNAP ")
    try:
        delay = int(first["ms"]) - int(start["start_ms"])
        remaining = int(summary["elapsed_ms"]) - delay
        if delay >= 0 and remaining >= 0 and summary.get("closed_after") == "1":
            result.update(first_running_delay_ms=delay, first_to_watch_end_ms=remaining)
    except (KeyError, ValueError):
        pass
    if (summary.get("xrun") != "0" or pair.get("regression") != "0" or
            peak < begin or hw > last or submitted < last or peak > submitted or
            submitted > 48000):
        result["pcm"] = "REVIEW_COUNTERS_OR_XRUN"
    elif peak > begin and summary.get("advanced") == "1":
        result["pcm"] = "RUNNING_PROGRESS"
        result["observed_running_span_ms"] = round((peak - begin) / 48, 2)
    else:
        result["pcm"] = "NO_CONFIRMED_ADVANCE"
    return result


def review_capture(menu, commands, watch, pid):
    overall = review(menu, commands, watch, pid)
    if overall["pcm"] != "AMBIGUOUS_RUNS":
        return overall
    chunks = re.split(r"(?m)(?=^PCM SNAP )", watch)
    blocks = [s for s in chunks if s.startswith("PCM SNAP ")]
    pids = re.findall(r"(?m)^PLAY READY wait pid=(\d+) ", commands)
    # audio.player is overwritten, so authenticate each block against its
    # ordered wait-ready PID. Never assign a hearing tap by position.
    if (not blocks or len(blocks) != len(pids) or len(set(pids)) != len(pids)
            or pid != pids[-1]):
        return overall
    runs = [review("", "", block, owner) for block, owner in zip(blocks, pids)]
    if all(run.get("owner") == owner for run, owner in zip(runs, pids)):
        overall["observer_runs"] = runs
        overall["pcm"] = "SEPARATE_PID_OBSERVATIONS"
    return overall


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("saved_logs", type=Path)
    root = parser.parse_args().saved_logs

    def read(name, optional=False):
        path = root / name
        if optional and not path.exists():
            return ""
        if not path.is_file():
            parser.error(f"Missing regular file {name}")
        return path.read_text(errors="replace").strip()

    print(json.dumps(review_capture(read("menu.log"), read("audio-commands.log"),
                            read("audio-pcm-watch.log", True), read("audio.player", True)),
                     indent=2))
