# 0082 diagnostic boot, read 2026-12-22 2:29 PM ET

The SD card returned after a radio boot. This read did not write the card.

## Preserved dumps

| File | SHA-256 |
|---|---|
| `p2-0082.ext4` after install | `74DDC3A727267991294B671C8BD583A7BC75FF9A517EBD95802B92ECBF0B5500` |
| `p2-0082-return.ext4` after this boot | `880653085CDB57561F24B2E2F14BAF80A72E82BE2689315B55BF08CE25585934` |
| `p3-0082-return.ext4` after this boot | `A4BF1FC3E5C4233C6A4C168F5214668A8E32A22D76EDC5AA3AB37FC313D89631` |

SPI backup still `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

FAT files still match the 0082 install: runner `1BABE0A5…`, test list `595EA717…`, `zcd-aux.bin` `F282E9FF…`, `zcd-audio-test.sh` `B019F8B9…`. `zImage` and boot DTB unchanged. Boot magic `eGON.BT0`. Boot DTB still 400 kHz / 1-bit. 1 MHz DTB present and unused.

## Build that executed

Kernel `Linux version 6.18.42 ... #16 Mon Dec 21 23:59:10 UTC 2026`. OSTree `d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf`. Diagnostic revision `ZCD7106-20261222-0082`.

p2 launcher is 1155 bytes, hash `99946BD4BDF16392EA3CC86347B874457A9F2A2EF1019D224AC3DD06D3D04060`. `sh -n` passes. `/etc/zcd-diag` names 0082. fstab has no `LEHU-MAPS` line.

Original 0081 `board-probe.log` size 74109 and original `uart2-raw.bin` 7956 bytes remain. 0081R1 log directory remains.

## Boot timeline

- p2 mounted at 6.83 s. No p2 journal recovery line on this boot.
- p2 remount 71.32 s. 0081R1 remount was 114.31 s.
- p3 recovery complete 84.52 s and mounted 84.55 s. 0081R1 p3 mount was 121.55 s.
- No `LABEL=LEHU-MAPS` lookup on this boot.
- Launcher start 99 s. Runner `STARTED` 105 s.
- Tests 125–203 s. `DIAG DONE` 208 s. 0081R1 `DIAG DONE` was 326 s.
- crng 270.8 s.

## Test list

Every step recorded `STEP OK`. Countdown was 0.

## Audio

Software playback succeeded. Cabin sound is not recorded in the logs.

- Start mixer: headphone volume 0, switch Off, `OM_DACA=0`.
- Every AuxDevice byte ACKed at slave `0x44`. No NACK.
- Mute `0x3F 0x9F 0xBF 0xDF 0xFF`, then UI 5 init ending `0x31`, then UI 20 init ending `0x13`.
- Codec during both tones: DAC 20, headphone volume 20, switch On, route DAC, `OM_DACA=0xCCE08014`.
- `tinyplay` printed `playing '/mnt/zcd-boot/zcd-tone-low.wav': 2 ch, 48000 hz, 16 bit` twice, both `rc=0`.
- Mute restored after each tone and at exit. Final observe: headphone volume 0, switch Off, `OM_DACA=0`.

Abe reported at 2:32 PM ET that neither tone was audible through the car speakers.

- External audio processor communication: PASS
- Codec configuration: PASS
- ALSA playback: PASS
- Actual cabin sound: FAIL

## FM

`i2cdetect` saw `0x10` and `0x44`. Identify reads, both passes identical:

| Register | Value |
|---|---|
| `0x00` | `0x21` |
| `0x06` | `0x84` |
| `0x07` | `0x30` |
| `0x0A` | `0x7A` |
| `0x14` | `0x47` |
| `0x1B` | `0x70` |

QN8035 datasheet CID2 register `0x06` default is `0x84` (product ID `100001`). Channel register `0x07` default is `0x30`. Those two reads match QN8035. Chip mark is still unread. No tuner configuration was written.

## Other observe

- USB: only root hub `1d6b:0002`. No phone. Android Auto was not tested.
- UART2: 1063 bytes, 0 `55 AA`, 234 `e3 66`. UART0: two zero bytes. Listen-only.
- SD: DTB `bus-width=1`, `max-frequency=400000`. `mmc0 ios missing`. Timed read of `/bin/busybox` reported 0 s, which is a cache hit and is not SD throughput.
- Memory: MemTotal 55976 kB.
- Bluetooth: no Linux HCI class.

## Repeat

Do not rerun 0082. Cabin sound FAIL is recorded. Do not replay these tones or raise volume.
