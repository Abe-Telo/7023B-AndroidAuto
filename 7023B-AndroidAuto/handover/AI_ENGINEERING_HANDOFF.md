# AI_ENGINEERING_HANDOFF.md

Complete technical handover for the 7023B / `ZCD7106-6925C-V2.0` radio.

Verified against files, hashes, and logs on 2026-12-22 4:00 PM ET. Do not rely on a conversation summary alone. The 12:31 AM handover is a starting point. Abe's 1:03 AM, 1:11 AM, 1:19 AM, 1:32 AM, 1:36 AM, 1:44 AM, 2:19 AM, 2:30 AM, 1:19 PM, 1:34 PM, 1:46 PM, and 2:01 PM instructions stand. Software development has resumed. Motherboard inspection is postponed. The 0081 diagnostic application is the standalone hardware diagnostic track. The 2:19 AM ET return showed a deployment failure: the 1:58 AM ET `debugfs` p2 write did not survive journal replay. Abe approved the journal-safe repair at 2:30 AM ET. That repair is installed as `ZCD7106-20261222-0081R1`. The 1:19 PM ET return showed that 0081R1 completed `DIAG DONE`. Abe named 0081R1 the known-working diagnostic baseline at 1:34 PM ET.

Read `AGENTS.md` and `PROJECT_STATE.md` with this file. MCU detail is in `MCU_REVERSE_ENGINEERING.md`. Test detail is in `TEST_HISTORY.md`. Pins are in `HARDWARE_MAP.md`. Priorities are in `DEVELOPMENT_ROADMAP.md`.

## Project objective

Build a fast, reliable custom operating system for this head unit, with genuine Android Auto and the original hardware functions: display, touch, buttons, knobs, audio, Bluetooth, FM, reverse, camera, and steering-wheel controls.

Keep the original SPI firmware and MCU V129.49 recoverable. Boot custom software from the front microSD slot. Do not use the SPI chip as the development target.

## Architecture

- Faceplate 7023B. Platform `ZCD7106-6925C-V2.0`. MCU string `V129.49`.
- Main processor: Allwinner F1C200S class, ARM926 MIDR `0x41069265`, 64 MB DDR. Package mark unread.
- Factory software: Melis/ePDK on the 8 MB SPI NOR, JEDEC `1C 70 17`.
- Secondary processor: separate MCU. Chip marking unread. JieLi AC6925C / BR21 is a hypothesis.
- Boot order: SD `eGON.BT0` at card offset 8192, then SPI, then FEL.
- Custom Linux: Buildroot image in `f1c200s-linux-zcd`, SD boot, original SPI left in place.
- Candidate Android Auto receiver: LEHU / FastCarPlay. Not a factory checkbox. P-Link is mirror screen.

## Current deployment state

Checked 2026-12-22 4:00 PM ET after the 0084 return. 0081R1 remains the known-working fallback, preserved off-card. 0082, 0083, and 0084 dumps and FAT files are preserved. Abe approved 0084 development and deployment at 3:31 PM ET.

| Item | State |
|---|---|
| SD image | Kernel remains 0081. Diagnostic revision `ZCD7106-20261222-0084`. `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. Live p2 after this boot `7AAC75EF715C91985E40F7F1DBA91E44A4B2C348096A881CAF660BA514F17194`. OSTree boot DTB `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE` is 1 MHz / 1-bit. `uEnv.txt` names that p2 file. FAT runner `46A041FD90546E5F5A009E19A53B827C2506E0D86F544C4FB750B180841D087A`. Test list `A389E8BB34A1A83CFBF50C5E1E3BAF4B31A6A7E5A1115FD4FA39F7BAD4D1C07E`. Audio test `D7100FC6EF224B8185365E2D28D72B6F7F37A7927B08FC32B435A736637B1F1C`. 400 kHz rollback `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. |
| Card location | In the PC Realtek reader. Disk 1 present. `D:` mounted, FAT. Not ejected. |
| Safe to remove | No. Eject `D:` in Windows first. |
| Latest physical test | 0084 diagnostic boot read 4:00 PM ET. All 7 steps `STEP OK`. `DIAG DONE` at 141 s. Cabin sound is unknown until Abe reports whether the tones were heard. |
| Latest diagnostic records | `extract-0084-return/`. Return dumps `p2-0084-return.ext4` and `p3-0084-return.ext4`. 0083, 0082, and 0081R1 dumps remain. FAT preserved in `0084-fat-return/`. |
| Operations running | No SD write, no SPI write, no MCU operation. |
| Raw boot-magic re-read this session | `eGON.BT0` re-read during the 3:58 PM ET 0084 return dump. FAT `zImage` hash unchanged. |
| MP5 backup | Present. Rechecked 3:58 PM ET. Hash `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. |
| MCU backup | Does not exist. |

Disk 0 is the NVMe boot drive `SDDPTQD-1T00-1124-WD`. Never write it.

## Git state

The workspace root is not a git repository. Worktrees:

| Path | Branch | HEAD | Notes |
|---|---|---|---|
| `wt-drm29-da59` | `cursor/mp5-custom-0001-da59` | `bbe8466` | Many untracked diagnostic scripts and binaries. Remote `https://github.com/Abe-Telo/7023B-AndroidAuto.git`. |
| `wt-gh-linux-da59` | `cursor/linux-diag-images-da59` | `a7a5e9d` | Tracks origin after the 0084 return publish. Untracked `SHA256SUMS.txt`, `release-id.txt`, `upload-0074.json`. Local `main` is `2ac6a8f`. |
| `f1c200s-linux-zcd` | `cursor/zcd7106-wired-104c` | `6f4ee12` | Large uncommitted modifications plus untracked ZCD patches 0067–0076 and diagnostic overlay. Remote `https://github.com/mbt28/f1c200s-linux.git`. |
| `wt-gh-findings-e179` | `cursor/drm04-drm28-findings-e179` | `e6f5b49` | Published DRM04–DRM28 notes. |
| `wt-spi-104c` | `cursor/spi-recovery-104c` | `2ac6a8f` | SPI recovery docs. |

Other local branches in `wt-drm29-da59`: `cursor/drm29-dram-gate-da59` `1ca1eeb`, `main` `271df3c`.

Abe asked at 2:19 AM ET to commit and push relevant source, diagnostic results, and documentation to GitHub. Do not publish proprietary firmware binaries or sensitive information.

## Uncommitted work

- Workspace-root handover documents live at `C:\Users\School\Documents\Android-auto`. Copies were published to `Abe-Telo/7023B-AndroidAuto` under `7023B-AndroidAuto/handover/` in commit `1faf306`.
- `f1c200s-linux-zcd` has the live Linux port and 0081 runner sources, mostly uncommitted.
- `wt-drm29-da59` has untracked SRAM diagnostic scripts, FEL/BT/DRM leftovers, and listen scripts.

## Relevant source files

- Factory backup: `wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin` and `wt-gh-linux-da59/7023B-AndroidAuto/backups/spi-original.bin`
- Extracted MP5: `wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/`
- Factory pins: `tmp-5885e7e95db641bf/7023B-AndroidAuto/sdcard/diag/factory-script-pins.txt`
- Linux tree: `f1c200s-linux-zcd/`
- 0081 runner: `f1c200s-linux-zcd/rootfs-overlay/etc/init.d/S47board-probe`, `rootfs-overlay/etc/zcd-tests.conf`, `rootfs-overlay/usr/bin/uart-ts`, `uart-55aa`, `cam-preview`
- MCU unpack: `f1c200s-linux-zcd/output/mcu-re/`
- Images: `f1c200s-linux-zcd/output/images/sdcard-0074.img` through `sdcard-0081.img`
- Older project notes: `DEVICE_PROFILE.md`, `RESEARCH.md`, `COMPATIBILITY.md`, `TEST_RESULTS.md` in the 7023B worktrees. Those notes lag the Linux and MCU work. Prefer this handover set for current state.

`f1c200s-linux-zcd/docs/display.md` and `docs/audio.md` describe the Lctech Pi, not this radio.

## Verified so far

- Front microSD is BootROM SDC0. SRAM and Linux both boot from the card.
- CPU id, factory clocks, 64 MB DRAM.
- SPI backup and 16 Dec 2026 recovery.
- Factory panel 800×480 and PWM backlight PE12. Linux console is usable.
- Resistive touch works and is slow.
- Volume knob PF4/PF5 works.
- 0080: Abe saw a camera image.
- Factory MCU protocol format `55 AA | length | command | payload | checksum`.
- FW Update MCU is a UART file server for `f:\hsn_6905.bfu`. It is not a flash dump.
- 0081 reusable listen-only runner works from FAT `zcd-tests.conf`. The 1:58 AM ET extended runner install did not survive journal recovery. The 0081R1 repair installed a FAT launcher on a clean p2 journal.
- MCU receive `0x13` is the factory key report. `key_ic` posts those keys as event `0x1A` and can send host `0x9D`.
- Factory FM path is `fm.drv` on TWI0, not the MCU UART.
- Steering-wheel setup opens `b:\INPUT\KEY_IC`. No separate MCU wheel command was found.
- Factory Bluetooth UI opens `b:\USER\UART_COM`. CAR-KIT stayed available during SD boot. Linux HCI absence does not mean Bluetooth is off.
- `usb_host0.drv` reads 6 I2C bytes from slave `0x58` after command `0xAA` and compares them with ASCII `HSNPLK`.
- 0081 tone was inaudible. Abe heard no tone. Mixer headphone path stayed off and `OM_DACA` stayed 0. That audio result is inconclusive. It is not an external amplifier or MCU failure.
- Listen-only classifier `f1c200s-linux-zcd/tools/uart-listen-decode.py` reports 0 `55 AA` and 0 `AA 55` in saved UART2 captures.
- Listen-only parser `f1c200s-linux-zcd/tools/mcu/zcd-mcu-parse` rechecked 0081 UART2 at 1:40 AM ET: 0 factory frames, 819 `e3 66` pairs.
- Userspace `UART_COM` opens pass name and mode only. `MOpen` takes port in `r2` and baud in `r3`. Default baud is 115200. The factory UART index is still unrecovered.
- Bluetooth ioctl 9 returns the receive `0x14` mode byte. Ioctl 10 and 11 use the 30-byte buffers filled by receive `0x15` and `0x19`.
- Factory `init` loads `audio.drv`, opens `b:\AUDIO\CTRL`, and uses ioctl `0x2D` `CLOSE_DEV`.
- Factory playback default is codec interface 1. Ioctl `0x29` is `CHANGE_IF`. Ioctl `0x5C` is `GET_INTERFACE`.
- PD7–PD11 are LCD_D11–D15 mux 2 while the panel is on. IIS mux 3 on those pins conflicts with the LCD. IIS pin request runs only if CHANGE_IF selects IIS.
- `debugenable=0`. Debug TX is PF4 mux 3, which is also the volume knob. A live MCU debug console is not shown.
- Factory `AuxDevice.drv` opens `b:\BUS\TWI0`. The live write helper uses 7-bit slave `0x44`. A bit-bang helper writes address byte `0x88` and has no callers. Command bytes match PT2313/TDA7313: volume clamp `0x27`, bass OR `0x60`, treble OR `0x70`, speakers OR `0x80`/`0xA0`/`0xC0`/`0xE0`, audio switch OR `0x40` or `0x44`. `desktop.mod` opens `b:\USER\AUX`. Chip mark unread. No `PT2313`, `TM2313`, or `TDA7313` string is in the extracted firmware.
- `app_config` `audio_id=0`, comment `0 NO 1;YES`. That flag does not erase `AuxDevice.drv` or the live `0x44` ACK.
- Factory `fm.drv` uses TWI0 slave `0x10` with random 8-bit register access. That matches QN8035-style registers and does not match RDA5807 sequential writes from `0x02` / reads from `0x0A`. No `RDA5807` or `QN8035` string is in the extracted firmware.
- Linux never initializes AuxDevice. Do not send guessed I2C commands.

## Currently being developed

Nothing is running on the radio. 0084 completed. Cabin sound FAIL from 0082 stands. Cabin sound on 0084 is unknown until Abe reports the listen result. The 1 MHz DTB booted from the p2 OSTree path. 0081R1 remains the known-working fallback. Two tracks stay open: the standalone diagnostic, and production Linux/Android Auto software. Motherboard inspection stays postponed. Direct PC communication remains blocked by front USB-A. Production Android Auto source changes are not on the diagnostic card.

## Outstanding technical problems

1. No MCU firmware backup.
2. Linux UART2 captures have no factory `55 AA` frames. `e3 66` frames are not that protocol and are not button ids.
3. Front buttons, second knob, reverse PE11, and steering-wheel movement did not appear on watched SoC pins.
4. Cabin audio stayed silent on 0074 and on 0082. 0082 AuxDevice, codec, and ALSA all passed. 0084 ran factory analog init, ACKed AuxDevice, played both tones through ALSA, and restored mute. First-tone playback left HPCOM direct. Cabin sound on 0084 waits on Abe's listen report. MCU `0x83`/`0x84` were not sent. The amplifier chip is unconfirmed.
5. Linux saw no HCI Bluetooth controller. CAR-KIT was still available during SD boot.
6. Camera hsync-lock status disagrees with the visible 0080 picture.
7. 0084 live DTB limit is 1 MHz, 1-bit. Uncached p2 reads were 119156 bytes/s. The MMC clock register was not read because `CONFIG_DEBUG_FS` is off. Do not advance to 4 MHz or 12 MHz without approval.
8. Front USB-A cannot be joined to the PC. VBUS unmeasured.
9. Saved Linux logs still show no completed AOAP session. Abe stated at 2:19 AM ET that Android Auto, Waze, and touch previously worked. Remaining goals are performance, hardware integration, and reliability.
10. SoC package, MCU chip, amplifier chips, and board silk are unphotographed.
11. The 1:58 AM ET p2 `debugfs` write did not survive ext4 journal replay. The 0081R1 repair corrected that deployment failure. The 0081R1 radio boot completed.

## Current tasks and status

| Task | Status |
|---|---|
| Permanent handover documents | Updated 2026-12-22 1:45 PM ET after the 0081R1 offline decode. |
| MCU update-handler investigation | Finished. No backup produced. |
| 0081 car test | Finished. Do not rerun. |
| 0080 car test | Finished. Do not rerun. |
| Reusable diagnostic runner | 0081R1 radio boot completed 1:19 PM ET. Launcher survived. All observe steps `STEP OK`. `DIAG DONE` at 326 s. |
| Offline UART2 / `key_ic` decode | Continued 2026-12-22 1:17 AM ET. No `55 AA` or `AA 55` recovered. UART index still unrecovered. |
| Factory audio architecture | Accepted 2026-12-22 1:32 AM ET. Codec path, LCD/IIS pin conflict, ioctls `0x2D`/`0x29`/`0x5C`, debug console. AuxDevice `0x44` decode continued 1:45 PM ET. Chip unconfirmed. |
| Corrected audio diagnostic | Prepared earlier. Not deployed. Do not repeat 0074. |
| Original-firmware bench session | Postponed. Motherboard photographs are not available. |
| MCU protocol parser | Listen-only `zcd-mcu-parse` written and host-tested 1:40 AM ET. Saved 0081 UART2 still has 0 factory frames. |
| Motherboard photo | Not on file. Not a prerequisite for software work. |
| LEHU / Android Auto on this board | 0074 started LEHU. Saved logs show no completed AOAP session. Abe reports earlier Android Auto, Waze, and touch. Production track. Source now refuses ESP32 `bt on`/`wifi on`, adds LEHU USB udev rules, and records USB ids at LEHU start. Not deployed. |

## Exact next engineering steps

1. Read the seven root documents. Recheck SPI hash and card state if a write is later proposed.
2. Card is in the reader. `D:` is mounted. Safe to remove: no. Do not rewrite the card.
3. Continue host-side development on both tracks. Do not create another diagnostic framework.
4. 0081R1 remains the known-working fallback. Do not rerun 0081R1, 0082, 0083, or 0084.
5. Wait for Abe's 0084 cabin listen report. Do not raise volume. Do not send guessed I2C, tuner, codec, or MCU commands. Do not deploy another revision until Abe approves it.
6. Validate drivers on the diagnostic track before putting them in the production image.
7. Software MCU extraction remains open. Motherboard extraction stays postponed.
8. Preserve original firmware and all existing diagnostics. Update `PROJECT_STATE.md`, this file, and `TEST_HISTORY.md` after any new finding.

## Decisions made by the project owner

- Never write Disk 0.
- Only Disk 1 may be written, and only after approval.
- Do not write the 8 MB SPI chip except a named recovery Abe approves.
- Do not write MCU V129.49.
- UART listen-only. No MCU, amplifier, or codec write commands without a named approval.
- Front USB-A stays unplugged from the PC.
- Relevant third-party firmware may be downloaded for offline analysis only. Never install unverified firmware.
- Hardware commands need technical verification before execution. Owner approval alone is not safety.
- Software MCU extraction is not established and not proven impossible.
- CAR-KIT Bluetooth operated during SD boot. Missing Linux HCI is not missing Bluetooth.
- Abe heard no tone during 0081.
- 0081 audio is inconclusive because the headphone path was off. Do not classify it as an amplifier or MCU failure.
- The factory audio architecture investigation is accepted.
- Speculative research is paused.
- SD image development is paused.
- Do not deploy until a later review.
- Factory playback is the SoC codec. Do not enable I2S on PD7–PD11 while the LCD is on.
- Do not repeat 0074.
- Equipment list, connection diagrams, and exact capture procedure wait on motherboard photographs.
- Verify electrical levels and pin assignments before connecting any equipment.
- Investigate read-only MCU extraction only after the physical processor is confirmed.
- Preserve original firmware and all existing diagnostics.
- Do not commit or push without approval. Abe approved the 2:19 AM ET publish of source, diagnostic results, and documentation.
- Pause additional SD diagnostic builds.
- Do not rerun 0080 or 0081.
- Abe approved the journal-safe p2 repair at 2:30 AM ET. That repair is installed as 0081R1.
- Prefer a small FAT config change over rewriting the 613 MB image.
- Countdowns are 5 seconds.
- Genuine Android Auto is the goal. P-Link is not that goal.

## Approaches that failed, and why

- Front USB-A to PC: two host ports, both source 5 V.
- Password guessing: only 1234 opened logo selection.
- Incomplete SPI-A: tail still `0xA5`.
- Lctech `sdcard.img`: wrong panel, touch, and board.
- Nearby-model dumps: different platform strings and boards.
- SRAM display after DRM10: DRAM held the intended frame; the glass often showed something else.
- 0076 diagnostic: hung before DIAG DONE.
- Repeated GPIO/KEYADC/PE9/PE10/PE11 watches: same silent result through 0081.
- FW Update MCU as backup: it serves a BFU file; it does not read MCU flash.
- ESP32 Bluetooth path: this radio has no ESP32.
- Treating a successful register write as a cabin result: 0074 powered the codec and the cabin stayed silent.

## Useful external research

- F1C200S datasheet: http://whycan.com/files/members/1510/Allwinner_F1C200s_Datasheet_V1_1.pdf
- WhyCan boot order: https://whycan.com/t_1746.html
- linux-sunxi sunxi-tools: https://github.com/linux-sunxi/sunxi-tools
- mbt28/lehu: https://github.com/mbt28/lehu
- mbt28/FastCarPlay: https://github.com/mbt28/FastCarPlay
- mbt28/f1c200s-linux: https://github.com/mbt28/f1c200s-linux — Lctech board, not this radio
- JieLi BR21: https://kagaimiq.github.io/jielie/chips/br21/
- jl-uboot-tool: https://github.com/kagaimiq/jl-uboot-tool
- Project source list: `wt-drm29-da59/7023B-AndroidAuto/references/SOURCES.md`

A nearby 7018B `ZCD7106-6925-V2.0` / `ZCD7106-C200S-MAIN-V2.2A` listing is an MP5 SPI dump for a different faceplate. It was not downloaded. No matching V129.49 MCU dump from this radio was found. A nearby dump is not this radio.

## Resume point

0084 completed. Live DTB limit is 1 MHz. Uncached throughput is 119156 bytes/s. Factory analog init ran. Cabin sound waits on Abe's listen report. Do not write SPI or MCU. Preserve original firmware, 0081R1 fallback files, 0082 dumps, 0083 dumps, 0084 dumps, and all existing diagnostics. Do not rewrite the card until Abe approves another revision.
