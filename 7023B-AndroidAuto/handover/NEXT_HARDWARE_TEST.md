# 0096 combined physical test

Status: repaired 0096 is prepared offline and is not on the card. The card still holds 0095 and is in the PC reader. Do not write the card until Abe approves that write.

0095 physical observations from Abe at 4:09 PM ET:

- Live reverse-camera picture works. Camera hardware PASS.
- Volume knob works in both directions. Direction is reversed.
- Cabin sound is still not working.
- Volume diagnostic displayed MUTE.

## Offline repaired 0096 hashes

- Initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes)
- Boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes)
- Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`
- Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` (19362 bytes)
- Predeploy `PREDEPLOY_0096_OK`
- Kernel remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`
- 12 MHz DTB remains `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`
- Superseded initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` and boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded.

## What this one boot covers

Keep the working graphical menu, RAM-first boot, 12 MHz SD configuration, result save, safe SD removal, and two-second touchscreen factory reboot.

Preserve the working 0095 live camera preview. Automatic reverse-trigger detection stays a separate unresolved function.

MCU receive uses UART2 `ttyS2` at 460800 for the whole boot. Transmit stays gated. MCU `0x83`/`0x84`/`0x0F` stay unsent.

AUDIO plays unmuted at conservative volume 20. Volume and mute can change during playback. This is not a repeat of the 0093 factory-startup test or the 0095 no-tone investigation.

## Recovered commands that stay unsent

| Command | Frame | Factory path | Expected effect | Status |
|---|---|---|---|---|
| host `0x0F` | `55 AA 01 0F 00 F0` | `uart_com` receive `0x12` handler `0xE2800658` may send this through `0xE2801564` | startup acknowledgment candidate | unsent |
| mute `0x83` | `55 AA 01 83 00 7C` | `desktop.mod` `0xD8FC` when the Boolean request is 0, selected volume is 0, or inhibit is active, then `0xD00C` ioctl 2 | factory mute candidate | unsent |
| unmute `0x84` | `55 AA 01 84 00 7B` | `desktop.mod` `0xD8FC` when request is 1 and mute conditions are clear, then `0xD00C` ioctl 2 | factory unmute candidate | unsent |

Receive `0x12` is a periodic clock report, not a static version report. Live 0095 payloads ran `07 E4 01 04 00 00 32 32` through `32 3B`, then `33 00`. That is 2020-01-04 00:50:50 through 00:50:59, then 00:51:00.

The MCU kept sending `0x12` on 0095 with no host transmit. Clock reports do not require a host ACK. Whether other MCU functions wait for the `0x0F` exchange remains unproven.

## Proposed functional tests, not yet approved

1. After Abe approves the 0096 write: boot 0096, confirm UART2 460800 clock frames in `mcu-svc.log`.
2. CONTROLS: clockwise increases volume, counterclockwise decreases volume, touch MUTE and UNMUTE, volume starts 20 unmuted. Apply changes to AuxDevice and headphone volume. DAC Playback Volume stays held at 20.
3. AUDIO: unmuted one-second tone at volume 20. Adjust volume and mute during playback. Ask HEARD / NOT HEARD. Record timestamped codec, mixer, AuxDevice, PCM and passive PE2 snapshots. Classify requested software state, actual PCM playback, electrical output and cabin sound separately. Do not treat process existence or a delay as confirmed playback. Do not treat a one-second tone as a long interaction window.
4. CAMERA: keep the 0095 preview. Reverse-trigger remains separate.
5. BLUETOOTH: guided listen while the MCU service owns UART2 at 460800.
6. Only after a later named approval: send one `0x84` unmute frame, listen for MCU reaction and cabin change, then send `0x83` to restore mute. Recovery is power-off and factory reboot. Do not enter firmware-update mode.

## Combined procedure after a later approved install

1. Insert the SD card and power the unit. Wait for `ZCD7106-20261225-0096`. Complete touch calibration if asked.
2. Open MCU. Leave the radio idle. Confirm UART2 460800 clock frames. Transmit stays gated.
3. Open CONTROLS. Turn the knob clockwise, then counterclockwise. Use touch MUTE and UNMUTE. STOP ends the watch.
4. Open AUDIO. Listen for the unmuted tone. Change volume and mute during playback. Mark HEARD or NOT HEARD. The during-playback snapshot waits for bounded PCM readiness.
5. Open CAMERA only if a preview check is needed. The 0095 preview path is preserved.
6. Open BLUETOOTH and follow the phone windows.
7. Open FINISH. Wait for SAFE TO REMOVE SD CARD. Then hold the screen for two seconds to reboot the factory radio.

## Safety

- Transmit stays gated. No MCU `0x83`/`0x84`/`0x0F` until Abe approves that exact test.
- No SPI or MCU firmware writes.
- Do not drive A5 or any unknown pin.
- Do not enter firmware-update mode.
- Preserve existing diagnostic records and firmware backups.

## 2026-12-25 independent 0096 review

The Codex repairs are integrated and the repaired package is rebuilt. Use CONTROLS for sustained interaction because the audio sample lasts one second. Cabin audio, Bluetooth integration, and MCU command verification remain open. No card write or hardware commands are authorized until Abe approves.

## 2026-12-26 offline audio and MCU findings

Interpretation note for repaired 0096. A NOT HEARD report cannot isolate amplifier mute or MCU behavior. The one-second test is predicted to have 21.60 dB more codec attenuation than 0093 before external attenuation. Preserve limits and avoid repeat tone tests. See the 1c5a36f offline audit.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.

## 2026-12-26 independent Codex 9579c6f review

Codex commits `47c3244` and `9579c6f` were reviewed against the extracted factory firmware, SPI backup, Linux source and saved hardware logs. Factory `display.drv` direct GPIO calls use PE12 and PD1–PD11 / PD13–PD19. No recovered direct call uses PE2. Factory config names PA4 as `lcd_bl`, PE12 as `lcd_pwm`, PE4 as `led_b` and PE11 as reverse detection. PE2 remains a factory GPIO output in the startup, standby, restore and shutdown sequences. Calling it a power-state output overstates the evidence. Desktop slots `0x40`, `0x50` and `0x54` open `b:\DISP\DISPLAY`. PE2 transitions occur before the conditional LCD branches. Cached source `0x43` is software state, not electrical routing. Selected logs still show 12 `PE_CFG0` mux-7 records and 229 `PE_DAT` bit-2-clear records. Those records are not voltage measurements. PE2 load, amplifier enable and A5 ownership remain hypotheses. MCU control of A5 remains unresolved.

The previous 0096 during-playback snapshot raced asynchronous player startup. The current offline package waits for a bounded ALSA PCM readiness check, requires `RUNNING` and an advancing hardware pointer before classifying playback as active, and takes a later sustained snapshot. Requested software state, actual PCM playback, electrical output and human-confirmed cabin sound stay separately classified. Gain was not raised. PE2 stays observe-only.

Current offline 0096 hashes: initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes), boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes); interim initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes), boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes). Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md` and `linux-zcd/docs/PE2_DISPLAY_EVIDENCE.md`.
