"""Check the saved 0103R2 session. Read selected text files only, print no personal data."""
from collections import Counter
from pathlib import Path
import re
import sys


def check(condition, label):
    if not condition:
        raise ValueError(label)


def replay(folder):
    def lines(name):
        return (folder / name).read_text(errors="replace").splitlines()

    results = {}
    for row in lines("attempts.tsv"):
        fields = row.split("\t")
        if len(fields) >= 4:
            results[fields[1]] = fields[3]
    for stage in "connect pause resume next prev meta seek manual disc reconn".split():
        check(results.get("b_" + stage) == "PASS", stage)
    for stage in ("b_play", "a_btbase", "f_listen"):
        check(any(f"\t{stage}\t" in row and "\tHEARD\t" in row
                  for row in lines("attempts.tsv")), stage)
    check(not any(k.startswith("p_") for k in results), "phone menu")
    transitions = []
    for row in lines("mcu-events.log"):
        m = re.search(r"(\d\d:\d\d:\d\d) cmd=0x14 bt=(\d+) call=(\d+)", row)
        if m and (not transitions or transitions[-1][1:] != m.groups()[1:]):
            transitions.append(m.groups())
    check(Counter(c for _, b, c in transitions if b == "4") ==
          {"2": 9, "3": 7, "4": 9}, "call transitions")
    for change in [("00:25:42", "4", "3"), ("00:25:43", "4", "4"),
                   ("00:26:26", "3", "5")]:
        check(change in transitions, "call window")
    commands = lines("commands.log")
    tx = Counter(m[1].upper() for row in commands
                 if (m := re.search(r"TX 0x([\da-fA-F]{2}) OK seq=", row)))
    check(tx == {"83": 65, "84": 32, "88": 4, "8A": 1, "8B": 2}, "tx")
    window = [r for r in commands if "00:25:38" <= r[11:19] <= "00:26:26"]
    check(any("TX 0x83 OK" in r for r in window), "mute")
    check(any("AUDIO stop rc=0" in r for r in window), "audio stop")
    check(not any("TX 0x84 OK" in r for r in window), "unexpected unmute")
    failed = {}
    ok = 0
    for file in folder.glob("play-*.log"):
        data = file.read_text(errors="replace")
        if "ZCD_PLAY result=OK" in data:
            check("requested=96000 accepted=96000" in data and "drain=OK" in data, "drain")
            ok += 1
        elif "ZCD_PLAY result=FAIL" in data:
            failed[file.name.split("-")[1]] = tuple(
                int(re.search(r"\b" + key + r"=(\d+)", data)[1])
                for key in ("accepted", "xruns", "stop"))
    expected = {k: (96000, 1, 0) for k in ("a_pre", "a_mute", "a_knob")}
    expected.update(a_vol=(192000, 1, 0), a_long=(41990, 0, 1))
    check(ok == 11 and failed == expected, "player outcomes")
    print("0103R2_REPLAY_OK BT=10 call_transitions=9/7/9 TX=104 clean=11 XRUN=4 STOP=1")


if __name__ == "__main__":
    replay(Path(sys.argv[1]))
