# 0096 combined physical test

Status: repaired 0096 is prepared offline and is not on the card. The card still holds 0095 and is in the PC reader. Do not write the card until Abe approves that write.

0095 physical observations from Abe at 4:09 PM ET:

- Live reverse-camera picture works. Camera hardware PASS.
- Volume knob works in both directions. Direction is reversed.
- Cabin sound is still not working.
- Volume diagnostic displayed MUTE.

## Offline repaired 0096 hashes

- Initramfs `CCE677665EC653D8CD1CFA1B38AEA53F086345A35802CE28435A6C5F69F9512D` (4663507 bytes)
- Boot script `1D115B6765E9F6678C987D6C2901728BF19CD6980EB2A63FE1F44CF7ED21E546` (19434 bytes)
- Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`
- Predeploy `PREDEPLOY_0096_OK`
- Kernel remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`
- 12 MHz DTB remains `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`

## What this one boot covers

Keep the working graphical menu, RAM-first boot, 12 MHz SD configuration, result save, safe SD removal, and two-second touchscreen factory reboot.

Preserve the working 0095 live camera preview. Automatic reverse-trigger detection stays a separate unresolved function.

MCU receive uses UART2 `ttyS2` at 460800 for the whole boot. Transmit stays gated. MCU `0x83`/`0x84`/`0x0F` stay unsent.

AUDIO plays unmuted at conservative volume 20. Volume and mute can change during playback. This is not a repeat of the 0093 factory-startup test or the 0095 no-tone investigation.

## Recovered commands that stay unsent

| Command | Frame | Factory path | Expected effect | Status |
|---|---|---|---|---|
| host `0x0F` | `55 AA 01 0F 00 F0` | `uart_com` receive `0x12` handler `0xE2800658` may send this through `0xE2801564` | startup acknowledgment candidate | unsent |
| mute `0x83` | `55 AA 01 83 00 7C` | `desktop.mod` `0xD8FC` when volume is 0, then `0xD00C` ioctl 2 | factory mute / zero volume | unsent |
| unmute `0x84` | `55 AA 01 84 00 7B` | `desktop.mod` `0xD8FC` when volume is nonzero, then `0xD00C` ioctl 2 | factory unmute / nonzero volume | unsent |

Receive `0x12` is a periodic clock report, not a static version report. Live 0095 payloads ran `07 E4 01 04 00 00 32 32` through `32 3B`, then `33 00`. That is 2020-01-04 00:50:50 through 00:50:59, then 00:51:00.

The MCU kept sending `0x12` on 0095 with no host transmit. Clock reports do not require a host ACK. Whether other MCU functions wait for the `0x0F` exchange remains unproven.

## Proposed functional tests, not yet approved

1. After Abe approves the 0096 write: boot 0096, confirm UART2 460800 clock frames in `mcu-svc.log`.
2. CONTROLS: clockwise increases volume, counterclockwise decreases volume, touch MUTE and UNMUTE, volume starts 20 unmuted. Apply changes to AuxDevice and codec HPVOL.
3. AUDIO: unmuted tone at volume 20. Adjust volume and mute during playback. Ask HEARD / NOT HEARD.
4. CAMERA: keep the 0095 preview. Reverse-trigger remains separate.
5. BLUETOOTH: guided listen while the MCU service owns UART2 at 460800.
6. Only after a later named approval: send one `0x84` unmute frame, listen for MCU reaction and cabin change, then send `0x83` to restore mute. Recovery is power-off and factory reboot. Do not enter firmware-update mode.

## Combined procedure after a later approved install

1. Insert the SD card and power the unit. Wait for `ZCD7106-20261225-0096`. Complete touch calibration if asked.
2. Open MCU. Leave the radio idle. Confirm UART2 460800 clock frames. Transmit stays gated.
3. Open CONTROLS. Turn the knob clockwise, then counterclockwise. Use touch MUTE and UNMUTE. STOP ends the watch.
4. Open AUDIO. Listen for the unmuted tone. Change volume and mute during playback. Mark HEARD or NOT HEARD.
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
