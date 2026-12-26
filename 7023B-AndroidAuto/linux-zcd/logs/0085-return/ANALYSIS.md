# 0085 diagnostic boot, read 2026-12-22 4:42 PM ET

The SD card returned after a radio boot. This read did not write the card. Abe reported no sound.

## Preserved dumps

| File | SHA-256 |
|---|---|
| `p2-0085.ext4` after install | `0D97EF9C5717BC5E4C4DE246DA3FE46DAA64B0CB9024801C963F814F1707066E` |
| `p2-0085-return.ext4` after this boot | `E87763FDD15310CBD3E907BA036043875721957186DEB4423018285089BF8347` |
| `p3-0085-return.ext4` after this boot | `91E73817A008157924E4B28EC7F98B179234F951679CEAFA29A16F70AD4DFC42` |

SPI backup still `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

FAT files still match the 0085 install: runner `09B7AD7D…`, test list `876492CC…`, FM test `AAB4FAAC…`. `zImage` unchanged. FAT 1 MHz recovery `A32A5B2F…` and 400 kHz rollback `E385CBD3…` remain. Boot magic `eGON.BT0`.

## Build that executed

Kernel `Linux version 6.18.42 ... #16 Mon Dec 21 23:59:10 UTC 2026`. Diagnostic revision `ZCD7106-20261222-0085`. Live p2 OSTree DTB hash `EECE0CF4742A26172D7411834765759B62931A5D54A1204C1967D8304FD28167`, `bus-width=1`, `max-frequency=4000000`. `uEnv.txt` `fdt_file` still names that p2 file.

## Boot timeline

| Point | 0084 | 0085 |
|---|---|---|
| `mmc0` card detect | 0.78 s | 0.79 s |
| p2 mounted | 3.29 s | 1.51 s |
| p2 remount | 28.86 s | 8.27 s |
| p3 mounted | 34.49 s | 9.55 s |
| Launcher start | 41 s | 12 s |
| Runner `STARTED` | 44 s | 13 s |
| `DONE` | 139 s | 86 s |
| `DIAG DONE` | 141 s | 87 s |

USB enumerated at 30.60 s. OnePlus 12 `22d9:2765` was present at the Bluetooth step. Diagnostic skipped LEHU. Android Auto was not tested.

## Test list

Every step recorded `STEP OK`. Countdown was 0. UART capture was skipped. 0084 tones were not replayed. MCU `0x83`/`0x84` were not sent.

## SD clock and integrity

Live device tree: `bus-width=1`, `max-frequency=4000000`. That is the DTB frequency limit, not a measured clock. `mmc0 ios missing`. `clk_summary missing`.

Uncached `/dev/mmcblk0p2` 1 MiB reads, after `drop_caches`:

| Start s | End s | Duration s | Bytes/s |
|---|---|---|---|
| 48.87 | 51.11 | 2.24 | 468114 |
| 64.92 | 67.16 | 2.24 | 468114 |
| 78.77 | 81.01 | 2.24 | 468114 |

0084 measured 119156 bytes/s. 0085 is 3.93 times that rate. 4 MHz / 1 MHz is 4. 4 MHz 1-bit theoretical payload is 500000 bytes/s. Repeated reads matched. dmesg reported no mmc0 error. Storage integrity passed. Do not advance beyond 4 MHz without approval.

## FM reception

Identify matched QN8035: CID1 `0x42`, CID2 `0x84`. Pre-tune snapshot: `0x00=0x21`, `0x07=0x30`, `0x0A=0x7A`, `0x14=0x47`. Crystal registers, read only: `0x15=0x01`, `0x16=0x08`, `0x17=0x5C`. Factory `fm.drv` init writes `0x15=0xDC`, `0x16=0x02`, `0x17=0x54`. Those crystal writes were not deployed.

Tune ACKed: `0x07=0xA6`, `0x0A=0x7B`. Receive ACKed: `0x00=0x11`. Volume ACKed: `0x14=0x43`. Channel readback stayed `0xA6` / `0x7B`.

Both status reads:

- RSSI `0x03=0x00`
- SNR `0x02=0x5A`
- STATUS1 `0x04=0x19`, FSM `1` RESET, not RECEIVING
- stereo bit indicates mono
- AGC not settled

Reception was not established. Cabin silence is not a confirmed amplifier failure.

## Audio path that did run

Factory FM analog write held `OM_DACA=0x3F048414`. FM mixer switches were On. HPVOL 20. Headphone source Mixer. AuxDevice source `0x42` ACKed at UI volume 5. Mute restore ran: AuxDevice mute ACKed, tuner mute `0x14=0xC3`, standby `0x00=0x21`, headphone switch Off, volume 0. After restore, `OM_DACA=0x33048400`.

Abe reported no sound. Because FM reception was not established, that cabin result does not confirm an amplifier failure.

## Repeat

Do not rerun 0085. Do not raise volume. Do not rewrite the card until Abe approves another revision. Do not send MCU `0x83`/`0x84`. Do not write crystal or manufacturing tuner registers without a later named approval and a technical check of those exact bytes.
