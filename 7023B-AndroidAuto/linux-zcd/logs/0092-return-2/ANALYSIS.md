# 0092 second return analysis

Read-only, 2026-12-25 after Abe said the card is in the PC. The card was not written. SPI and MCU were not written.

This boot is 0092, not 0093. p2 and the FAT boot script still match installed 0092. There is no `zcd-0093` image or flag on p2. There is no `ZCD7106-20261225-0093` directory on p3.

## Card hashes

- Disk 0 `SDDPTQD-1T00-1124-WD` NVMe. Disk 1 Realtek PCIE Card Reader SCSI, 127865454592 bytes.
- Return p2 `84E8F2118BBFE5297E5D09DF20AFCC6D19E20E46EF618D6642A1F63694564086` matches installed 0092.
- Return p3 `733C99047E95EEF27354F654010DF029D7881B682670E0A6E1687A9FB946728A` differs from the first 0092 return p3 `1C8C3EBB2FA3C7534951C628F1F1D0635B8DAA2B159FE1A92C23A42A4C3C6646`.
- Initramfs `447EF3CD4DD1CF51A5B3736FD961488FB8AFA9BEA18EA79679B67EB198F60633`.
- FAT boot script `89D035BC0CAB2F090BE8854638C087D84DBD2637F6C5216926E9319250F96D82`.
- Kernel `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`.
- 0089, 0090, and 0091 `menu.log` hashes match the first 0092 return.

## What ran

Calibration completed: `swap=0 invert_x=1 invert_y=0`, center `x=397 y=236`. AUDIO, MCU, USB, CONTROLS, and CAMERA ran. FINISH saved results. `SD SAVE OK`.

## Audio

Abe marked:

- codec tone: NOT HEARD
- AuxDevice `0x49` tone: SKIP
- FM 106.7 `0x42`: NOT HEARD
- Bluetooth `0x50`: NOT HEARD
- LINE IN `0x41`: SKIP

`audio.diag` is PASS. `audio.hw` is FAIL. Menu recorded `HARDWARE audio FAIL`.

Commands and registers did run:

- `tinyplay` returned `rc=0` four times on codec and AuxDevice steps.
- AuxDevice mute and volume commands returned `rc=0`.
- Factory analog `OM_DACA=0xCC068614` read back.
- After codec and AuxDevice playback, `DAC_DPC=0x80021000` and `OM_DACA=0xCCE6861E`.
- FM reception on 106.7: RSSI 100, SNR 20, stereo 1.

The 0092 codec-tone bug is still on this card: the codec step set `SRC=codec` and never sent AuxDevice source or volume. The later AuxDevice `0x49` step did send those bytes, then Abe skipped that path. Cabin sound FAIL stands.

## Controls

CONTROLS hardware PASS. The watch recorded 117 volume-knob `REL_WHEEL` events on `event2`. The only KEY line is touch `event1` code 330. No front-panel key appeared. 0092 CONTROLS only watches the knob. It does not send AuxDevice volume from those turns.

## Other results

- CAMERA: `/dev/video0` listed. Reverse preview is not implemented. Hardware UNKNOWN.
- MCU: listen-only. Hardware UNKNOWN.
- USB: observe ran. Hardware UNKNOWN.
- FM, Bluetooth, TOUCH, SD, and RUN ALL remain `NOT TESTED` on this boot.
