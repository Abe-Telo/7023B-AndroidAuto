# AGENTS.md

Permanent instructions for every AI engineer on this project.

Read `PROJECT_STATE.md` and `AI_ENGINEERING_HANDOFF.md` before starting any work. Then read the document that matches the task: `HARDWARE_MAP.md`, `HARDWARE_COMPATIBILITY.md`, `TEST_HISTORY.md`, `MCU_REVERSE_ENGINEERING.md`, `UART_INVESTIGATION.md`, `AUDIO_ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md`, `BUILD_AND_DEPLOY.md`, `RECOVERY.md`, or `REFERENCES.md`.

Do not rely on a conversation summary alone. Check the files, hashes, and logs named in those documents.

## Project objective

Build a fast, reliable custom operating system for this 7023B head unit, platform string `ZCD7106-6925C-V2.0`, with genuine Android Auto and the original hardware functions: display, touch, buttons, knobs, audio, Bluetooth, FM, reverse, camera, and steering-wheel controls.

The original SPI firmware and MCU V129.49 stay recoverable. Custom software boots from the front microSD slot. The SPI chip is not the development target.

## Development principles

- Verify against this radio. A nearby 7012B, 7018B, or 7023B dump is a different unit until the platform string, MCU string, panel, and flash chip match.
- Separate verified measurements from hypotheses. A successful function return or a written register is not proof that the cabin, glass, or car wiring did the expected thing.
- Prefer offline reading of the existing backup and saved logs over a new car trip.
- Prefer a small FAT config change over rewriting the 613 MB SD image.
- Do not repeat a completed test. Check `TEST_HISTORY.md` first.
- Relevant third-party MCU or MP5 firmware may be downloaded for offline analysis only. Never install unverified firmware.
- Software-based MCU extraction has not been established. It has not been conclusively proven impossible.
- Do not guess UART, amplifier, codec, or AuxDevice `0x44` bytes and send them.
- Hardware commands must be technically verified before execution. Owner approval alone does not establish safety.
- Update these handover documents after every meaningful development task, new build, or physical hardware test.

## Hardware safety

- Disk 0 is the laptop NVMe boot drive `SDDPTQD-1T00-1124-WD`, 1024209543168 bytes, `IsBoot=True`. Never write Disk 0.
- Disk 1 is the Realtek PCIE Card Reader, 127865454592 bytes, SCSI, not boot and not system. Only Disk 1 may be written, and only after Abe has approved that specific write.
- Before any card write, confirm Disk 0 and Disk 1 by name, size, bus, and boot flag. If Disk 1 is absent, stop.
- The front USB-A port stays unplugged from the PC. It is a USB host and sources 5 V. Front USB-A VBUS is unmeasured.
- Do not write the 8 MB SPI chip unless Abe separately approves a named recovery.
- Do not write, erase, unlock, or program MCU V129.49.
- Do not send MCU, amplifier, or codec write commands unless Abe separately approves that exact command.
- UART captures stay listen-only unless a later approval names the bytes.
- A named approval still requires a technical safety check of those exact bytes before any transmit.
- Do not connect the radio to the PC through the front USB-A port.
- Do not flash a vendor SD update package.

## Firmware preservation

The immutable MP5 backup is:

- `wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin`
- also `wt-gh-linux-da59/7023B-AndroidAuto/backups/spi-original.bin`
- size 8388608
- SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`

Keep that file read-only. Recheck the hash before and after any session that touches firmware paths. The earlier incomplete read `SPI-A.BIN` hash `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is not the recovery image.

No MCU firmware backup from this radio exists. Do not say an MCU backup exists unless the bytes have been extracted and the hash recorded.

The factory FEX body and the SPI binary stay out of ordinary git commits unless Abe asks to publish them.

## Documentation requirements

Keep these files current at the workspace root `C:\Users\School\Documents\Android-auto`:

1. `AGENTS.md`
2. `AI_ENGINEERING_HANDOFF.md`
3. `PROJECT_STATE.md`
4. `HARDWARE_MAP.md`
5. `TEST_HISTORY.md`
6. `DEVELOPMENT_ROADMAP.md`
7. `MCU_REVERSE_ENGINEERING.md`
8. `HARDWARE_COMPATIBILITY.md`
9. `UART_INVESTIGATION.md`
10. `AUDIO_ARCHITECTURE.md`
11. `BUILD_AND_DEPLOY.md`
12. `RECOVERY.md`
13. `REFERENCES.md`
14. `NEXT_HARDWARE_TEST.md`

After a meaningful task, build, or car test, update at least `PROJECT_STATE.md`, `AI_ENGINEERING_HANDOFF.md`, and `TEST_HISTORY.md`. Update `MCU_REVERSE_ENGINEERING.md` when MCU evidence changes. Update `HARDWARE_MAP.md` when a pin, chip, or measurement changes.

Record build id, SHA-256, size, boot magic, what changed, what Abe saw, and whether the test should be repeated.

## Deployment procedure

1. Build the image on the PC. Do not write the card yet.
2. State build id, SHA-256, size, boot magic `eGON.BT0`, sector range, and what changed.
3. Wait for Abe's approval unless a standing approval already covers that exact write.
4. Confirm Disk 0 is the NVMe boot drive and Disk 1 is the Realtek reader.
5. Write Disk 1 only.
6. Read back the written range and confirm the hash and boot magic.
7. Tell Abe the card is ready. Do not send him to repeat a test that already finished.

Forward-only deploy rules from other products do not apply to this radio. Do not merge or push unless Abe asks.

## Current standing limits

As of 2026-12-22 after Abe approved 0087 deployment at 7:55 PM ET and the card was installed:

- Software development has resumed. Motherboard inspection is a future task. It is not a prerequisite for software work.
- Postpone only operations that need physical access to the motherboard: pad photographs, analyzer clips, electrical-level checks on the open board, and hardware MCU extraction.
- Coding, offline research, compilation, and host-side testing are authorized.
- Obtain approval before deploying another SD image. Abe approved 0089 installation and physical testing at 2:41 PM ET. 0089 booted to the menu. Abe classified 0086 as successfully establishing 12 MHz SD performance, storage integrity, FM reception, and stereo lock. Preserve 0086 as a verified hardware baseline. Cabin sound is still UNKNOWN. 0081R1 remains the known-working fallback. 0082 through 0088 dumps are preserved. Do not rerun 0086, 0087, or 0088. Do not rewrite the card again until Abe approves a later image.
- Listen-only UART remains in force.
- MCU update stays closed.
- Do not write internal SPI flash or MCU firmware.
- The 0081 car test is done. Do not send Abe to rerun 0080, 0081, 0081R1, 0082, 0083, 0084, 0085, or 0086. Do not send Abe back to the car for minor changes.
- Abe confirmed that no audible tone was heard during 0081.
- 0081 audio is inconclusive. Headphone volume was zero, output was disabled, and `OM_DACA` was zero. Do not classify that test as an external amplifier or MCU failure.
- CAR-KIT Bluetooth was available during SD boot. Linux finding no HCI device does not mean Bluetooth is unavailable.
- Factory firmware talks to Bluetooth through `UART_COM`, not Linux HCI.
- Factory playback is the SoC codec. PD7–PD11 are LCD pins while the panel is on. Do not enable I2S on those pins.
- Do not repeat the 0074 audio test without a meaningful technical correction.
- Distinguish electrical audio output from codec register configuration.
- Preserve original firmware, backups, and all existing diagnostics.
- The original-firmware bench session stays postponed until the motherboard can be photographed and levels can be verified.
- Keep two tracks: the standalone 0081 diagnostic system, and the production Linux/Android Auto head-unit software.
- Extend the existing 0081 diagnostic application. Do not create another diagnostic framework.
- Preserve the `zcd-tests.conf` system. Add new hardware tests to that runner.
- Prefer updating individual scripts, binaries, and the FAT test list over rewriting the whole SD image. 0081R1 starts the FAT runner from a 1157-byte p2 launcher.
- The 0081R1 radio boot finished at 1:19 PM ET. 0081R1 is the known-working diagnostic baseline. The 0082 radio boot finished at 2:27 PM ET. Abe reported at 2:32 PM ET that neither 0082 tone was audible. AuxDevice PASS, codec PASS, ALSA PASS, cabin sound FAIL. The 0083 radio boot finished and the card returned at 3:22 PM ET. The 0084 radio boot finished and the card returned at 3:58 PM ET. Abe reported at 4:12 PM ET that neither 0084 tone was audible. Complete cabin silence. Record 0084 as 1 MHz SD PASS, corrected codec init PASS, AuxDevice PASS, ALSA PASS, cabin sound FAIL. Do not rerun 0080, 0081, 0081R1, 0082, 0083, or 0084. Do not replay the 0082 or 0084 tones. Do not raise volume. Do not transmit MCU `0x83`/`0x84` until their behavior is established and the exact test is approved.
- I2C `0x44` is a live slave. Factory `AuxDevice.drv` uses that address with PT2313/TDA7313 command bytes. The chip is unconfirmed. Abe approved the verified factory-derived 0082 audio bytes at 2:01 PM ET. Do not send guessed I2C commands.
- Factory `fm.drv` uses slave `0x10` with random register access. That does not match RDA5807 sequential protocol. 0082 read CID2 `0x84`, matching QN8035. The chip mark is still unread.
- Abe asked at 2:19 AM ET to commit and push relevant source, diagnostic results, and documentation. Abe approved 0085 deployment at 4:22 PM ET. Abe approved 0086 development at 4:50 PM ET, including the factory clock writes `0x15=0xDC`, `0x16=0x02`, and `0x17=0x54`. At 5:05 PM ET he approved `0x54=0x47`, `0x2D=0xD6`, and `0x43=0x10`. At 5:12 PM ET he approved the remaining documented factory runtime operations and 0086 deployment. Do not publish proprietary firmware binaries or sensitive information.
- Abe stated that Android Auto, Waze, and touchscreen interaction previously worked. For now, prioritize complete original hardware integration over another full Android Auto test. Saved Linux logs still do not show a completed AOAP session. Do not require another Android Auto test yet.
- Validate a hardware driver on the diagnostic track before integrating it into the production image.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.

## 2026-12-26 independent Codex 9579c6f review

Codex commits `47c3244` and `9579c6f` were reviewed against the extracted factory firmware, SPI backup, Linux source and saved hardware logs. Factory `display.drv` direct GPIO calls use PE12 and PD1–PD11 / PD13–PD19. No recovered direct call uses PE2. Factory config names PA4 as `lcd_bl`, PE12 as `lcd_pwm`, PE4 as `led_b` and PE11 as reverse detection. PE2 remains a factory GPIO output in the startup, standby, restore and shutdown sequences. Calling it a power-state output overstates the evidence. Desktop slots `0x40`, `0x50` and `0x54` open `b:\DISP\DISPLAY`. PE2 transitions occur before the conditional LCD branches. Cached source `0x43` is software state, not electrical routing. Selected logs still show 12 `PE_CFG0` mux-7 records and 229 `PE_DAT` bit-2-clear records. Those records are not voltage measurements. PE2 load, amplifier enable and A5 ownership remain hypotheses. MCU control of A5 remains unresolved.

The previous 0096 during-playback snapshot raced asynchronous player startup. The current offline package waits for a bounded ALSA PCM readiness check, requires `RUNNING` and an advancing hardware pointer before classifying playback as active, and takes a later sustained snapshot. Requested software state, actual PCM playback, electrical output and human-confirmed cabin sound stay separately classified. Gain was not raised. PE2 stays observe-only.

Current offline 0096 hashes: initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes), boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes); interim initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes), boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes). Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md` and `linux-zcd/docs/PE2_DISPLAY_EVIDENCE.md`.
