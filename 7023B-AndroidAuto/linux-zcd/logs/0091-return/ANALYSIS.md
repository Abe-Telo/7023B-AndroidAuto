# 0091 return

Read-only, 2026-12-24 after Abe said the card is back in the PC. The card was not written. No new image was written. The card stays in the reader.

## Identity

- Disk 0 `SDDPTQD-1T00-1124-WD` NVMe 1024209543168 boot
- Disk 1 Realtek PCIE Card Reader SCSI 127865454592
- Boot magic was not re-read this session. PhysicalDrive1 needs elevation, and the UAC prompt was canceled twice. Partition reads of p2 and p3 succeeded without elevation.
- Return p2 `4D2646B326E4EA0A65E0C28E05F9DC1A33F549C951E2497BC11BD7677C6DD368` matches the installed 0091 p2
- Return p3 `317103ADD38DB962478D498F86C28DF2893396065D595114157283BC61E5D664` differs from the pre-boot p3 `9B6D74ADC47EA247ECFF36CB1ABE46973B4ED5D6C5861D63B2B296642BF95FB6`
- FAT `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`
- FAT boot script `E41844BBAD0A540AFED2AC0BCCAFC98A0586EA1707F73B3ECC32028D8C35AA35`
- 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`
- Recovery DTBs unchanged
- p2 `/boot/zcd-0091.cpio.gz` `A6F0EFDC7F82F56C7AC528A487C12963C85F2B0C37351674EA1681A6A7691B0C`
- p2 flag `ZCD7106-20261223-0091`
- 0089 and 0090 initramfs files remain on p2
- SPI backup `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`

p2 is clean. Return p3 `e2fsck -n` completed clean. The preserved dump was not modified.

## Diagnostic record

`/var/log/ZCD7106-20261223-0091/` is present. Older 0081R1 through 0090 directories remain.

- Calibration completed: `swap=0 invert_x=1 invert_y=0`. Center `raw_x=2006 raw_y=2060 x=408 y=241 row=7`. CONTINUE recorded. `STEP OK touchcal`
- Menu taps started named tests. The 0090 ignore-choice bug did not recur.
- FM started. Tuner reception on WLTW 106.7: RSSI 91, SNR 21, FSM 5 receiving, stereo 1. `DIAG fm PASS`. `HARDWARE fm PASS` because the log contains `fm reception established`. Cabin remains UNKNOWN. Phase 3 analog write failed: `devmem: not found`, `factory FM analog write rc=127`, then `fm approved path failed`.
- CONTROLS, CAMERA, BLUETOOTH, MCU, and AUDIO started. AUDIO was repeated once. Each of those recorded `DIAG PASS` and `HARDWARE UNKNOWN`.
- TOUCH, USB, SD, and RUN ALL remain `NOT TESTED`.
- MCU listen: ttyS2 36 bytes, 0 `55 AA`, 0 `e3 66`, 7 `e3 24`. No bytes transmitted.
- Bluetooth listen-only session ran. Discovery transmit stayed unsupported. No Bluetooth UART bytes transmitted.
- Camera observe listed `video0`. Capture stayed UNVERIFIED. Abe has not reported a picture from this boot.
- FINISH was requested, confirmed, and ran. `SD SAVE OK`. `ram-init.log` records `STAGE results synchronized before detach`.
- `ram-init.log` does not contain `SAFE TO REMOVE SD CARD`. That line is written after p3 is unmounted, so a successful detach would not leave it on the card. Abe has not reported whether the screen showed SAFE TO REMOVE.
- p3 clean journal is consistent with a completed save and unmount. It is not a substitute for Abe seeing SAFE TO REMOVE.

`messages` still shows an earlier OSTree root mount. The 0090 return had the same leftover lines. The 0091 RAM menu did run.

## 0089 and 0090 preservation

0089 `menu.log` SHA-256 `FC04142E60A9C28279F440AC4D6D272E1BC01C48367E6D350C1E5F25FF9201E7` matches the 0090 return extract. 0090 `menu.log` SHA-256 `C8815D6C64FFFE12BBBB5546622EE17E9436131BB25FF954B5F0523F8ACD4537` matches the 0090 return extract.

## Card state after this read

The card is still in the laptop reader. `D:` is mounted. The card was not written and was not ejected. Do not write a new image until Abe approves that write.
