#!/usr/bin/env python3
"""Host-side tests for saved ZCD7106 captures and the MCU parser.

Does not open a serial port, does not write the SD card, and does not
transmit UART bytes.
"""
from __future__ import annotations

import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
EXTRACT_0081 = ROOT / "output" / "card-read" / "extract-0081"
PARSER = Path(__file__).resolve().parent / "mcu" / "zcd-mcu-parse"
TEST_BIN = Path(__file__).resolve().parent / "mcu" / "test_zcd_mcu_frame"
CONF = ROOT / "rootfs-overlay" / "etc" / "zcd-tests.conf"


def fail(msg: str) -> None:
    print(f"FAIL {msg}")
    raise SystemExit(1)


def run(cmd: list[str]) -> str:
    proc = subprocess.run(cmd, check=False, capture_output=True, text=True)
    if proc.returncode != 0:
        fail(f"{' '.join(cmd)}\n{proc.stdout}\n{proc.stderr}")
    return proc.stdout


def test_parser_unit() -> None:
    out = run([str(TEST_BIN)])
    if "all tests passed" not in out:
        fail("unit tests did not pass")
    print("PASS parser_unit")


def test_saved_uart() -> None:
    uart2 = EXTRACT_0081 / "uart2-raw.bin"
    uart0 = EXTRACT_0081 / "uart0-raw.bin"
    if not uart2.is_file() or not uart0.is_file():
        fail("0081 UART captures missing")
    out2 = run([str(PARSER), str(uart2)])
    out0 = run([str(PARSER), str(uart0)])
    if "checksum_ok 0" not in out2 or "55AA candidates 0" not in out2:
        fail(f"UART2 expected zero factory frames\n{out2}")
    if "e366 count 0" in out2:
        fail("UART2 expected e3 66 traffic")
    if "checksum_ok 0" not in out0:
        fail(f"UART0 expected zero factory frames\n{out0}")
    print("PASS saved_uart_0081")
    print(out2.strip())
    print(out0.strip())


def test_usb_observe_0081() -> None:
    log = EXTRACT_0081 / "board-probe.log"
    text = log.read_text(errors="replace")
    if "vid=1d6b pid=0002" not in text:
        fail("0081 USB observe missing root hub")
    if "18d1" in text.lower() or "2d00" in text.lower() or "2d01" in text.lower():
        fail("0081 USB observe unexpectedly contains an AOAP id")
    print("PASS usb_observe_0081_no_aoap")


def test_sd_dmesg_0081() -> None:
    messages = (EXTRACT_0081 / "messages").read_text(errors="replace")
    if "mmc0: new high speed SDXC card" not in messages:
        fail("0081 dmesg missing mmc0 card detect")
    if "mmcblk0: mmc0:aaaa SD128 119 GiB" not in messages:
        fail("0081 dmesg missing mmcblk0")
    print("PASS sd_dmesg_0081")
    print("NOTE 0081 dmesg names a high speed SDXC card. Patch 0064 still caps mmc0 at 400 kHz and 1-bit. Clock sysfs was not saved.")


ALLOWED = {
    "wait",
    "buttons",
    "knob2",
    "sound",
    "bt",
    "wheel",
    "reverse",
    "camera",
    "usb",
    "uart",
    "mcu",
    "audio",
    "fm",
    "mmc",
    "mem",
    "baud",
    "report",
}


def test_conf_listen_only() -> None:
    text = CONF.read_text()
    forbidden = ("tinymix set", "tinyplay", "uart-ts", "devmem", "mmcblk", "flash")
    kinds = []
    for line in text.splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#"):
            continue
        for word in forbidden:
            if word in stripped:
                fail(f"config contains forbidden {word}: {stripped}")
        if stripped.startswith("step "):
            kind = stripped.split()[1]
            if kind not in ALLOWED:
                fail(f"unknown step {kind}")
            kinds.append(kind)
    for needed in ("usb", "audio", "mmc", "mem", "report"):
        if needed not in kinds:
            fail(f"extended conf missing {needed}")
    if "countdown 0" not in text:
        fail("0084 conf does not remove diagnostic countdowns")
    if "baud" in kinds:
        fail("0084 conf repeats the finished baud windows")
    for repeated in ("buttons", "knob2", "sound", "wheel", "reverse", "camera", "uart", "mcu", "fm"):
        if repeated in kinds:
            fail(f"prepared conf repeats finished step {repeated}")
    print("PASS zcd_tests_conf_listen_only")


def test_production_gates() -> None:
    bt = (ROOT / "rootfs-overlay" / "usr" / "bin" / "bt").read_text()
    wifi = (ROOT / "rootfs-overlay" / "usr" / "bin" / "wifi").read_text()
    s43 = (ROOT / "rootfs-overlay" / "etc" / "init.d" / "S43wifi").read_text()
    rules = (ROOT / "rootfs-overlay" / "etc" / "udev" / "rules.d" / "99-lehu.rules").read_text()
    observe = (ROOT / "rootfs-overlay" / "usr" / "bin" / "zcd-hw-observe").read_text()
    if "this radio has no ESP32 HCI path" not in bt:
        fail("bt on is not gated for this radio")
    if "this radio has no ESP32" not in wifi:
        fail("wifi on is not gated for this radio")
    if "this radio has no ESP32" not in s43:
        fail("S43wifi is not gated for this radio")
    if "18d1" not in rules or "plugdev" not in rules:
        fail("production udev rules missing AOAP plugdev access")
    if "Does not send UART" not in observe:
        fail("shared hardware observe is not listen-only")
    if "mmc0 dt" not in observe:
        fail("shared hardware observe still depends only on debugfs ios")
    usb = (ROOT / "rootfs-overlay" / "usr" / "bin" / "usb-observe").read_text()
    if "speed=" not in usb or "manufacturer=" not in usb:
        fail("usb-observe does not record speed and manufacturer")
    lehu = (ROOT / "rootfs-overlay" / "etc" / "init.d" / "S48lehu").read_text()
    if "usb after lehu" not in lehu:
        fail("production LEHU start does not take a second USB sample")
    aux = (ROOT / "rootfs-overlay" / "usr" / "bin" / "zcd-aux").read_text()
    if "dry-run: no I2C bytes sent" not in aux:
        fail("zcd-aux is not dry-run")
    audio = (ROOT / "rootfs-overlay" / "etc" / "init.d" / "S41audio").read_text()
    if "zcd-aux plan-factory" not in audio:
        fail("production audio does not share the AuxDevice planner")
    print("PASS production_gates")


def test_aux_proto() -> None:
    makefile_dir = Path(__file__).resolve().parent / "audio"
    run(["make", "-C", str(makefile_dir), "test"])
    print("PASS aux_proto")


def test_runner_extends_0081() -> None:
    launcher = (ROOT / "rootfs-overlay" / "etc" / "init.d" / "S47board-probe").read_text()
    runner = (ROOT / "output" / "diag-fat" / "zcd-runner.sh").read_text()
    audio = (ROOT / "rootfs-overlay" / "usr" / "bin" / "zcd-audio-test.sh").read_text()
    if "ZCD7106-20261222-0084" not in launcher:
        fail("launcher missing revision id")
    if "zcd-runner.sh" not in launcher:
        fail("launcher does not load the FAT runner")
    if "zcd-tests.conf" not in runner:
        fail("runner lost FAT zcd-tests.conf loading")
    for kind in ("usb", "audio", "mmc", "mem", "report"):
        if kind not in runner:
            fail(f"runner missing {kind}")
    if "zcd-aux" not in runner or "mmc throughput" not in runner:
        fail("runner missing AuxDevice plan or SD throughput observe")
    if "audio_restore" not in runner or "zcd-audio-test.sh" not in runner:
        fail("runner missing audio playback or restore guard")
    if "ALSA success is not cabin sound" not in runner:
        fail("runner does not distinguish ALSA success from cabin sound")
    if "tinyplay \"" in runner or "tinyplay /" in runner or "/bin/busybox" in runner:
        fail("0084 runner plays a tone itself or uses the cached busybox benchmark")
    if "*tinyplay*" not in runner:
        fail("0084 runner lost the tinyplay forbid guard")
    if "tinyplay" not in audio:
        fail("0084 audio test does not play the controlled tone")
    if "0xCC068614" not in audio or "HPCOM floating" not in audio:
        fail("0084 audio test does not apply factory analog init")
    if "during playback" not in audio:
        fail("0084 audio test does not log mixer and codec during playback")
    if "HPVOL 20" not in audio:
        fail("0084 audio test does not keep HPVOL 20")
    if "/dev/mmcblk0p2" not in runner:
        fail("0084 runner does not time a read of the SD device")
    if "boot dt selected" not in runner:
        fail("0084 runner does not record which boot DTB clock was selected")
    if "DIAG DONE" not in runner:
        fail("runner lost completion indicator")
    if "STEP FAIL" not in runner:
        fail("runner does not isolate failed steps")
    if "mmc0 dt" not in runner or "dt_u32" not in runner:
        fail("runner mmc observe still depends only on debugfs ios")
    print("PASS runner_extends_0081")


def main() -> int:
    test_parser_unit()
    test_saved_uart()
    test_usb_observe_0081()
    test_sd_dmesg_0081()
    test_conf_listen_only()
    test_production_gates()
    test_aux_proto()
    test_runner_extends_0081()
    print("all host tests passed")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
