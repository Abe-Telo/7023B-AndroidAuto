# ZCD7106 0096 functional hardware integration

Prepared offline 2026-12-25 after Abe's 4:09 PM ET 0095 observations. Repaired and rebuilt 2026-12-26 after the Codex review. The card still holds 0095. 0096 is not installed.

## 0095 physical results

- Live reverse-camera picture works. Camera hardware PASS.
- Volume knob works both directions. Direction is reversed.
- Cabin sound is still not working.
- Volume diagnostic displayed MUTE.
- UART2 `ttyS2` at 460800 captured 33 factory `55 AA` frames, all checksum OK, 0 framing errors.

## 0096 changes

- Knob invert: clockwise increases volume, counterclockwise decreases volume.
- Default operational state is unmuted at volume 20.
- Volume changes apply AuxDevice `plan-vol` and codec HPVOL.
- Touch MUTE/UNMUTE while knob-push detection remains unresolved.
- Protective mute remains during audio init, source switching, and shutdown.
- Persistent MCU service on UART2 at 460800, with frame validation, receive dispatch, logging, and gated transmit.
- AUDIO is unmuted playback at volume 20, not a repeat of 0093 factory startup or 0095 no-tone investigation.
- Camera preview is the preserved 0095 TVD path.
- MCU `0x83`/`0x84`/`0x0F` stay unsent.

## Repair integration

- Codex `b4dd0db` and `302fdc8` are integrated.
- MCU replay streams past 4096 bytes and does not append to raw evidence.
- UART capture flushes each read and drains remaining bytes on shutdown.
- Baud and 8N1 are verified. `0x14` source/mode and `0x15`/`0x19` status are logged.
- MCU and Bluetooth windows require fresh checksum-valid frames.
- Audio init, register readback, playback, mute, and shutdown failures are recorded.
- Volume zero silences output. Only Linux `KEY_MUTE` toggles panel mute.

## Offline hashes

- Initramfs `CCE677665EC653D8CD1CFA1B38AEA53F086345A35802CE28435A6C5F69F9512D` (4663507 bytes)
- Boot script `1D115B6765E9F6678C987D6C2901728BF19CD6980EB2A63FE1F44CF7ED21E546` (19434 bytes)
- Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`
- Predeploy `PREDEPLOY_0096_OK`

The original 0096 hashes are superseded.

## Remaining problems

- Cabin audio remains FAIL. Repaired 0096 has not been booted.
- Bluetooth integration is unverified. Clock-only UART activity proves receipt only.
- MCU `0x83`/`0x84`/`0x0F` are recovered and unsent. Hardware effect is unverified.
- A5 remains undriven. A3 KEY remains unverified.

SPI and MCU were not written. The card was not written.
