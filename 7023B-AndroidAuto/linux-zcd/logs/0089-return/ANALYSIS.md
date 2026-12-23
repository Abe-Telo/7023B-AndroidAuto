# 0089 return

Read-only, 2026-12-23 after Abe said the card is in the PC. The card was not written. 0090 was not deployed.

## Identity

- Disk 0 `SDDPTQD-1T00-1124-WD` NVMe 1024209543168 boot
- Disk 1 Realtek PCIE Card Reader SCSI 127865454592
- Boot magic `eGON.BT0`
- Return p2 `5B0C9F5AD59DBF72B7774C7079945ACC1898B913569EA9602B2D8EDBC1172213` matches the installed 0089 p2
- Return p3 `CF0DBDAD83B4E71E23436353EFBB552A8FFD3916A975809FD7A8154E962961A8` differs from the pre-boot p3 `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144`
- FAT `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`
- FAT boot script `00FFED5DADD71D8304451EF1EB5DD80E78E5C0EF3AA9B3EA8C9049FDE4F94A7E`
- 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`
- Recovery DTBs unchanged
- p2 `/boot/zcd-0089.cpio.gz` `18947A07EFA093D402559A5B8B9534541100A38C310A82CF1C91865D03A3C830`
- No 0090 files on p2
- SPI backup `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`

p2 is clean. Return p3 needed journal recovery. Recovery ran on a copy. The preserved dump was not modified.

## Diagnostic record

`/var/log/ZCD7106-20261223-0089/` is present. Older 0081R1 through 0087 directories remain. No 0088 or 0090 directory.

- `ram-init.log`: `STAGE p3 mounted for diagnostic results`
- Calibration completed: `swap=1 invert_x=0 invert_y=1`. Center `raw_x=2355 raw_y=1833 x=358 y=204`
- FM started 17 times. Last `fm-commands.log` records `fm reception established rssi=118 stereo=1` on WLTW 106.7. Cabin sound is UNKNOWN
- AUDIO started 121 times. Mixer observe only. Cabin UNKNOWN
- BLUETOOTH started. Listen windows search, connect, and play completed. The pause window started. Disconnect did not start. `bluetooth-result.txt` is empty
- UART listen stayed listen-only. ttyS2 play capture: 200 bytes, 0 `55 AA`, 0 `AA 55`
- MCU, CONTROLS, TOUCH, CAMERA, USB, SD, and RUN ALL did not start
- `menu.log` has no `FINISH` and no `SAFE TO REMOVE SD CARD`
- `ram-init.log` has no detach and no `SAFE TO REMOVE SD CARD`

FINISH and safe removal did not run. The dirty p3 journal matches a stop before RAM detach.

The repeated FM and AUDIO starts match Abe's report that the 0089 rows are too small and he hits the wrong buttons.

`menu.log` has 174 touch samples. 133 mapped to row 1. After `STEP OK fm` or `STEP OK audio`, the next tap is almost always `y` 25–66, `row=1`. 0089 action screens used 4 bands of 120 pixels, so START occupied `y` 0–119. That tap started the same test again. AUDIO is a fast mixer dump, so it restarted 121 times. FM is slower, so it restarted 17 times. `zcd-touch-choice` did not flush queued events, wait for an already-down finger, or require idle before the next selection.
