# 0083 diagnostic boot, read 2026-12-22 3:24 PM ET

The SD card returned after a radio boot. This read did not write the card.

## Preserved dumps

| File | SHA-256 |
|---|---|
| `p2-0083.ext4` after install | `60B86E95B95350CFB5DE2BECC56D3EA3C4106FD23A37FAB759AB0EF9071B42BC` |
| `p2-0083-return.ext4` after this boot | `AC23D36C4E43FCB7B4985472CF368F24AB7A613A1C642E145B17061DB6FBA1C2` |
| `p3-0083-return.ext4` after this boot | `8A81686188918BD6219607B06167F7D278F88865ACC46F4849AE5B8DAEAC8A8B` |

SPI backup still `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

FAT files still match the 0083 install: runner `C409D961…`, test list `23C8EB74…`, audio observe `B3ADA75F…`, FM plan `548085E1…`. `zImage` unchanged. FAT boot DTB still `A32A5B2F…` (1 MHz). 400 kHz rollback still on FAT. Boot magic `eGON.BT0`.

## Build that executed

Kernel `Linux version 6.18.42 ... #16 Mon Dec 21 23:59:10 UTC 2026`. OSTree `d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf`. Diagnostic revision `ZCD7106-20261222-0083`.

p2 launcher is 1155 bytes, hash `26D016B50313DB27EE8902FFD853C9C9409B16161B72F2E710CBB1A0576BA555`. `sh -n` passes. `/etc/zcd-diag` names 0083. fstab has no `LEHU-MAPS` line.

Original 0081 `board-probe.log` size 74109 and original `uart2-raw.bin` 7956 bytes remain. 0081R1 and 0082 log directories remain.

## Boot timeline

- p2 mounted at 6.83 s. No p2 journal recovery line on this boot.
- USB device 2 enumerated at 31.07 s.
- p2 remount 71.18 s. 0082 remount was 71.32 s.
- p3 recovery complete 84.45 s and mounted 84.48 s. 0082 p3 mount was 84.55 s.
- Launcher start 99 s. Runner `STARTED` 105 s.
- Tests 125–205 s. Report phase 263–265 s.
- `DONE` marker 321 s. `board-probe.log` `DIAG DONE` 326 s. 0082 `DIAG DONE` was 208 s.
- crng 340.1 s.

The longer 0083 time is the three timed 1 MiB reads of `/dev/mmcblk0p2`, each about 22 s, plus the connected phone. It is not evidence of a faster SD clock.

## Test list

Every step recorded `STEP OK`. Countdown was 0. 0082 tones were not replayed. No AuxDevice, tuner, codec, UART, SPI, or MCU writes.

## Audio

Observe only. Headphone volume 0, switch Off, `DAC_DPC=0x00000000`, `OM_DACA=0x00000000`, `ADC_MIXER=0x03034004`. Mixer switches Off. `zcd-aux` printed the factory plan and sent no I2C bytes. Cabin sound was not tested on this boot. 0082 cabin sound FAIL stands.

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

These match the 0082 QN8035 CID2 reads. The factory FM plan was printed. No tuner configuration was written. Chip mark unread.

## SD clock

FAT `suniv-f1c200s-lctech-pi.dtb` is the 1 MHz file, `max-frequency = <0xf4240>`. This OSTree boot does not load that FAT file. `f1c-boot.scr` loads `fdt_file` from p2. Live p2 `/boot/ostree/buildroot-d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf/devicetree-6.18.42` hash is still `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`, the 400 kHz DTB.

Live device tree: `bus-width=1`, `max-frequency=400000`. `mmc0 ios missing`. Timed reads of `/dev/mmcblk0p2`:

| Start s | End s | Duration s | Bytes/s |
|---|---|---|---|
| 175.13 | 197.33 | 22.20 | 47227 |
| 234.43 | 256.63 | 22.20 | 47227 |
| 292.49 | 314.20 | 21.71 | 48293 |

400 kHz 1-bit theoretical payload is 50000 bytes/s. The measured rate matches 400 kHz. 1 MHz did not take effect. Do not advance to 4 MHz or 12 MHz.

The next 1 MHz activation must replace the p2 OSTree `devicetree-6.18.42`, keep the 400 kHz rollback, and needs Abe's approval for that Disk 1 write.

## Other observe

- USB: OnePlus 12 `22d9:2765` high-speed plus root hub `1d6b:0002`. No disconnect on this boot. Diagnostic skipped LEHU. No AOAP id. Android Auto was not tested.
- UART2: 2792 bytes, 0 `55 AA`, 0 `e3 66`. Frames begin `e3 24`. UART0: two zero bytes. Listen-only.
- Memory: MemTotal 55976 kB.
- Bluetooth: no Linux HCI class.

## Repeat

Do not rerun 0083. Do not replay 0082 tones. Do not raise volume. Do not treat the FAT 1 MHz file as the live boot DTB.
