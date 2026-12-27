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
    for needed in ("usb", "fm", "mmc", "mem", "report"):
        if needed not in kinds:
            fail(f"extended conf missing {needed}")
    if "countdown 0" not in text:
        fail("0086 conf does not remove diagnostic countdowns")
    if "baud" in kinds:
        fail("0086 conf repeats the finished baud windows")
    if "audio" in kinds:
        fail("0086 conf repeats the 0084 tone step")
    for repeated in ("buttons", "knob2", "sound", "wheel", "reverse", "camera", "uart", "mcu"):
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
    fm = (ROOT / "rootfs-overlay" / "usr" / "bin" / "zcd-fm-test.sh").read_text()
    if "ZCD7106-20261222-0086" not in launcher:
        fail("launcher missing revision id")
    if "zcd-runner.sh" not in launcher:
        fail("launcher does not load the FAT runner")
    if "zcd-tests.conf" not in runner:
        fail("runner lost FAT zcd-tests.conf loading")
    for kind in ("usb", "fm", "mmc", "mem", "report"):
        if kind not in runner:
            fail(f"runner missing {kind}")
    if "zcd-aux" not in runner or "mmc throughput" not in runner:
        fail("runner missing AuxDevice plan or SD throughput observe")
    if "audio_restore" not in runner or "zcd-fm-test.sh" not in runner:
        fail("runner missing FM playback or restore guard")
    if "FM RSSI is not cabin sound" not in runner:
        fail("runner does not distinguish FM RSSI from cabin sound")
    if "tinyplay \"" in runner or "tinyplay /" in runner or "/bin/busybox" in runner:
        fail("0086 runner plays a tone itself or uses the cached busybox benchmark")
    if "*tinyplay*" not in runner:
        fail("0086 runner lost the tinyplay forbid guard")
    if "tinyplay" in fm:
        fail("0086 FM test replays the 0084 tones")
    if "plan-fm" not in fm or "factory FM analog" not in fm:
        fail("0086 FM test does not apply factory FM routing")
    if "during FM listen" not in fm:
        fail("0086 FM test does not log mixer and codec during listen")
    if "UI volume 5" not in fm:
        fail("0086 FM test does not keep UI volume 5")
    if "WLTW 106.7" not in fm or "LISTEN" not in fm:
        fail("0086 FM test does not name the listen station")
    if "cabin silence is not a confirmed amplifier failure" not in fm:
        fail("0086 FM test does not keep the reception classification rule")
    if "FM cabin audio skipped because reception is not established" not in fm:
        fail("0086 FM test does not skip cabin audio when reception fails")
    if "fm_run init" not in fm:
        fail("0086 FM test does not run factory tuner init")
    if "0x83" not in fm or "not sent" not in fm:
        fail("0086 FM test does not keep MCU commands unsent")
    helper = (ROOT / "tools" / "fm" / "zcd-fm.c").read_text()
    if "allowed_write" not in helper or "refusing unapproved tuner write" not in helper:
        fail("0086 FM helper does not limit writes")
    if "cid2 != 0x84" not in helper:
        fail("0086 FM helper does not verify live QN8035 identity")
    if "fm_write(0x15, 0xdc)" not in helper or "fm_write(0x16, 0x02)" not in helper:
        fail("0086 FM helper does not write the approved factory clock registers")
    if "fm_write(0x17, 0x54)" not in helper or "fm_write(0x00, 0x81)" not in helper:
        fail("0086 FM helper does not run factory reset and PLL write")
    if "fm_write(0x00, 0x21)" not in helper:
        fail("0086 FM helper does not leave reset in standby")
    if "fm_write(0x54, 0x47)" not in helper or "fm_write(0x2d, 0xd6)" not in helper:
        fail("0086 FM helper does not write the approved 0x54 and 0x2D registers")
    if "fm_write(0x43, 0x10)" not in helper:
        fail("0086 FM helper does not write the approved 0x43 register")
    if "fm_write(0x19, 0x40)" not in helper or "fm_rmw(0x47, 0x0c, 0x08)" not in helper:
        fail("0086 FM helper does not run the approved complete factory init writes")
    if "fm_write(0x46, g_saved46)" not in helper:
        fail("0086 FM helper does not restore the saved 0x46 value")
    if "fm_rmw(0x4a, 0x20" not in helper or "fm_rmw(0x4c, 0x08, 0x00)" not in helper:
        fail("0086 FM helper does not run approved factory mute or shutdown")
    if "fm_write(0x4f, 0x80)" not in helper or "helper_510" not in helper:
        fail("0086 FM helper does not run the approved station-set path")
    if "phase2" not in helper or "seek helpers are not used" not in helper:
        fail("0086 FM helper does not keep seek helpers unused")
    if "phase 1 standard approved factory init" not in fm or "phase 2 complete approved factory init" not in fm:
        fail("0086 FM test does not run the three-phase factory sequence")
    if "analog gain 3" not in fm and "gain 3" not in fm:
        fail("0086 FM test does not start cabin listen at analog gain 3")
    if "cabin_listen 7 " in fm or "FM second listen skipped after standby" not in fm:
        fail("FM test must not present a gain-only listen after tuner standby")
    if "/dev/mmcblk0p2" not in runner:
        fail("0086 runner does not time a read of the SD device")
    if "mmc integrity" not in runner:
        fail("0086 runner does not check storage integrity")
    if "boot dt selected 12 MHz" not in runner:
        fail("0086 runner does not record a 12 MHz boot DTB")
    if "boot dt selected 4 MHz" not in runner:
        fail("0086 runner lost the 4 MHz DTB record")
    if "boot dt selected 1 MHz" not in runner or "boot dt selected 400 kHz" not in runner:
        fail("0086 runner lost the 1 MHz and 400 kHz DTB records")
    if "DIAG DONE" not in runner:
        fail("runner lost completion indicator")
    if "finish_safe" not in runner or "zcd-ram-finish.bin" not in runner:
        fail("runner does not start the RAM-resident finish helper")
    if "switch_root" in runner:
        fail("runner uses switch_root")
    ram = (ROOT / "tools" / "ram" / "zcd-ram-finish.c").read_text()
    if "SYS_pivot_root" not in ram:
        fail("RAM finish helper does not use pivot_root")
    if "switch_root(" in ram:
        fail("RAM finish helper calls switch_root")
    if "SAFE TO REMOVE SD CARD" not in ram:
        fail("RAM finish helper does not name the safe-remove screen")
    if "DO NOT REMOVE THE SD CARD" not in ram:
        fail("RAM finish helper does not keep the power-off path")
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
