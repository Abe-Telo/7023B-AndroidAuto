# 0084 diagnostic boot, read 2026-12-22 4:00 PM ET

The SD card returned after a radio boot. This read did not write the card.

## Preserved dumps

| File | SHA-256 |
|---|---|
| `p2-0084.ext4` after install | `5DE7806A1F32F7F3DAF33862C221DAB8A002A4ADE3E0C49728EE3C12CB5EFE16` |
| `p2-0084-return.ext4` after this boot | `7AAC75EF715C91985E40F7F1DBA91E44A4B2C348096A881CAF660BA514F17194` |
| `p3-0084-return.ext4` after this boot | `EF8258AEF0438FA8D5CB59DBEC6CDC2EE9F81214BF3221E05A5638A367A3BDB8` |

SPI backup still `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

FAT files still match the 0084 install: runner `46A041FD…`, test list `A389E8BB…`, audio test `D7100FC6…`. `zImage` unchanged. FAT DTB still `A32A5B2F…`. 400 kHz rollback still on FAT. Tone WAV still `7BEB68E4…`. Boot magic `eGON.BT0` was read during the 3:58 PM ET dump.

## Build that executed

Kernel `Linux version 6.18.42 ... #16 Mon Dec 21 23:59:10 UTC 2026`. OSTree `d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf`. Diagnostic revision `ZCD7106-20261222-0084`.

p2 launcher is 1155 bytes, hash `ECF8485BF94E6A3F275A1733C186BFEBF7700BE17D7582B78C2C28CF32B25177`. `/etc/zcd-diag` names 0084. Loaded test list matches the 0084 conf. Live p2 OSTree DTB hash `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`, `bus-width=1`, `max-frequency=1000000`. `uEnv.txt` `fdt_file` still names that p2 file.

Original 0081 `board-probe.log` size 74109 and original `uart2-raw.bin` 7956 bytes, hash `1891DBAB…`, remain. 0081R1, 0082, and 0083 launcher lines remain.

## Boot timeline

| Point | 0082 | 0083 | 0084 |
|---|---|---|---|
| `mmc0` card detect | 0.78 s | 0.78 s | 0.78 s |
| p2 mounted | 6.83 s | 6.83 s | 3.29 s |
| p2 remount | 71.32 s | 71.18 s | 28.86 s |
| p3 mounted | 84.55 s | 84.48 s | 34.49 s |
| Launcher start | 99 s | 99 s | 41 s |
| Runner `STARTED` | 105 s | 105 s | 44 s |
| `DONE` | 208 s | 321 s | 139 s |
| `DIAG DONE` | 210 s | 326 s | 141 s |
| `STARTED` to `DONE` | 103 s | 216 s | 95 s |

0084 USB enumerated at 33.94 s. OnePlus 12 `22d9:2765` stayed connected. Diagnostic skipped LEHU. Android Auto was not tested.

The 0084 runner marks are written after each step body, during the zero countdown. They are not the step start times. Audio playback finished before the 67 s mark. The first uncached read ran 72.36–81.16 s.

## Test list

Every step recorded `STEP OK`. Countdown was 0. UART and FM identify were not repeated. 0084 UART captures are empty because capture was skipped.

## SD clock

Live device tree: `bus-width=1`, `max-frequency=1000000`. That is the DTB frequency limit, not a measured clock. `mmc0 ios missing`. `clk_summary missing`. `CONFIG_DEBUG_FS` is off. The log itself says `mmc0 dt max-frequency is the configured limit, not the measured clock`.

Uncached `/dev/mmcblk0p2` 1 MiB reads, after `drop_caches`:

| Start s | End s | Duration s | Bytes/s |
|---|---|---|---|
| 72.36 | 81.16 | 8.80 | 119156 |
| 98.51 | 107.31 | 8.80 | 119156 |
| 127.55 | 136.35 | 8.80 | 119156 |

0083 measured 47227 bytes/s on the first two reads. 0084 is 2.52 times that rate. 1 MHz / 400 kHz is 2.5. 1 MHz 1-bit theoretical payload is 125000 bytes/s. 400 kHz 1-bit theoretical payload is 50000 bytes/s. The measured rate matches 1 MHz 1-bit operation. The actual MMC clock register was not read. Do not advance to 4 MHz or 12 MHz without approval.

## Audio

Factory analog init ran. After the write, `OM_DACA=0xCC068614`. Mixer Left/Right DAC and FM switches were On. HPVOL stayed 20. Headphone source stayed DAC. Mixers stayed disabled, matching factory music play.

The first tone started `tinyplay`, then reapplied the factory analog write, then dumped registers. During that first tone, `OM_DACA=0xCCE68614`: mixer DAC+FM bits remained, and HPCOM returned to direct with COMPTEN on. The rewrite during first playback did not hold `0xCC068614`.

The second tone used the same sequence. During that second tone, `OM_DACA=0xCC068614` held.

0082 playback used `OM_DACA=0xCCE08014`: HPCOM direct, COMPTEN on, mixer bits off.

Every logged AuxDevice write ACKed, `rc=0`. Both `tinyplay` results were `rc=0`. Mute restore ran: AuxDevice mute ACKed, headphone switch Off, volume 0. After restore, `OM_DACA=0xC0068600`. 0082 mute restore left `OM_DACA=0xC0E08000`. Cabin sound is unknown until Abe reports whether the tones were heard.

## Repeat

Do not rerun 0084. Do not raise volume. Do not rewrite the card until Abe approves another revision. Do not advance to 4 MHz automatically.
