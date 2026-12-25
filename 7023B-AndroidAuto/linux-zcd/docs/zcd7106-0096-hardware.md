# ZCD7106 0096 functional hardware integration

Prepared offline 2026-12-25 after Abe's 4:09 PM ET 0095 observations. The card still holds 0095. 0096 is not installed.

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

## Offline hashes

- Initramfs `3C4B282A0836D4FFB62E02F2BCAACD07A87FE0D507BF17C86DFDE58466FFB6EB`
- Boot script `CEED4392D95B5F21345FFE493BE747003DF655131978E3C99BA654AB855D75C9`
- Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`
- Predeploy `PREDEPLOY_0096_OK`

SPI and MCU were not written. The card was not written.
