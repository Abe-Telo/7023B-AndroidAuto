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
- Volume changes apply headphone volume and AuxDevice volume. DAC Playback Volume stays held at 20.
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

- Initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes)
- Boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes)
- Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`
- Predeploy `PREDEPLOY_0096_OK`

The original 0096 hashes are superseded.

## Gain separation

- DAC Playback Volume is held at 20. UI volume does not drive it.
- Headphone Playback Volume and AuxDevice volume follow the UI volume within the existing ceiling of 30.
- Live AuxDevice changes after init write the factory ioctl 5 volume byte only.
- Codec register and mixer snapshots are recorded before playback, during playback, and after shutdown.
- PE2 `PE_CFG0`, `PE_PULL0` and `PE_DAT` are logged observe-only before and during audio tests. Those registers are not written.
- Software playback success, codec configuration, electrical output, and cabin audibility stay separate. Electrical output is unmeasured.

## Remaining problems

- Cabin audio remains FAIL. Repaired 0096 has not been booted.
- Bluetooth integration is unverified. Clock-only UART activity proves receipt only.
- MCU `0x83`/`0x84`/`0x0F` are recovered and unsent. Hardware effect is unverified.
- A5 remains undriven. PE2 remains undriven. A3 KEY remains unverified.
- Steady-state factory DAC and headphone settings remain unresolved. Gain was not raised.

SPI and MCU were not written. The card was not written.
