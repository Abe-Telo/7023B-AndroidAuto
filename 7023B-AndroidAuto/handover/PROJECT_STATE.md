# PROJECT_STATE.md

Current subsystem state, verified 2026-12-22 2:52 AM ET.

Status words: VERIFIED, PARTIAL, FAILED, UNKNOWN, NOT STARTED.

A register write or a successful function return is not enough to mark a cabin or glass result VERIFIED.

## Deployment snapshot

| Item | State |
|---|---|
| Image on the SD card | Kernel and DTB remain `ZCD7106-20261221-0081`. On-card `zImage` SHA-256 `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`, DTB `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. Diagnostic revision is now `ZCD7106-20261222-0081R1`. Live p2 SHA-256 `0B2E8389301795ED3BEC47556F56C78942F3259D7934157CAFAA899269918E3B`. p2 `S47board-probe` is the 1157-byte FAT launcher, hash `946F82D2BD1AB6B782B1C17D533A5EE8F4FD4FDF7F6AF14D30D281C9039F4391`. FAT `zcd-runner.sh` hash `14AE71D426DA0060DD587A85D0D664F3657E620574759263496691C4F60DD8F6`. Preserved `zcd-tests.conf` hash `F13191F618B4ABED1F677BF258D8788C09C64708038FF6CFA3F39D9F6C04D717`. `usb-observe` `703B011D1A84DE3568FEC78E0C181C227A368278C5BDCD0EC3031E518C0FF4A9`. `zcd-mcu-parse` `3EE7E55F26443839A22514043EFC9E42168C22985595582DEC72CD59E7BCA914`. p3 remains `F068A7BA2ECF6EA2FBBDB6F70ED26BD885BD3B3CFF72A09FF05A723A55965D13`. Previous 0081 logs were left in place. |
| Card location | In the PC Realtek reader. Disk 1 present. `D:` mounted, FAT. Windows reports volume size 8357888 bytes. Not in the radio. |
| Card safe to remove | No. `D:` is mounted. Eject in Windows first. Journal-safe repair finished 2:52 AM ET. |
| Latest completed physical test | Post-install 0081 boot, read 2:23 AM ET. That boot was a deployment failure: journal replay truncated the p2 runner. Original 0081 car run remains the last completed diagnostic sequence. 0081R1 has not been booted in the radio. |
| Latest diagnostic records | `f1c200s-linux-zcd/output/card-read/extract-0081-ext/`. Pre-repair dumps `p2-0081-pre-repair.ext4` and `p3-0081-pre-repair.ext4`. Live post-repair dumps `p2-0081r1-live.ext4` and `p3-0081r1-live.ext4`. Original 0081 extract remains in `extract-0081/`. |
| Operations running | No SD write, no SPI write, no MCU operation. |
| Raw boot-magic re-read this session | Install log recorded `eGON.BT0` after the 0081R1 write. FAT `zImage` and DTB hashes rechecked 2:47 AM ET and unchanged. |
| MP5 backup | VERIFIED. `spi-original.bin` SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, rechecked 2:47 AM ET. |
| MCU backup | Does not exist. |

## Subsystems

### BootROM and SD boot

- Status: VERIFIED
- Latest measurement: Front microSD is BootROM SDC0. RAW01/RAW02 booted from SRAM. Linux images boot from the card before SPI. 0081 reached DIAG DONE.
- Evidence: `DEVICE_PROFILE.md`, `RESEARCH.md`, 0081 logs
- Build: RAW01, later Linux 0074 through 0081
- Blocker: SD still runs 400 kHz, 1-bit. 25 MHz / 4-bit failed partition scan. The 0081 card DTB has `bus-width = <1>` and `max-frequency = <400000>`. 0081 dmesg says `mmc0: new high speed SDXC card`; that names the card type. Clock sysfs was not saved.
- Next: Keep the slow card clock until a later approved speed test. The 2:23 AM ET boot's `mmc` step did not run. Journal recovery delayed that p2 mount to 65 s. The 0081R1 repair committed a clean p2 journal. Do not rewrite the card again for this repair.

### CPU, clocks, timer, and DRAM

- Status: VERIFIED for CPU id, factory clocks, and 64 MB DRAM after DRM04. Earlier DRM01–DRM03 training failures are historical.
- Latest measurement: MIDR `0x41069265`. DRM03 clocks CPU 408 MHz, AHB 204 MHz, APB 102 MHz, peripheral 816 MHz. DRM04 DRAM 64 MB, DDR, 0 mismatches. Factory DRAM 168 MHz, 16-bit.
- Evidence: `DEVICE_PROFILE.md`, `NEXT_STEPS.md`, DRM notes
- Build: RAW03, DRM03, DRM04
- Blocker: SoC package mark is unread. F1C200S is the working identity because DRAM size is 64 MB.
- Next: Photograph the SoC when the board is already open for another approved reason. Do not reopen DRAM bring-up.

### SPI flash

- Status: VERIFIED
- Latest measurement: JEDEC `1C 70 17`, 8 MB. Backup hash `0D7C0ED9…21498`. Chip was restored from that backup on 2026-12-16 after an interrupted update. Radio came back.
- Evidence: `SPI_RECOVERY.md`, `firmware/original/README.md`, hash recheck this session
- Build: SPIREC-20261216A
- Blocker: None for backup. Do not write the chip.
- Next: Leave the chip and the backup untouched.

### Original factory firmware

- Status: VERIFIED as present and recoverable. PARTIAL as a Linux replacement.
- Latest measurement: Platform `ZCD7106-6925C-V2.0`, build timestamp `2021.10.22 19:35:21`, Melis/ePDK, extracted under `firmware/extracted`.
- Evidence: Product Info, SPI backup, extracted tree
- Build: factory SPI image
- Blocker: Custom Linux does not yet replace factory MCU-owned functions.
- Next: Keep factory SPI as the fallback. Continue Linux board port from SD.

### MCU firmware

- Status: UNKNOWN for the bytes. VERIFIED that the screen names V129.49 and that the MP5 backup does not contain the MCU image.
- Latest measurement: No MCU dump exists. Software extraction has not been established and has not been proven impossible.
- Evidence: `MCU_REVERSE_ENGINEERING.md`, `internal/zcd7106-mcu-update-handler.md`, `internal/zcd7106-mcu-offline-decode.md`
- Build: none
- Blocker: Factory update path serves a BFU file to the MCU. It does not read MCU flash back. No verified V129.49 dump from this radio was found.
- Next: Continue software MCU identification from factory firmware and saved captures. The listen-only parser `zcd-mcu-parse` implements the verified `55 AA` checksum. Do not run FW Update MCU. Do not install donor firmware. Motherboard extraction stays postponed.

### Display and backlight

- Status: PARTIAL
- Latest measurement: Factory panel 800×480, timing ht 1055, vt 1050, hbp 215, vbp 34, dclk div 8, PWM0 on PE12. Linux diagnostic images show a usable console. Abe has seen the 0076 prompt list and later diagnostic screens.
- Evidence: `factory-script-pins.txt`, 0075/0076/0081 car runs
- Build: DRM10 onward for SRAM display; Linux 0072+ for the console
- Blocker: Early DRM images showed glass pictures that did not match the framebuffer. That SRAM display path is historical. Linux backlight and panel are usable enough for diagnostics. Full LEHU UI was slow on 0074.
- Next: Do not repeat DRM glass experiments. Keep the factory timing already used by the Linux port.

### Touchscreen

- Status: PARTIAL
- Latest measurement: Factory `touchpanel_type=0` resistive. 0075 captured `1c24800.rtp`, BTN_TOUCH, ABS_X 3863–3889, ABS_Y 853 and 1429. 0072 set `TP_EN` and touch worked. 0074 Abe said touch was very slow.
- Evidence: `app_config.fex`, 0075 log read, 0074 user report
- Build: 0072, 0074, 0075
- Blocker: Calibration and speed. SD clock contributes to UI lag.
- Next: Do not rerun a touch-only car test. Fix calibration later against saved coordinates and a faster approved image.

### Physical buttons

- Status: FAILED on SoC GPIO and KEYADC. PARTIAL on the factory MCU path. UNKNOWN on Linux UART.
- Latest measurement: 0081 KEYADC DATA0 stayed `0x00000020`. No button step changed GPIO, KEYADC, or LRADC. Offline firmware read: MCU receive `0x13` posts key event `0x1A` to `key_ic`. Linux UART2 still has no `55 AA` frames.
- Evidence: `extract-0081`, 0079 and 0080 reads, `MCU_REVERSE_ENGINEERING.md`
- Build: 0075, 0079, 0080, 0081
- Blocker: Front buttons did not appear on the watched SoC pins. Saved UART2 `e3 66` frames are not button ids.
- Next: Keep listen-only. Do not send a guessed button poll. Do not repeat the 0081 button steps.

### Volume knob

- Status: VERIFIED for the PF4/PF5 volume knob. FAILED for the second knob on PE9/PE10.
- Latest measurement: 0075 `soc:knob_pf` captured 147 `REL_WHEEL` steps. 0081 second-knob steps moved the volume knob instead; PE9/PE10 stayed 0.
- Evidence: 0075 and 0081 logs
- Build: 0074, 0075, 0081
- Blocker: Second knob never produced PE9/PE10 IRQs.
- Next: `key_ic` reads `key_ic_para` knob pins and also talks to `UART_COM`. Treat the second knob as an MCU or unread path. Do not repeat the same PE9/PE10 watch.

### Audio codec and amplifier

- Status: PARTIAL
- Latest measurement: 0074 tone powered the SoC headphone path, `OM_DACA=0xCCE0803A`, and the cabin stayed silent. 0081 `tinyplay` ran into a disabled headphone path: Headphone Playback Volume 0, Headphone Playback Switch Off, mixer DAC switches Off, `OM_DACA=0x00000000`. Abe heard no tone. 0081 audio is inconclusive. It is not an external amplifier or MCU failure.
- Evidence: 0073, 0074, 0081 logs; `internal/zcd7106-corrected-audio-diag.md`; `docs/audio.md` is the Lctech board, not this radio
- Build: 0074, 0081
- Blocker: 0081 never powered the headphone path. Factory playback is the SoC codec, default interface 1. IIS exists in `audio.drv` and `iis_para`, and is requested only if CHANGE_IF selects IIS. PD7–PD11 are LCD_D11–D15 mux 2 while the panel is on, and I2S mux 3 conflicts with those LCD pins. Amplifier chips are unphotographed. PAM8301 is the Lctech board, not this radio.
- Next: Distinguish electrical audio output from codec register configuration. The 0081R1 `audio` step dumps mixer and codec registers read-only. Do not repeat 0074. Factory volume uses PLAY ioctl `0x19` and MCU host `0x83`/`0x84`. Cabin-amp command is still unnamed. Do not write codec or amplifier registers without approval. Production source `S41audio` still names the Lctech PAM8301 path in comments only; mixer writes stay skipped on diagnostic images.

### Bluetooth

- Status: PARTIAL
- Latest measurement: Factory name CAR-KIT, PIN 0000. Abe confirmed CAR-KIT Bluetooth was available during SD boot. Bluetooth company id `0x05D6` is JieLi. 0081 Linux observe step saw only USB host `1d6b:0002` and no HCI device. Factory `dsk_bluetooth.c` opens `b:\USER\UART_COM`. Ioctl 9 returns the mode byte written by receive `0x14`. Ioctl 10 returns the 30-byte buffer filled by receive `0x15`. Ioctl 11 uses the second 30-byte buffer filled by receive `0x19`. `key_ic` prints `open bt file` when that same UART handle fails.
- Evidence: Product Info, Abe 0081 report, 0081 logs, extracted `desktop.mod`, `internal/zcd7106-mcu-offline-decode.md`
- Build: 0081
- Blocker: Linux has no HCI path. The Bluetooth processor operates independently of Linux HCI. The module is not an ESP32. `aa-stack` stayed skipped.
- Next: Do not treat missing Linux HCI as missing Bluetooth. Production source now refuses `bt on`, which would have attached HCI on ttyS1. Factory Bluetooth stays on `UART_COM`. Those production gates are not on the current diagnostic card.

### USB

- Status: PARTIAL
- Latest measurement: Front socket is USB-A host. 0074 saw a phone connect, then babble and disconnects. The post-install boot enumerated high-speed USB device 2 at 242 s and device 3 at 283 s, then both disconnected. The saved log has no VID/PID and no babble line. Factory `usb_port_type=2`. VBUS unmeasured.
- Evidence: `RESEARCH.md`, 0074 logs, `extract-0081-ext/messages`
- Build: 0074, and the 0081 kernel on the post-install boot
- Blocker: Front USB-A must stay unplugged from the PC. Phone AOAP is not started. This boot did not record an AOAP id.
- Next: Keep the port for a later phone test. Do not plug it into the laptop. The truncated p2 runner never ran the `usb` observe step. 0081R1 can run that observe step. Production source now ships LEHU udev rules for plugdev USB access, and `S48lehu` records USB ids through `usb-observe` when that helper is present. Those production source changes are not on the diagnostic card.

### FM radio

- Status: NOT STARTED on Linux. PARTIAL as a factory path.
- Latest measurement: none on Linux. Extracted `fm.drv` opens `b:\BUS\TWI0` and has no `UART_COM` string. Candidate slave `0x10`. 0071 I2C scan saw `0x10`.
- Evidence: home screen, extracted `fm.drv`, 0071 scan
- Build: factory firmware
- Blocker: Tuner chip is unphotographed. Linux has no FM driver for this radio.
- Next: The 0081R1 `fm` step runs read-only `i2cdetect -y 0`. Factory `desktop.mod` opens `b:\USER\FM`. Do not send a guessed tuner command.

### Reverse detection

- Status: FAILED on PE11 in the watched runs. Factory script names PE11.
- Latest measurement: 0081 PE11 stayed 0 on all 72 samples, including the reverse step. `PE_DAT` stayed `0x00001000`.
- Evidence: 0079, 0080, 0081 logs
- Build: 0079–0081
- Blocker: PE11 did not change during the reverse step. The reverse wire may be MCU-side, or the step did not assert the factory pin.
- Next: Factory firmware names `reverse_det`, `back_io`, and `Parking_det`. No named MCU reverse UART command was found. Do not repeat the same PE11 watch.

### Backup camera

- Status: PARTIAL
- Latest measurement: 0080 Abe saw a camera image. Log: TVD input 1, `/dev/video1` 720×576, `cam frames 6`, while the status line still said no hsync lock. 0081 captured 5 frames and still logged no hsync lock. 0079 had no lock and Abe was not recorded as seeing a picture.
- Evidence: 0080 and 0081 car reads
- Build: 0080, 0081
- Blocker: hsync-lock status disagrees with the visible 0080 picture. Reverse trigger did not coincide with PE11.
- Next: Do not repeat the camera car step unless a new decode or wiring fact changes the test. Treat 0080 as the visible-picture result.

### Android Auto

- Status: NOT STARTED in the saved Linux logs. Abe stated at 2:19 AM ET that Android Auto, Waze, and touchscreen interaction previously worked. That owner observation is recorded. Saved 0074 logs show LEHU start at 569 s, phone USB connect, then babble, and no completed AOAP session. This diagnostic boot skipped LEHU.
- Latest measurement: Home screen has P-Link, not Auto Play. P-Link is mirror screen, not AOAP. The post-install boot enumerated USB devices and did not start LEHU.
- Evidence: `COMPATIBILITY.md`, 0074 LEHU start at 569 s, Abe 2:19 AM ET statement, `extract-0081-ext/messages`
- Build: 0074 started LEHU; later diagnostic images skip LEHU
- Blocker: MCU, audio, buttons, and a slow SD clock. Genuine Android Auto is not a hidden factory checkbox. Saved logs still do not show a completed AOAP session.
- Next: Continue LEHU and wired AOAP work on the production track. Host-side LEHU cannot run here: `/usr/bin/lehu` is an ARM binary. Diagnostic images skip LEHU. Production source now refuses ESP32 `bt on` and `wifi on`, adds LEHU USB udev rules, and records USB ids at LEHU start. Those source changes are not on the diagnostic card. Do not start another full LEHU car boot for a minor change. Remaining goals are performance, hardware integration, and reliability.

### Linux performance and startup time

- Status: PARTIAL
- Latest measurement: Original 0081 mounted p2 at 6.8 s. The post-install boot needed journal recovery and mounted p2 at 65.7 s, then p3 at 198.9 s. 0075 probe start 144 s, DIAG DONE 246 s. 0081 DIAG DONE 555 s. 0074 LEHU start 569 s. Settings open/back took 1–2 minutes. SD remains 400 kHz, 1-bit.
- Evidence: 0074, 0075, 0081 logs; `extract-0081-ext/messages`; `linux-zcd/BRINGUP.md`
- Build: 0074–0081
- Blocker: Slow SD clock and full LEHU boot time. The 0081R1 repair left p2 clean.
- Next: Continue startup and memory work on the host and in source. Do not repeat 0081. 0081R1 is the repaired diagnostic deployment.

### Direct computer communication

- Status: FAILED for front USB-A to PC. PARTIAL for SD card as the data path.
- Latest measurement: No safe A-to-A cable. FEL VBUS switch unmeasured. Logs return on the SD card and are read in the PC reader.
- Evidence: `RESEARCH.md`, USB-00
- Build: none
- Blocker: Front USB-A VBUS and host role.
- Next: Keep using the SD card for logs. Do not invent a USB cable procedure.
