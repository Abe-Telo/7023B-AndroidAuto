# 0086 diagnostic boot, read 2026-12-22 5:31 PM ET

The SD card returned after a radio boot. This read did not write the card. Abe has not yet reported whether either LISTEN window was audible.

## Preserved dumps

| File | SHA-256 |
|---|---|
| `p2-0086.ext4` after install | `16EC5B446C39590AE153D10AB2A049C469648A101132B29E7AB3D50864A48A17` |
| `p2-0086-return.ext4` after this boot | `5905221C5200FA58197F40DEA9ACA3F703F7EA034A71A44FADEA00EC6C2C3410` |
| `p3-0086-return.ext4` after this boot | `73F9B6DACD7199E503B590968195E72AFCF1AEADE2E692834589141B3AF27F1B` |

SPI backup still `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

FAT files still match the 0086 install: runner `00CD68A4…`, test list `F8291A4B…`, FM test `4BAB5038…`, FM helper `708B8759…`. `zImage` unchanged. FAT 12 MHz file `5363CB7E…`, 4 MHz recovery `EECE0CF4…`, 1 MHz recovery `A32A5B2F…`, and 400 kHz rollback `E385CBD3…` remain. Boot magic `eGON.BT0`. FAT copies are in `0086-fat-return/`.

## Build that executed

Kernel `Linux version 6.18.42 ... #16 Mon Dec 21 23:59:10 UTC 2026`. Diagnostic revision `ZCD7106-20261222-0086`. Live p2 OSTree DTB hash `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`, `bus-width=1`, `max-frequency=12000000`. `uEnv.txt` `fdt_file` still names that p2 file.

## Boot timeline

| Point | 0085 | 0086 |
|---|---|---|
| `mmc0` card detect | 0.79 s | 0.78 s |
| p2 mounted | 1.51 s | 1.11 s |
| p2 remount | 8.27 s | 3.64 s |
| p3 mounted | 9.55 s | 4.28 s |
| Launcher start | 12 s | 6 s |
| Runner `STARTED` | 13 s | 7 s |
| `DONE` | 86 s | 76 s |
| `DIAG DONE` | 87 s | 76 s |

USB enumerated at 30.69 s. OnePlus 12 `22d9:2765` was present at the Bluetooth step. Diagnostic skipped LEHU. Android Auto was not tested.

## Test list

Every step recorded `STEP OK`. Countdown was 0. UART capture was skipped. 0084 tones were not replayed. MCU `0x83`/`0x84` were not sent. Seek helpers were not used.

## SD clock and integrity

Live device tree: `bus-width=1`, `max-frequency=12000000`. That is the DTB frequency limit, not a measured clock. `mmc0 ios missing`. `clk_summary missing`.

Uncached `/dev/mmcblk0p2` 1 MiB reads, after `drop_caches`:

| Start s | End s | Duration s | Bytes/s |
|---|---|---|---|
| 53.54 | 54.46 | 0.92 | 1139757 |
| 64.15 | 65.07 | 0.92 | 1139757 |
| 72.54 | 73.47 | 0.93 | 1127501 |

0085 measured 468114 bytes/s. 0086 is about 2.4 times that rate. 12 MHz / 4 MHz is 3. 12 MHz 1-bit theoretical payload is 1,500,000 bytes/s. Repeated reads matched. dmesg reported no mmc0 error. Storage integrity passed.

## FM reception

Identify matched QN8035: CID1 `0x42`, CID2 `0x84`. Pre-init crystal registers: `0x15=0x01`, `0x16=0x08`, `0x17=0x5C`.

Phase 1 standard approved init ACKed: reset `0x00=0x81`, clock source `0x01=0x00`, clock `0x15=0xDC` `0x16=0x02` `0x17=0x54`, then `0x54=0x47`, `0x2D=0xD6`, `0x43=0x10`. Phase 1 skipped `0x19` and `0x47`. Clock readback matched. Calibration STATUS1 `0x89`, FSM 0 STBY. Tune ACKed channel `0x07=0xA6`, `0x0A=0x7B`. Receive ACKed `0x00=0x11`. Volume ACKed analog gain 3, `0x14=0x43`.

Phase 1 status:

- RSSI `0x03=0x68` = 104, 61 dBuV
- SNR `0x02=0x23` = 35
- STATUS1 `0x04=0x5C`, FSM `5` RECEIVING
- stereo locked
- AGC settled
- SYSTEM1 `0x11`
- channel `0xA6` / `0x7B`

Reception was established on WLTW 106.7. Phase 2 complete factory init and station-set did not run.

The later status after mute restore is standby: RSSI 0, FSM 0, SYSTEM1 `0x21`. That post-restore reading is not the reception result.

## Audio path that did run

Because reception was established, both cabin listen windows ran.

Gain 3 listen: tuner analog gain 3, UI volume 5, factory FM analog `OM_DACA=0x3F048414`, HPVOL 20, headphone switch On, AuxDevice source `0x42` ACKed. Listen 15 s. Mute restored: AuxDevice mute ACKed, tuner standby, headphone switch Off, volume 0, `OM_DACA=0x33048400`.

Gain 7 listen: tuner analog gain 7, `0x14=0x47`, same UI volume 5 and factory FM analog path. AuxDevice `0x42` ACKed. Listen 15 s. Mute restored again.

Software cannot observe the speakers. Cabin sound remains UNKNOWN until Abe reports what he heard in each LISTEN window.

## Repeat

Do not rerun 0086. Do not raise volume. Do not rewrite the card until Abe reports the cabin result and approves another revision. Do not send MCU `0x83`/`0x84`. Phase 2 was not required on this boot.
