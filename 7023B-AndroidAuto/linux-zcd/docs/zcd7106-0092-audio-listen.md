# 0092 audio listen-confirm test

Prepared offline on 2026-12-24 after Abe approved 0092 deployment at 9:56 PM ET, subject to final verification and corrections. SPI and MCU were not written. MCU `0x83`/`0x84` stay unsent. Bluetooth UART bytes stay unsent.

## Why this revision exists

0091 AUDIO only listed the mixer. Abe reported that he heard no cabin audio and saw no backup-camera picture. The first 0092 images started at UI volume 30, asked YES/NO, and did not wait for a Bluetooth confirmation. Abe required a muted start, gradual volume, a longer tone, HEARD / NOT HEARD / REPEAT / SKIP, and a packaged-image check of `devmem` and the other hardware-control utilities.

UI volume 30 is inside the factory 0–39 table. The AuxDevice chip byte for UI 30 is `0x09`.

## Packaged RAM utilities

The packaged gzip was unpacked and checked. These files are present and executable:

- `/bin/devmem` → BusyBox
- `/usr/bin/i2cget`, `/usr/bin/i2cset`, `/usr/bin/i2cdump`, `/usr/bin/i2cdetect` → `../../bin/busybox`
- `/usr/sbin` copies of the same I2C names
- `tinymix`, `tinyplay`, `zcd-aux.bin`, `zcd-fm.bin`, `zcd-reg`, `zcd-input-watch`
- tone file `zcd-tone-low.wav`, 1.000 second, stereo 16-bit 48 kHz

BusyBox contains the `devmem`, `i2cget`, `i2cset`, `i2cdump`, and `i2cdetect` applets. An earlier staging link `i2cdetect -> busybox` in `/usr/bin` did not resolve. The packaged image now uses `../../bin/busybox`.

qemu-arm is not installed on the build host, so ARM binaries were checked as executable ARM ELF files in the unpacked gzip. They were not run on the PC.

## What AUDIO START does

After AUDIO START, each path starts muted, ramps UI volume toward 30 in steps of 5, and stays at or below 30. VOL DOWN and VOL UP can change the live volume. The ceiling remains 30.

1. Codec tone: DAC route, factory analog `OM_DACA=0xCC068614`, then `tinyplay` of the 1 second tone four times.
2. AuxDevice tone: factory source `0x49`, then the same four tone plays.
3. FM listen: approved WLTW 106.7 path, source `0x42`, factory FM analog mixer, 8 second listen.
4. Bluetooth listen: wait until READY. Abe plays phone music through CAR-KIT, then source `0x50` runs for 8 seconds. SKIP if CAR-KIT is unavailable. That skip is UNKNOWN, not a failed audio path.
5. LINE IN listen: wait until READY. Plug a cable if one is available, then source `0x41` runs for 8 seconds. SKIP if the cable is disconnected. That skip is UNKNOWN, not a failed audio path.

After each path the screen offers HEARD, NOT HEARD, REPEAT, and SKIP. REPEAT reruns that path. Mute is restored after each path and when AUDIO ends.

Each step logs COMMAND lines, REGISTER values before and after, readback, selected source, and the HEARD / NOT HEARD / SKIP answer. Diagnostic PASS means the listen helper ran. Hardware PASS means at least one path was HEARD. Hardware FAIL means at least one NOT HEARD and no HEARD. SKIP alone leaves hardware UNKNOWN.

RUN ALL skips this interactive listen.

## Other hardware in this image

- Reverse-camera preview is not implemented. CAMERA lists video nodes and records that preview is not implemented. 0080 remains the last visible-picture result.
- CONTROLS watches Linux input for about 32 seconds, shows live knob and key lines when they arrive, and STOP ends the watch. Volume knob PF4/PF5 `REL_WHEEL` is the verified Linux path. Front buttons previously did not appear on watched SoC pins.
- MCU and Bluetooth stay listen-only. No new unverified UART or I2C commands were added.

## Host validation

- `PASS audio_listen_host`
- `PASS production_dispatch`
- `PASS host_0092_ram`
- `MEMORY_0092_OK`
- `IMAGE_CHECK_OK`
- `PREDEPLOY_0092_OK`

Initramfs `zcd-0092.cpio.gz` SHA-256 `447EF3CD4DD1CF51A5B3736FD961488FB8AFA9BEA18EA79679B67EB198F60633`, 4027223 bytes. Boot script `f1c-boot-0092.scr` SHA-256 `89D035BC0CAB2F090BE8854638C087D84DBD2637F6C5216926E9319250F96D82`. In-place initramfs `0x81000000-0x813d7357`. Kernel `zImage` remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. The 12 MHz DTB remains `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`.

## 0092 return, 2026-12-25

The car test ran. Abe marked codec tone, AuxDevice `0x49`, FM `0x42`, and Bluetooth `0x50` NOT HEARD, and skipped LINE IN. `tinyplay` returned 0. AuxDevice slave `0x44` ACKed. Analog `OM_DACA=0xCC068614` read back. FM 106.7 reception was established. Cabin sound FAIL stands. Abe corrected at 1:30 PM ET that the reboot did work. Full notes are in `output/card-read/extract-0092-return/ANALYSIS.md`.
