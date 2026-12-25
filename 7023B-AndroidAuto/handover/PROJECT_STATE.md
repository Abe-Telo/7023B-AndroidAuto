# PROJECT_STATE.md

Current subsystem state, verified 2026-12-25 after the 0093 return, the offline 0094 preparation, and the offline 0095 review correction. The card still holds 0093. The 0093 return is the latest completed physical test. Cabin sound FAIL stands. Abe marked factory startup NOT HEARD after AuxDevice source `0x49`, chip volume `0x09`, factory analog readback, and two `tinyplay` passes at UI 30. 0094 and 0095 are prepared offline and are not deployed. 0095 is the next combined diagnostic. A3 KEY function stays unverified until its wiring is confirmed. A5 amplifier activation stays an open investigation. Do not drive unknown pins. MCU `0x83`/`0x84` stay unsent. The 0089 through 0093 diagnostic records remain on p3. 0086 remains the verified hardware baseline. The card is in the PC reader.

Status words: VERIFIED, PARTIAL, FAILED, UNKNOWN, NOT STARTED.

A register write or a successful function return is not enough to mark a cabin or glass result VERIFIED.

## Deployment snapshot

| Item | State |
|---|---|
| Image on the SD card | Kernel remains `ZCD7106-20261221-0081`. On-card `zImage` SHA-256 `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. Diagnostic revision `ZCD7106-20261225-0093`. Installed p2 `5841C1380C4E6325AC42BD7C2FAFCCA2B269265F96A9A0C6F28DB79350265F60`. Initramfs `B0C66571B80ED41F58266954F3097288A19CB60E5B4C1A5126DDAB28D9A4E14B`. FAT boot script `85ED527370D4BA1B6E785DC769C9B16BF9681A4DACD4AB7C60B4A788C82D9E15`. OSTree boot DTB on p2 is the 12 MHz file `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. `uEnv.txt` names that p2 file. FAT 4 MHz recovery `EECE0CF4742A26172D7411834765759B62931A5D54A1204C1967D8304FD28167`. FAT 1 MHz recovery `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`. 400 kHz rollback `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. |
| Card location | In the PC reader after the 0093 car test. `D:` is mounted. |
| Card safe to remove | Not ejected this return. The return read was read-only. |
| Latest completed physical test | 0093 return read, 2026-12-25 after 2:53 PM ET. Cabin sound FAIL stands. Factory startup ran and Abe marked NOT HEARD. CONTROLS recorded 109 volume-knob steps. CAMERA loaded TVD and then failed because `basename` is missing from the RAM image. |
| Latest diagnostic records | Return p2 `5841C1380C4E6325AC42BD7C2FAFCCA2B269265F96A9A0C6F28DB79350265F60` matches the installed 0093 image. Return p3 `D816128F8575232893F90C1376E64020DE41F4CCDCAD6B9EFA80AA662827F6C6` holds `ZCD7106-20261225-0093` plus the earlier records. Dumps `p2-0093-return.ext4` and `p3-0093-return.ext4` remain. |
| Operations running | No SD write, no SPI write, no MCU operation. |
| Raw boot-magic re-read this session | `eGON.BT0` at offset 8192 before and after the 0093 p2 write. |
| MP5 backup | VERIFIED. `spi-original.bin` SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, rechecked after the 0093 return read. |
| Prepared next revision | 0095 is prepared offline and not deployed. Initramfs `F2E3DCBB41CDDE270776AB068AE283FC33DB33BA66FB03B3D6EDE0F444D4D98F`. Boot script `3A4858ED7D2215980AEE97AD627A2323E88B2D5BA25FA3912CD2ABC1514C77B5`. Predeploy `PREDEPLOY_0095_OK`. Diagnostic boot skips the inherited PE4 LED pulse and the inherited DRAM header rewrite. Camera preview stops on `VIDIOC_S_INPUT` failure, uses elapsed timeout and negotiated stride. UART listen compares UART0 and UART2 at 115200 and 460800. CONTROLS reports knob directions, touch, and panel keys separately. 0094 remains an earlier offline build and was not installed. |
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
- Latest measurement: Factory `touchpanel_type=0` resistive. 0075 captured `1c24800.rtp`, BTN_TOUCH, ABS_X 3863–3889, ABS_Y 853 and 1429. Kernel `sun4i-ts` sets ABS_X and ABS_Y to 0..4095. The 0093 return log shows four-corner calibration `swap=0 invert_x=1 invert_y=0` and a center tap at `x=404 y=215`. CONTINUE worked. Later taps started AUDIO, CONTROLS, BLUETOOTH, CAMERA, FINISH, and CONFIRM. Abe marked FACTORY STARTUP NOT HEARD.
- Evidence: `app_config.fex`, 0075 log read, 0074 user report, 0087 `menu.log`, `sun4i-ts.c`, `extract-0093-return/ZCD7106-20261225-0093/menu.log`, `extract-0093-return/ANALYSIS.md`
- Build: 0072, 0074, 0075, 0087, 0089, 0090, 0091, 0092, 0093. 0093 booted and saved results.
- Blocker: Cabin sound FAIL stands. 0093 camera preview never opened TVD because `basename` is missing.
- Next: Keep 0093 results. Do not rerun 0087 or 0088. 0095 contains the camera preview corrections and is not deployed.

### Physical buttons

- Status: FAILED on SoC GPIO and KEYADC. PARTIAL on the factory MCU path. UNKNOWN on Linux UART.
- Latest measurement: 0081 KEYADC DATA0 stayed `0x00000020`. No button step changed GPIO, KEYADC, or LRADC. Offline firmware read: MCU receive `0x13` posts key event `0x1A` to `key_ic`. Linux UART2 still has no `55 AA` frames.
- Evidence: `extract-0081`, 0079 and 0080 reads, `MCU_REVERSE_ENGINEERING.md`
- Build: 0075, 0079, 0080, 0081
- Blocker: Front buttons did not appear on the watched SoC pins. Saved UART2 `e3 66` frames are not button ids.
- Latest 0093 measurement: CONTROLS recorded only touch `event1` code 330. No front-panel key appeared.
- Next: Keep listen-only. Do not send a guessed button poll. 0095 CONTROLS reports panel-key events separately from knob and touch. Harness A3 KEY function stays unverified until its wiring is confirmed. Do not treat that label as a front-panel key.

### Volume knob

- Status: VERIFIED for the PF4/PF5 volume knob. FAILED for the second knob on PE9/PE10.
- Latest measurement: 0075 `soc:knob_pf` captured 147 `REL_WHEEL` steps. 0081 second-knob steps moved the volume knob instead; PE9/PE10 stayed 0. The 0093 return recorded 109 `REL_WHEEL` steps on `event2`. Net delta was `-41`, so UI volume stayed 0 for the whole watch. Hardware PASS is from those knob events.
- Evidence: 0075 and 0081 logs, `extract-0093-return/ZCD7106-20261225-0093/controls-watch.log`
- Build: 0074, 0075, 0081, 0093
- Blocker: Second knob never produced PE9/PE10 IRQs. 0093 CONTROLS summed all knob events from 0 and clamped negatives, so a net counterclockwise turn left UI volume at 0.
- Next: Keep PF4/PF5 as the verified volume knob. 0095 CONTROLS tests clockwise and counterclockwise independently, starts the displayed value at 20, and keeps playback muted. `key_ic` reads `key_ic_para` knob pins and also talks to `UART_COM`. Treat the second knob as an MCU or unread path. Continue the front-panel button investigation. Do not repeat the same PE9/PE10 watch.

### Audio codec and amplifier

- Status: PARTIAL
- Latest measurement: 0093 AUDIO ran recovered factory startup. AuxDevice mute `0x3F 0x9F 0xBF 0xDF 0xFF` ACKed. Factory init at source `0x49` ACKed, including speakers `0x80 0xC0 0xA0 0xE0`. UI volume ramped to 30. Chip volume byte `0x09` ACKed. Factory analog `OM_DACA=0xCC068614` read back. `tinyplay` returned `rc=0` twice. After playback `DAC_DPC=0x80021000` and `OM_DACA=0xCCE6861E`. Abe marked FACTORY STARTUP NOT HEARD. Cabin sound FAIL stands.
- Evidence: `extract-0093-return/ZCD7106-20261225-0093/audio-commands.log`, `extract-0093-return/ZCD7106-20261225-0093/menu.log`, `extract-0093-return/ANALYSIS.md`
- Build: 0093
- Blocker: 0081 never powered the headphone path. Factory playback is the SoC codec, default interface 1. IIS exists in `audio.drv` and `iis_para`, and is requested only if CHANGE_IF selects IIS. PD7–PD11 are LCD_D11–D15 mux 2 while the panel is on, and I2S mux 3 conflicts with those LCD pins. Amplifier chips are unphotographed. PAM8301 is the Lctech board, not this radio. Factory `AuxDevice.drv` talks TWI0 slave `0x44` with PT2313/TDA7313 command bytes. The chip mark is unread. 0093 applied recovered factory AuxDevice startup and the cabin stayed silent. Amplifier enable remains unconfirmed. Harness A5 is labeled Power Antenna/amplifier Turn On. Factory firmware and Linux are not known to drive A5.
- Next: Factory `sys_config` `mute_para` count is 0. Desktop mute helper `0xD8FC` sends MCU `0x83`/`0x84`. Those frames stay unsent. Do not send guessed amplifier bytes. A5 amplifier activation stays an open investigation. Do not drive unknown pins. Cabin sound FAIL stands. 0095 AUDIO records that FAIL and reads codec, I2C, and GPIO state. It does not repeat factory startup or tone. PE4 is factory `led_b`; the inherited 0093 boot pulse is not a proven audio cause. Rear RCA outputs stay observe-only. `OM_DACA` changed from factory `0xCC068614` to playback `0xCCE6861E`: HPVOL 20 to 30, HPCOM_FC bits 23:22 set, COMPTEN bit 21 set. After mute `OM_DACA=0xC0E68600`. See `AUDIO_ARCHITECTURE.md`.

### Bluetooth

- Status: PARTIAL
- Latest measurement: Factory name CAR-KIT, PIN 0000. Abe confirmed CAR-KIT Bluetooth was available during SD boot. Bluetooth company id `0x05D6` is JieLi. 0081 and 0081R1 Linux observe saw only USB host `1d6b:0002` and no HCI device. Factory `dsk_bluetooth.c` opens `b:\USER\UART_COM`. Ioctl 8 returns the receive `0x14` source byte. Ioctl 9 returns the mode byte. Ioctl 10 returns the 30-byte buffer filled by receive `0x15`. Ioctl 11 uses the second 30-byte buffer filled by receive `0x19`. Host `0x95` sends the Bluetooth name. Host `0x8C` sends one keypad character. Host `0x94` is sent when receive source becomes 3. `key_ic` prints `open bt file` when that same UART handle fails.
- Evidence: Product Info, Abe 0081 report, 0081 logs, extracted `desktop.mod`, `internal/zcd7106-mcu-offline-decode.md`
- Build: 0081
- Blocker: Linux has no HCI path. The Bluetooth processor operates independently of Linux HCI. The module is not an ESP32. `aa-stack` stayed skipped.
- Latest 0093 measurement: Bluetooth listen ran. UART2 captures are 0 `55 AA` and use the `e3 24` family. After the disconnect window UART2 had `rx=1654` and `fe=964`. Hardware UNKNOWN. MCU test was not started.
- Next: Linux `ttyS1` is UART0 PE0/PE1 and `ttyS2` is UART2 PE7/PE8. UART1/`ttyS0` is disabled. Factory UART index remains unrecovered because the `startx` plugin caller is unrecovered. Unpacked `uart_com.drv` names `UART0`, `UART1`, and `UART2`. That is the port table, not the live index. 0093 UART2 framing errors are about 58 percent of received bytes. Baud mismatch is a hypothesis. Factory Bluetooth audio uses AuxDevice source `0x50` after CAR-KIT play. Bluetooth volume UART command remains unrecovered. Do not transmit unverified commands. Factory Bluetooth stays on `UART_COM`. See `UART_INVESTIGATION.md`.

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
- Next: Factory firmware names `reverse_det`, `back_io`, and `Parking_det`. No named MCU reverse UART command was found. 0095 keeps an independent PE11 read-only watch because 0093 never completed camera preview. Do not drive PE11.

### Backup camera

- Status: PARTIAL
- Latest measurement: 0080 Abe saw a camera image. Log: TVD input 1, `/dev/video1` 720×576, `cam frames 6`, while the status line still said no hsync lock. 0081 captured 5 frames and still logged no hsync lock. 0079 had no lock and Abe was not recorded as seeing a picture.
- Evidence: 0080 and 0081 car reads
- Build: 0080, 0081
- Blocker: hsync-lock status disagrees with the visible 0080 picture. Reverse trigger did not coincide with PE11.
- Latest 0093 measurement: TVD loaded and appeared as a node named `sun4i-tvd` on `/dev/video3`. Preview failed because the RAM image has no `basename` applet. The script then chose `/dev/` and refused it. REPEAT failed because `insmod sun4i_tvd` returned File exists and the script treated that as fatal. Abe skipped. Hardware UNKNOWN. No preview picture was shown.
- Next: Treat 0080 as the last visible-picture result. 0095 camera preview uses `${n##*/}`, treats already-loaded TVD `insmod` as success, stops on `VIDIOC_S_INPUT` failure, times out by elapsed time, uses the negotiated stride, and runs an independent PE11 reverse-trigger watch. Packaged RAM validation selected `/dev/video3` without `basename`. Do not claim a 0093 camera picture. Do not deploy 0095 until Abe approves that write.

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
