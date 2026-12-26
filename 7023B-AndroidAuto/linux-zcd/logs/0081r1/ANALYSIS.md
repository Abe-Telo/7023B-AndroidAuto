# 0081R1 diagnostic boot, read 2026-12-22 1:19 PM ET

The SD card returned after a radio boot. This read did not write the card.

## Preserved dumps

| File | SHA-256 |
|---|---|
| `p2-0081r1-live.ext4` after the morning repair | `0B2E8389301795ED3BEC47556F56C78942F3259D7934157CAFAA899269918E3B` |
| `p3-0081r1-live.ext4` after the morning repair | `F068A7BA2ECF6EA2FBBDB6F70ED26BD885BD3B3CFF72A09FF05A723A55965D13` |
| `p2-0081r1-return.ext4` after this boot | `D6718C89D47FFF922DC8D0827546AAEC2601C4140F41BCEE910214A4AD8939C0` |
| `p3-0081r1-return.ext4` after this boot | `95E6C4DCE0FE2FCF650038A3E1A8DF0AE431B92F0B4BBBB96B812226F649E252` |

SPI backup still `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

FAT files still match the 0081R1 install: runner `14AE71D4…`, test list `F13191F6…`, `usb-observe` `703B011D…`, `zcd-mcu-parse` `3EE7E55F…`. `zImage` and DTB unchanged. Boot magic `eGON.BT0`.

## Build that executed

Kernel `Linux version 6.18.42 ... #16 Mon Dec 21 23:59:10 UTC 2026`. OSTree `d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf`. Diagnostic revision `ZCD7106-20261222-0081R1`.

p2 `S47board-probe` is still the 1157-byte launcher, hash `946F82D2BD1AB6B782B1C17D533A5EE8F4FD4FDF7F6AF14D30D281C9039F4391`. `sh -n` passes. Journal replay on a copy kept that launcher. The morning journal-safe repair survived this boot.

Original 0081 `board-probe.log` and `uart2-raw.bin` are unchanged.

## Boot timeline

- p2 mounted at 6.83 s. No p2 journal recovery line on this boot.
- p3 recovery complete at 121.5 s.
- Launcher start 154 s. Runner start 160 s.
- `DIAG DONE ZCD7106-20261222-0081R1` at 326 s.
- Last kernel line 333.8 s.

## Test list

The preserved observe list ran. Every step recorded `STEP OK`. Markers, report, `STARTED`, and `DONE` are present under `/var/log/ZCD7106-20261222-0081R1/`.

## Observe results

- USB: only root hub `1d6b:0002`. No AOAP id. This boot has no `usb 1-1` enumerate line.
- UART2: 1811 bytes, 0 `55 AA`, 390 `e3 66`. UART0: two zero bytes.
- Baud windows at 9600 through 115200 each captured 12 to 14 bytes with `e3 66` fragments. That does not prove those other bauds are the factory rate.
- Audio: headphone volume 0, headphone switch Off, `OM_DACA=0`. Mixer values are codec configuration, not cabin electrical audio.
- FM I2C bus 0: `0x10` and `0x44`. 0071 saw only `0x10`. Chip marks unread.
- SD: `mmc0 ios missing`. The 0081 kernel has `CONFIG_DEBUG_FS` off, so debugfs cannot supply `ios`. Clock sysfs was not saved. dmesg still says `mmc0: new high speed SDXC card`. The card DTB node `mmc@1c0f000` has `bus-width = <1>` and `max-frequency = <400000>`.
- Memory: MemTotal 55976 kB.
- Bluetooth: no Linux HCI class. USB still only the root hub.
- GPIO idle: `PA_DAT=0`, `PE_DAT=0x00001000`, `PF_DAT=0`.

Abe's screen observation for this boot was not separately recorded. The logs show `DIAG DONE`.
