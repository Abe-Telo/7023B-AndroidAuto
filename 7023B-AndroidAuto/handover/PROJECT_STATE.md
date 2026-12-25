# PROJECT_STATE.md

Current subsystem state, verified 2026-12-24 after offline 0092 validation. 0091 booted. Calibration completed. Menu taps started named tests. FINISH saved the RAM results. Abe reported that he heard no cabin audio and saw no backup-camera picture. TOUCH, USB, SD, and RUN ALL remain `NOT TESTED`. 0092 is validated offline: muted start, UI volume ceiling 30, five listen paths, HEARD / NOT HEARD / REPEAT / SKIP, packaged `devmem` and I2C utilities. Reverse-camera preview is not implemented. The 0089 and 0090 diagnostic records remain on p3. 0086 remains the verified hardware baseline. The card is in the PC reader.

Status words: VERIFIED, PARTIAL, FAILED, UNKNOWN, NOT STARTED.

A register write or a successful function return is not enough to mark a cabin or glass result VERIFIED.

## Deployment snapshot

| Item | State |
|---|---|
| Image on the SD card | Kernel remains `ZCD7106-20261221-0081`. On-card `zImage` SHA-256 `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. Diagnostic revision `ZCD7106-20261223-0091`. Installed p2 `4D2646B326E4EA0A65E0C28E05F9DC1A33F549C951E2497BC11BD7677C6DD368`. Initramfs `A6F0EFDC7F82F56C7AC528A487C12963C85F2B0C37351674EA1681A6A7691B0C`. FAT boot script `E41844BBAD0A540AFED2AC0BCCAFC98A0586EA1707F73B3ECC32028D8C35AA35`. OSTree boot DTB on p2 is the 12 MHz file `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. `uEnv.txt` names that p2 file. FAT 4 MHz recovery `EECE0CF4742A26172D7411834765759B62931A5D54A1204C1967D8304FD28167`. FAT 1 MHz recovery `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`. 400 kHz rollback `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. |
| Card location | In the PC reader after the 0091 return. `D:` is mounted. Leave the card in the reader. |
| Card safe to remove | No. The card stays in the reader until Abe asks to eject it. |
| Latest completed physical test | 0091 return read, 2026-12-24 after 8:34 PM ET. Return p2 matches installed 0091. Calibration completed: `swap=0 invert_x=1 invert_y=0`, center `x=408 y=241`. CONTINUE ran. Menu taps started FM, CONTROLS, CAMERA, BLUETOOTH, MCU, and AUDIO. AUDIO was repeated. FINISH saved the RAM results. TOUCH, USB, SD, and RUN ALL remain `NOT TESTED`. FM tuner reception on 106.7: RSSI 91, stereo 1. The analog `OM_DACA` write failed because `devmem` is missing. Abe reported that he heard no cabin audio and saw no backup-camera picture. |
| Latest diagnostic records | Return p2 `4D2646B326E4EA0A65E0C28E05F9DC1A33F549C951E2497BC11BD7677C6DD368`. Return p3 `317103ADD38DB962478D498F86C28DF2893396065D595114157283BC61E5D664`. Extract `extract-0091-return/`. 0089, 0090, and 0086 dumps remain. |
| Operations running | No SD write, no SPI write, no MCU operation. |
| Raw boot-magic re-read this session | Not re-read. PhysicalDrive1 needs elevation, and the UAC prompt was canceled. FAT boot script and p2 hashes match installed 0091. FAT `zImage` hash unchanged. |
| MP5 backup | VERIFIED. `spi-original.bin` SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, rechecked during the 0091 return FAT hash. |
| Prepared next revision | 0092 is validated offline. Initramfs `447EF3CD4DD1CF51A5B3736FD961488FB8AFA9BEA18EA79679B67EB198F60633`. Boot script `89D035BC0CAB2F090BE8854638C087D84DBD2637F6C5216926E9319250F96D82`. AUDIO START begins muted, ramps to UI volume 30, and asks HEARD / NOT HEARD / REPEAT / SKIP after codec, AuxDevice `0x49`, FM `0x42`, Bluetooth `0x50`, and LINE IN `0x41`. Abe approved 0092 deployment at 9:56 PM ET, subject to that verification. |
| MCU backup | Does not exist. |

## Subsystems

### BootROM and SD boot

- Status: VERIFIED
- Latest measurement: Front microSD is BootROM SDC0. RAW01/RAW02 booted from SRAM. Linux images boot from the card before SPI. 0081 reached DIAG DONE.
- Evidence: `DEVICE_PROFILE.md`, `RESEARCH.md`, 0081 logs
- Build: RAW01, later Linux 0074 through 0081
- Blocker: 25 MHz / 4-bit failed partition scan. 0086 live DTB `max-frequency=12000000` is the configured limit. `mmc0 ios` is missing. Uncached p2 reads at 1139757 bytes/s. 0081 dmesg `mmc0: new high speed SDXC card` names the card type.
- Next: 0086 booted the 12 MHz DTB. Uncached p2 reads were 1139757 bytes/s. Storage integrity passed. 4 MHz remains the verified production limit until Abe approves a production clock change. Do not rewrite the card.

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
- Latest measurement: Factory `touchpanel_type=0` resistive. 0075 captured `1c24800.rtp`, BTN_TOUCH, ABS_X 3863–3889, ABS_Y 853 and 1429. Kernel `sun4i-ts` sets ABS_X and ABS_Y to 0..4095. The 0091 return log shows four-corner calibration `swap=0 invert_x=1 invert_y=0` and a center tap at `x=408 y=241`. CONTINUE worked. Later taps started FM, CONTROLS, CAMERA, BLUETOOTH, MCU, AUDIO, REPEAT, HOME, FINISH, and CONFIRM. The 0090 ignore-choice bug did not recur. The dedicated TOUCH test remains `NOT TESTED`.
- Evidence: `app_config.fex`, 0075 log read, 0074 user report, 0087 `menu.log`, `sun4i-ts.c`, `extract-0091-return/r91/menu.log`, `docs/zcd7106-0091-menu-dispatch.md`
- Build: 0072, 0074, 0075, 0087, 0089, 0090, 0091. 0091 booted and saved results.
- Blocker: Cabin and glass results stay UNKNOWN until Abe reports them. TOUCH, USB, SD, and RUN ALL were not started on this boot.
- Next: Leave the card in the reader. Ask Abe whether he heard FM or cabin audio, whether the camera picture appeared, and whether SAFE TO REMOVE appeared. Do not rerun 0087 or 0088.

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
- Latest measurement: 0091 AUDIO only listed the mixer. Abe reported that he heard no cabin audio. 0086 established FM reception, then ran both cabin listen windows at UI volume 5. 0082 and 0084 already tried UI volume 5 and factory default 20. Cabin sound FAIL stands for those boots where Abe reported silence. 0092 starts muted, ramps to UI volume 30, and records HEARD / NOT HEARD / REPEAT / SKIP after codec, AuxDevice `0x49`, FM `0x42`, Bluetooth `0x50`, and LINE IN `0x41`.
- Evidence: `extract-0086-return/r86/fm-commands.log`, `extract-0086-return/r86/board-probe.log`, `extract-0084-return/r84/audio-commands.log`
- Build: 0086
- Blocker: 0081 never powered the headphone path. Factory playback is the SoC codec, default interface 1. IIS exists in `audio.drv` and `iis_para`, and is requested only if CHANGE_IF selects IIS. PD7–PD11 are LCD_D11–D15 mux 2 while the panel is on, and I2S mux 3 conflicts with those LCD pins. Amplifier chips are unphotographed. PAM8301 is the Lctech board, not this radio. Factory `AuxDevice.drv` talks TWI0 slave `0x44` with PT2313/TDA7313 command bytes. The chip mark is unread. Linux never initializes that processor. An uninitialized PT2313/TDA7313-class processor can leave cabin speakers muted or attenuated even if the codec path is on. 0074 powered the codec and the cabin stayed silent. 0081 and 0081R1 left the headphone path off, so those runs do not retest the cabin.
- Next: Do not rerun 0086. Do not replay 0084. MCU `0x83`/`0x84` remain unsent. Factory source bytes `0x41`, `0x42`, `0x49`, and `0x50` are recovered. AuxDevice plus codec did not produce cabin sound on 0082 or 0084. Amplifier enable remains unconfirmed. 0092 uses UI volume 30, inside the factory 0–39 table. Cabin sound stays UNKNOWN until Abe reports HEARD or NOT HEARD.

### Bluetooth

- Status: PARTIAL
- Latest measurement: Factory name CAR-KIT, PIN 0000. Abe confirmed CAR-KIT Bluetooth was available during SD boot. Bluetooth company id `0x05D6` is JieLi. 0081 and 0081R1 Linux observe saw only USB host `1d6b:0002` and no HCI device. Factory `dsk_bluetooth.c` opens `b:\USER\UART_COM`. Ioctl 8 returns the receive `0x14` source byte. Ioctl 9 returns the mode byte. Ioctl 10 returns the 30-byte buffer filled by receive `0x15`. Ioctl 11 uses the second 30-byte buffer filled by receive `0x19`. Host `0x95` sends the Bluetooth name. Host `0x8C` sends one keypad character. Host `0x94` is sent when receive source becomes 3. `key_ic` prints `open bt file` when that same UART handle fails.
- Evidence: Product Info, Abe 0081 report, 0081 logs, extracted `desktop.mod`, `internal/zcd7106-mcu-offline-decode.md`
- Build: 0081
- Blocker: Linux has no HCI path. The Bluetooth processor operates independently of Linux HCI. The module is not an ESP32. `aa-stack` stayed skipped.
- Next: Linux `ttyS1` is UART0 PE0/PE1 and `ttyS2` is UART2 PE7/PE8. UART1/`ttyS0` is disabled. Factory UART index remains unrecovered because the `startx` plugin caller is unrecovered. Saved Linux UART2 frames remain `e3 66` or `e3 24`, not `55 AA`. Do not transmit unverified commands. Factory Bluetooth stays on `UART_COM`.

### USB

- Status: PARTIAL
- Latest measurement: Front socket is USB-A host. 0086 enumerated OnePlus 12 `22d9:2765` high-speed at 30.69 s and kept it through the diagnostic. No AOAP id. Diagnostic skipped LEHU. 0074 saw a phone connect, then babble and disconnects. Factory `usb_port_type=2`. VBUS unmeasured.
- Evidence: `RESEARCH.md`, 0074 logs, `extract-0081-ext/messages`, `extract-0081r1-return/`
- Build: 0074, and the 0081 kernel on the 0081R1 boot
- Blocker: Front USB-A must stay unplugged from the PC. Phone AOAP is not started. 0081R1 did not record an AOAP id.
- Next: Keep the port for a later phone test. Do not plug it into the laptop. Production source ships LEHU udev rules and records USB ids at LEHU start. Those production source changes are not on the diagnostic card.

### FM radio

- Status: PARTIAL. Linux observe ran. No FM driver.
- Latest measurement: 0086 identify matched QN8035 CID2 `0x84` and CID1 `0x42`. Phase 1 wrote factory clock `0x15=0xDC`, `0x16=0x02`, `0x17=0x54` and `0x54=0x47`, `0x2D=0xD6`, `0x43=0x10`. Tune to WLTW 106.7 ACKed. Receive ACKed. RSSI 104. SNR 35. STATUS1 FSM RECEIVING. Stereo locked. Reception was established. Phase 2 did not run.
- Evidence: extracted `fm.drv`, `extract-0086-return/r86/fm-commands.log`, QN8035 datasheet Rev 0.08
- Build: 0086
- Blocker: Tuner chip is unphotographed. Linux has no FM driver for this radio.
- Next: Preserve the 0086 QN8035 implementation. Develop frequency selection, station scanning, and radio controls from verified factory operations. Do not rerun 0086. Seek helpers stay unused until a later approved test.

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
- Next: 0092 CAMERA lists video nodes and records that reverse preview is not implemented. Treat 0080 as the visible-picture result. Do not claim a 0092 camera picture.

### Android Auto

- Status: NOT STARTED in the saved Linux logs. Abe stated at 2:19 AM ET that Android Auto, Waze, and touchscreen interaction previously worked. That owner observation is recorded. Saved 0074 logs show LEHU start at 569 s, phone USB connect, then babble, and no completed AOAP session. This diagnostic boot skipped LEHU.
- Latest measurement: Home screen has P-Link, not Auto Play. P-Link is mirror screen, not AOAP. The post-install boot enumerated USB devices and did not start LEHU.
- Evidence: `COMPATIBILITY.md`, 0074 LEHU start at 569 s, Abe 2:19 AM ET statement, `extract-0081-ext/messages`
- Build: 0074 started LEHU; later diagnostic images skip LEHU
- Blocker: MCU, audio, buttons, and a slow SD clock. Genuine Android Auto is not a hidden factory checkbox. Saved logs still do not show a completed AOAP session.
- Next: Android Auto and Waze were previously demonstrated. Do not require another full Android Auto test yet. Production optimization continues independently. Diagnostic images still skip LEHU.

### Linux performance and startup time

- Status: PARTIAL
- Latest measurement: 0086 kernel start 0.00 s. p2 mounted 1.11 s. p2 remount 3.64 s. p3 mounted 4.28 s. Launcher start 6 s. Runner `STARTED` 7 s. `DONE` 76 s. `DIAG DONE` 76 s. Live DTB `max-frequency=12000000`. Uncached `/dev/mmcblk0p2` 1 MiB reads 1139757 bytes/s.
- Evidence: `extract-0086-return/`
- Build: diagnostic revision 0086
- Blocker: MMC clock register unread because `CONFIG_DEBUG_FS` is off. 0086 uncached p2 reads were 1139757 bytes/s. 12 MHz 1-bit theoretical payload is 1,500,000 bytes/s.
- Next: Do not rerun 0086. 12 MHz diagnostic throughput and storage integrity passed. Production source keeps the verified 4 MHz limit until a later approved production change. 4 MHz, 1 MHz, and 400 kHz recovery DTBs stay on FAT.

### Direct computer communication

- Status: FAILED for front USB-A to PC. PARTIAL for SD card as the data path.
- Latest measurement: No safe A-to-A cable. FEL VBUS switch unmeasured. Logs return on the SD card and are read in the PC reader.
- Evidence: `RESEARCH.md`, USB-00
- Build: none
- Blocker: Front USB-A VBUS and host role.
- Next: Keep using the SD card for logs. Do not invent a USB cable procedure.
