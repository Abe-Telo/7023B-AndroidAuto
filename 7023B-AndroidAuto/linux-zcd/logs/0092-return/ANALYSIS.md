# 0092 return analysis

Read-only, 2026-12-25 after Abe said the card is back. The card was not written. SPI and MCU were not written.

Abe first reported that audio failed and that a 2-second screen hold did not reboot. At 1:30 PM ET he corrected that the reboot did work.

## Card hashes

- Return p2 `84E8F2118BBFE5297E5D09DF20AFCC6D19E20E46EF618D6642A1F63694564086` matches installed 0092.
- Return p3 `1C8C3EBB2FA3C7534951C628F1F1D0635B8DAA2B159FE1A92C23A42A4C3C6646` differs from pre-boot p3 `317103ADD38DB962478D498F86C28DF2893396065D595114157283BC61E5D664`.
- Initramfs `447EF3CD4DD1CF51A5B3736FD961488FB8AFA9BEA18EA79679B67EB198F60633`.
- Kernel `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`.
- 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`.
- 0089, 0090, and 0091 records remain on p3.

## What ran

Calibration completed: `swap=0 invert_x=1 invert_y=0`, center `x=404 y=223`. AUDIO, SD, CONTROLS, TOUCH, CAMERA, USB, RUN ALL, MCU, and BLUETOOTH ran. FINISH saved results. `SD SAVE OK`.

## Audio

Abe marked:

- codec tone: NOT HEARD
- AuxDevice `0x49` tone: NOT HEARD
- FM 106.7 `0x42`: NOT HEARD
- Bluetooth `0x50`: REPEAT, then NOT HEARD
- LINE IN `0x41`: SKIP

`audio.diag` is PASS. `audio.hw` is UNKNOWN. Menu recorded `HARDWARE audio FAIL`.

Commands and registers did run:

- `tinyplay` played `zcd-tone-low.wav` four times on codec and AuxDevice steps, `rc=0`.
- AuxDevice I2C slave `0x44` ACKed mute, source, and volume bytes, including UI 30 chip byte `0x09`.
- Factory analog `OM_DACA=0xCC068614` read back.
- After codec and AuxDevice playback, `DAC_DPC=0x80021000` and `OM_DACA=0xCCE6861E`.
- FM identify matched QN8035. Reception on 106.7: RSSI 98, SNR 24, stereo 1.

Cabin sound FAIL stands because Abe heard nothing. A successful command or register write is not a cabin result.

Software gaps found on this boot:

- Codec-tone step set `SRC=codec`, so it never sent AuxDevice source or volume after mute. The later AuxDevice `0x49` step did send those bytes and was still NOT HEARD.
- Initramfs has no `touch` applet. `zcd-audio-listen.sh` printed `touch: not found` and continued.
- First Bluetooth listen dropped from UI 5 to UI 1 after a VOL UP tap, because the menu volume loop can increment a stale reading. REPEAT then ran at UI 30 and was still NOT HEARD.

MCU `0x83`/`0x84` were not sent. Amplifier enable remains unconfirmed.

## Reboot

Abe corrected at 1:30 PM ET that the reboot did work. FINISH saved the RAM results, then pid 1 detached the SD card. Reboot-hold messages are written after that detach, so they are not on p3. The physical reboot result is Abe's correction.

## Other results

- CONTROLS: live knob `REL_WHEEL` and touch `BTN_TOUCH` were seen. Hardware PASS.
- CAMERA: `/dev/video0` listed. Reverse preview is not implemented. Hardware UNKNOWN.
- SD: integrity PASS.
- MCU and Bluetooth: listen-only. Hardware UNKNOWN.
