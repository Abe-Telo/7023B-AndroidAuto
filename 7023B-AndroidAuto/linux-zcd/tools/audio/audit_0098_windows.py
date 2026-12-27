"""Offline replay of the two saved AUDIO intervals. No raw identifiers printed."""
from pathlib import Path
import re
import sys
from audit_factory_audio import verified, check

root = Path(sys.argv[1])
audio = verified(root / "audio-commands.log",
                 "e7b703e7d2aef15d528ee547e483812c09cf57a0092db191cb6d310ce5f34155")
menu = verified(root / "menu.log",
                "66ead89d5067f17e3c63bb53740aaa1b034e95414b544c22c9c521c7f495f418")
rx = verified(root / "mcu-svc.log",
              "ba2123baaa4bda8832e16e93d3559b934a68b6876040d5da730fc59d05587031")
reports = re.findall(rb"MCU RX time=1970-01-01 (\d\d:\d\d:\d\d) cmd=(0x..)", rx)
check(len(reports) == 2446, "report count")
first = min(t for t, cmd in reports if cmd != b"0x12")
check(first == b"00:01:59", "first non-clock")
runs = audio.split(b"SNAPSHOT after-playback time=1970-01-01 ")
check(len(runs) == 3, "snapshot pairs")
pointers = (b"hw=48020", b"hw=48026")
for n, (run, after, pointer) in enumerate(zip(runs, runs[1:], pointers), 1):
    check(after[:8] < first, "non-clock traffic before completion")
    ack = bytes(int(x, 16) for x in re.findall(rb"ack i2c 0x44 cmd (0x..)", run))
    check(ack.endswith(bytes.fromhex("49 49 80 c0 a0 e0 67 77 13 67 77")), "restore")
    for tag in (b"mux=7 pull=0 data=0 registers_written=0",
                b"requested=48000 accepted=48000 discarded=0", b"xruns=0",
                b"appl=48000 draining=1", b"drain=OK", b"ZCD_PLAY result=OK",
                b"DAC_DPC=0x8002B000", b"OM_DACA=0xCCE68614",
                b"ADC_MIXER=0x03034004", b"PE_CFG0=0x37777755",
                b"PE_DAT=0x00001000", pointer):
        check(tag in run, "missing evidence")
    check((root / f"audio-run-{n}/play.log").stat().st_size == 0, "original capture")
    print(n, "full ALSA drain, restored channels, PE2 mux 7, no observed non-clock RX yet")
check(b"hit=skip step=FM WLTW" in menu, "FM prompt")
check(b"AUDIO" in menu, "menu audio")
print("0098_WINDOWS_OK. FM hearing skipped. No inference of electrical enable from RX.")
