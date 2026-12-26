# 0090 return

Read-only, 2026-12-23 after Abe said the card is in the PC. The card was not written. No new image was written. The card stays in the reader.

## Identity

- Disk 0 `SDDPTQD-1T00-1124-WD` NVMe 1024209543168 boot
- Disk 1 Realtek PCIE Card Reader SCSI 127865454592
- Boot magic `eGON.BT0`
- Return p2 `C6EB4076C3A36E23294DA516ED77BE4D550021A4D055383D20E3DEA8D37598B4` matches the installed 0090 p2
- Return p3 `9B6D74ADC47EA247ECFF36CB1ABE46973B4ED5D6C5861D63B2B296642BF95FB6` differs from the pre-boot p3 `CF0DBDAD83B4E71E23436353EFBB552A8FFD3916A975809FD7A8154E962961A8`
- FAT `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`
- FAT boot script `1260649B70CF51777D579F48CD72F9097911007B5B200D9636C16B528F8F20BA`
- 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`
- Recovery DTBs unchanged
- p2 `/boot/zcd-0090.cpio.gz` `7A7A3DCFE820722E06632CCAF5AC6FFFFC51DF0256F777DA3DB667B1F31FC6AC`
- p2 flag `ZCD7106-20261223-0090`
- 0089 initramfs remains on p2
- SPI backup `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`

p2 is clean. Return p3 needed journal recovery. Recovery ran on a copy. The preserved dump was not modified.

## Photos and videos

- `0090-cal-result.jpg`: CALIBRATION RESULT `RAW_X=2113 RAW_Y=1978 X=387 Y=231 ROW=6 SWAP=0 INVERT_X=1 INVERT_Y=0` and CONTINUE
- `0090-menu.jpg`: `ZCD7106 0090 TAP A BUTTON` with large FM, AUDIO, BLUETOOTH, MCU, CONTROLS, TOUCH, CAMERA, USB, SD, RUN ALL, and FINISH buttons
- `0090-boot.mp4`: 16.03 s, recorded 5:21:07 PM ET. The 0090 menu stays on screen. Abe taps FM, MCU, FINISH, RUN ALL, and nearby buttons. The screen never leaves `TAP A BUTTON`. No action screen, result screen, FINISH confirm, or SAFE TO REMOVE SD CARD appears.
- `0090-boot-2.mp4`: 8.26 s, recorded 5:22:22 PM ET, no caption. The graphical menu is gone. The console repeats `/usr/bin/zcd-menu.sh: line 859: can't create /var/log/ZCD7106-20261223-0090/menu.log: Input/output error`. Line 859 is `zcd-touch-choice --xy 2>>"$LOG"`. After p3 became unwritable, every touch poll failed to append to `menu.log` and printed that error over the framebuffer.

## Diagnostic record

`/var/log/ZCD7106-20261223-0090/` is present. Older 0081R1 through 0087 directories remain. The 0089 directory remains.

- `ram-init.log`: `STAGE p3 mounted for diagnostic results`
- Calibration completed: `swap=0 invert_x=1 invert_y=0`. Center `raw_x=2113 raw_y=1978 x=387 y=231 row=6`. CONTINUE recorded. `STEP OK touchcal`
- After CONTINUE, 23 menu taps were logged. Each hit a named button: BLUETOOTH 5, CAMERA 1, MCU 1, USB 1, SD 1, CONTROLS 1, FM 2, RUN ALL 3, TOUCH 1, FINISH 7. AUDIO was not tapped.
- Each of those taps was then logged as `ignored choice tap menu ... hit=...` plus the hit name on the next line
- Every 0090 `.diag` and `.hw` file is still `NOT TESTED`
- No `MENU FM START`, `MENU AUDIO START`, `FINISH requested`, or `SAFE TO REMOVE SD CARD`
- `menu.log` ends with NUL bytes. That matches a dirty unmount or power-off before RAM detach
- `ram-init.log` has no detach and no `SAFE TO REMOVE SD CARD`

FINISH and safe removal did not run. The dirty p3 journal matches a stop before RAM detach.

## Why every menu tap was ignored

`read_menu_choice` calls `log "tap $_kind x=$1 y=$2 hit=$_hit"` and then `echo "$_hit"`. `log()` writes the same line to stdout. The main loop does `_choice=$(read_menu_choice menu)`, so `_choice` became a multi-line string such as `tap menu x=504 y=106 hit=bt` plus `bt`. `run_choice` did not match `bt`, `fm`, or `finish`. It logged `ignored choice`.

The hit names and coordinates match the large buttons. Calibration CONTINUE worked because `wait_continue` does not capture stdout of `log`. This is a 0090 menu-dispatch bug. Touch mapping after calibration is working.

Host test `ZCD_HOST_TEST=1` skipped the live loop and fed `ZCD_MENU_SCRIPT` choices directly, so it did not catch this.

## 0089 preservation

0089 `menu.log` SHA-256 `FC04142E60A9C28279F440AC4D6D272E1BC01C48367E6D350C1E5F25FF9201E7` matches the 0089 return extract. FM 17 starts, AUDIO 121 starts, `fm-commands.log`, `fm-result.txt`, `audio-result.txt`, `touchcal-result.txt`, and `zcd-touch.cal` remain. 0089 calibration is still `swap=1 invert_x=0 invert_y=1`.

`messages` still shows an earlier OSTree root mount. The 0089 return extract had the same leftover lines. The 0090 RAM menu did run.

## Card state after this read

The card is still in the laptop reader. `D:` is mounted. The card was not written and was not ejected. Do not write a new image until Abe approves that write.
