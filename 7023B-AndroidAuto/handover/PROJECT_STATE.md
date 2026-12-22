# PROJECT_STATE.md

Current subsystem state, verified 2026-12-22 3:08 PM ET.

Status words: VERIFIED, PARTIAL, FAILED, UNKNOWN, NOT STARTED.

A register write or a successful function return is not enough to mark a cabin or glass result VERIFIED.

## Deployment snapshot

| Item | State |
|---|---|
| Image on the SD card | Kernel remains `ZCD7106-20261221-0081`. On-card `zImage` SHA-256 `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. Diagnostic revision `ZCD7106-20261222-0083`. Installed p2 `60B86E95B95350CFB5DE2BECC56D3EA3C4106FD23A37FAB759AB0EF9071B42BC`. FAT runner `C409D9616FF8665BB9299F70BCD265135B641EE93C4A866FA070846960475493`. Test list `23C8EB74719C9D35C3717D9B4263FAF602A7E2683E64CBC7C8FD12C13C2C3DBE`. Boot DTB is the 1 MHz / 1-bit file `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`. 400 kHz rollback `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE` remains on FAT. |
| Card location | Ejected from the PC Realtek reader at 3:08 PM ET. Disk 1 is no longer listed. Not in the radio yet. |
| Card safe to remove | Yes. `D:` ejected at 3:08 PM ET. |
| Latest completed physical test | 0082 diagnostic boot, read 2:29 PM ET. All 10 steps `STEP OK`. `DIAG DONE` at 208 s. Abe reported at 2:32 PM ET that neither tone was audible. AuxDevice PASS, codec PASS, ALSA PASS, cabin sound FAIL. |
| Latest diagnostic records | `f1c200s-linux-zcd/output/card-read/extract-0082-return/`. Return dumps `p2-0082-return.ext4` and `p3-0082-return.ext4`. 0081R1 dumps remain. 0082 FAT preserved in `0082-fat-preserve-pre-0083/`. Pre-install p2 dump `p2-0083-pre.ext4` hash `880653085CDB57561F24B2E2F14BAF80A72E82BE2689315B55BF08CE25585934`. |
| Operations running | No SD write, no SPI write, no MCU operation. 0083 install finished. |
| Raw boot-magic re-read this session | `eGON.BT0` re-read 3:07 PM ET after the 0083 write. FAT `zImage` hash unchanged. Boot DTB is now the 1 MHz file. |
| MP5 backup | VERIFIED. `spi-original.bin` SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, rechecked 3:07 PM ET. |
| Prepared next revision | `ZCD7106-20261222-0083` is installed. Radio has not booted it. Observe-only: analog registers, FM factory plan, SD device throughput. Does not replay 0082 tones. |
| MCU backup | Does not exist. |

## Subsystems

### BootROM and SD boot

- Status: VERIFIED
- Latest measurement: Front microSD is BootROM SDC0. RAW01/RAW02 booted from SRAM. Linux images boot from the card before SPI. 0081 reached DIAG DONE.
- Evidence: `DEVICE_PROFILE.md`, `RESEARCH.md`, 0081 logs
- Build: RAW01, later Linux 0074 through 0081
- Blocker: SD still runs 400 kHz, 1-bit. 25 MHz / 4-bit failed partition scan. The 0081 card DTB node `mmc@1c0f000` has `bus-width = <1>` and `max-frequency = <400000>`. 0081 dmesg says `mmc0: new high speed SDXC card`; that names the card type. Clock sysfs was not saved.
- Next: Abe approved the 0083 Disk 1 write at 2:52 PM ET. The card now boots the 1 MHz / 1-bit DTB `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`. The 400 kHz rollback remains on FAT. 1 MHz has not booted on the radio yet. Do not advance to 4 MHz or 12 MHz until 1 MHz has booted. If 1 MHz fails to boot, restore the 400 kHz DTB after the card returns.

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
- Latest measurement: 0082 ACKed every AuxDevice byte at `0x44`, played both tones through ALSA, powered the codec (`OM_DACA=0xCCE08014`, headphone volume 20, switch On), and restored mute. Abe reported at 2:32 PM ET that neither tone was audible. AuxDevice PASS, codec PASS, ALSA PASS, cabin sound FAIL. 0074 powered the codec and the cabin stayed silent. 0081 left the headphone path off.
- Evidence: `extract-0082-return/r82/audio-commands.log`, `extract-0082-return/r82/board-probe.log`, 0074 and 0081 logs
- Build: 0082
- Blocker: 0081 never powered the headphone path. Factory playback is the SoC codec, default interface 1. IIS exists in `audio.drv` and `iis_para`, and is requested only if CHANGE_IF selects IIS. PD7–PD11 are LCD_D11–D15 mux 2 while the panel is on, and I2S mux 3 conflicts with those LCD pins. Amplifier chips are unphotographed. PAM8301 is the Lctech board, not this radio. Factory `AuxDevice.drv` talks TWI0 slave `0x44` with PT2313/TDA7313 command bytes. The chip mark is unread. Linux never initializes that processor. An uninitialized PT2313/TDA7313-class processor can leave cabin speakers muted or attenuated even if the codec path is on. 0074 powered the codec and the cabin stayed silent. 0081 and 0081R1 left the headphone path off, so those runs do not retest the cabin.
- Next: Do not replay the 0082 tones and do not raise volume. Factory music uses AuxDevice source `0x49`, stereo 2. Factory `audio.drv` method=1 uses HPCOM floating and mixer DAC+FM bits; 0082 used HPCOM direct and mixer off. MCU `0x83`/`0x84` remain unsent. 0083 is installed and observes analog registers only. A later approved listen needs a meaningful analog or FM-path correction.

### Bluetooth

- Status: PARTIAL
- Latest measurement: Factory name CAR-KIT, PIN 0000. Abe confirmed CAR-KIT Bluetooth was available during SD boot. Bluetooth company id `0x05D6` is JieLi. 0081 and 0081R1 Linux observe saw only USB host `1d6b:0002` and no HCI device. Factory `dsk_bluetooth.c` opens `b:\USER\UART_COM`. Ioctl 9 returns the mode byte written by receive `0x14`. Ioctl 10 returns the 30-byte buffer filled by receive `0x15`. Ioctl 11 uses the second 30-byte buffer filled by receive `0x19`. `key_ic` prints `open bt file` when that same UART handle fails.
- Evidence: Product Info, Abe 0081 report, 0081 logs, extracted `desktop.mod`, `internal/zcd7106-mcu-offline-decode.md`
- Build: 0081
- Blocker: Linux has no HCI path. The Bluetooth processor operates independently of Linux HCI. The module is not an ESP32. `aa-stack` stayed skipped.
- Next: Do not treat missing Linux HCI as missing Bluetooth. Production source now refuses `bt on`, which would have attached HCI on ttyS1. Factory Bluetooth stays on `UART_COM`. Those production gates are not on the current diagnostic card.

### USB

- Status: PARTIAL
- Latest measurement: Front socket is USB-A host. 0074 saw a phone connect, then babble and disconnects. The post-install boot enumerated high-speed USB device 2 at 242 s and device 3 at 283 s, then both disconnected. 0081R1 USB observe saw only root hub `1d6b:0002`. No AOAP id. Factory `usb_port_type=2`. VBUS unmeasured.
- Evidence: `RESEARCH.md`, 0074 logs, `extract-0081-ext/messages`, `extract-0081r1-return/`
- Build: 0074, and the 0081 kernel on the 0081R1 boot
- Blocker: Front USB-A must stay unplugged from the PC. Phone AOAP is not started. 0081R1 did not record an AOAP id.
- Next: Keep the port for a later phone test. Do not plug it into the laptop. Production source ships LEHU udev rules and records USB ids at LEHU start. Those production source changes are not on the diagnostic card.

### FM radio

- Status: PARTIAL. Linux observe ran. No FM driver.
- Latest measurement: 0082 `i2cdetect -y 0` saw slaves `0x10` and `0x44`. Identify reads at `0x10`: `0x00=0x21`, `0x06=0x84`, `0x07=0x30`, `0x0A=0x7A`, `0x14=0x47`, `0x1B=0x70`. QN8035 datasheet CID2 register `0x06` default is `0x84` and channel register `0x07` default is `0x30`. Those two reads match QN8035. Chip mark unread. No tuner configuration was written. `0x44` is the AuxDevice slave, not the FM tuner.
- Evidence: extracted `fm.drv`, `extract-0082-return/r82/board-probe.log`, QN8035 datasheet Rev 0.08
- Build: 0082 identify
- Blocker: Tuner chip is unphotographed. Linux has no FM driver for this radio.
- Next: Treat QN8035 as the working tuner identity from the CID2 read, still unconfirmed by a chip photo. Factory init at `fm.drv` `0x8d4` is recovered. QN8035 analog outputs are ALO and ARO. Installed 0083 prints the factory FM playback plan and does not write tuner registers.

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
- Next: Continue LEHU and wired AOAP work on the production track. Host-side LEHU cannot run here: `/usr/bin/lehu` is an ARM binary. Diagnostic images skip LEHU. Production source now refuses ESP32 `bt on` and `wifi on`, adds LEHU USB udev rules, records USB ids, speed, and manufacturer at LEHU start, and takes a second USB sample 8 s later. Those source changes are not on the diagnostic card. The 0081R1 boot had no phone connected, so Android Auto was not tested. Do not start another full LEHU car boot for a minor change. Remaining goals are performance, hardware integration, and reliability.

### Linux performance and startup time

- Status: PARTIAL
- Latest measurement: 0082 kernel start 0.00 s. p2 mounted 6.83 s. p2 remount 71.32 s. p3 mounted 84.55 s. No `LEHU-MAPS` lookup. Launcher start 99 s. Runner `STARTED` 105 s. Tests 125–203 s. `DIAG DONE` 208 s. crng 270.8 s. 0081R1 `DIAG DONE` was 326 s. SD remains 400 kHz, 1-bit. Timed `/bin/busybox` read reported 0 s and is not SD throughput.
- Evidence: `extract-0082-return/`, `extract-0081r1-return/`
- Build: diagnostic revision 0082
- Blocker: Slow SD clock. The timed read hit cache. Actual clock `ios` is still unavailable.
- Next: Installed 0083 times a read of `/dev/mmcblk0p2`. The card now boots the 1 MHz / 1-bit DTB. 0082 `DIAG DONE` was 208 s at 400 kHz. 1 MHz duration is unknown until the radio boots. Do not advance to 4 MHz or 12 MHz until 1 MHz has booted.

### Direct computer communication

- Status: FAILED for front USB-A to PC. PARTIAL for SD card as the data path.
- Latest measurement: No safe A-to-A cable. FEL VBUS switch unmeasured. Logs return on the SD card and are read in the PC reader.
- Evidence: `RESEARCH.md`, USB-00
- Build: none
- Blocker: Front USB-A VBUS and host role.
- Next: Keep using the SD card for logs. Do not invent a USB cable procedure.
