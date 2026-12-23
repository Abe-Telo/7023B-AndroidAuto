# 0087 diagnostic boot, read 2026-12-22 9:45 PM ET

The SD card returned after the 0087 radio boot. This read did not write the card. Abe reported that safe SD removal and touchscreen reboot failed. The radio showed `SAFE DETACH FAILED`, `POWER OFF THE RADIO`, and `DO NOT REMOVE THE SD CARD`. Waiting longer did not change the screen.

## Preserved dumps

| File | SHA-256 |
|---|---|
| Installed p2 | `2793A9B5B67BF18C6464C6132BA312DC497CCD0C9D60A609BFFB604E31BE6114` |
| `p2-0087-return.ext4` | `CB9BFAC9BB4EF546CC50D6FB1CED77204E98D2127458F9FBC9ECFC10F09487C0` |
| `p3-0087-return.ext4` | `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144` |

SPI backup still `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Boot magic `eGON.BT0`. FAT copies are in `0087-fat-return/`. Journal replay was done only on copies. The failure photo is `safe-detach-failed.webp`.

Raw p2 `e2fsck -n` still needs journal recovery and reports filesystem errors. Raw p3 `e2fsck -n` is clean. The 0086 return left both p2 and p3 needing recovery. The 0087 p3 clean state is consistent with p3 being unmounted before power-off. It is not a saved errno.

## What executed

Revision `ZCD7106-20261222-0087` booted. Launcher start 6 s. Runner `STARTED` 7 s. `test-classes.txt` was written. `menu.log` is exactly `MENU FINISH`. `RUNNING` is still present. There is no `DONE` file and no per-test result file.

These 0087 tests did not run: FM, audio, Bluetooth CAR-KIT session, MCU/UART listen, physical controls, touch watch, camera, USB, and SD observe. No new `bt-*-ttyS*.bin` or `mcu-*.bin` files were written. Cabin sound remains UNKNOWN. MCU `0x83`/`0x84` were not sent.

`zcd-ram-finish.log` is exactly `ram finish start`. The helper closed that log before `pivot_root`, so later errno values were not saved. The photo's kernel line `[ 211.484337] random: crng init done` is not in the saved `messages` file. The 0087 boot tail in `messages` stops at sysctl after the p3 mount.

## Why the menu finished immediately

`zcd-touch-choice.c` mapped `row = y * rows / 480` and clamped to the last row. The kernel `sun4i-ts` driver sets ABS_X and ABS_Y to 0..4095. 0075 captured ABS_Y 853 and 1429. Both values are greater than 432, so both map to row 10, FINISH. The first tap therefore started RAM finish without running a test.

## Why safe detach failed

The radio did not persist the failing operation or errno. The saved evidence is:

- RAM finish started.
- The failure screen was shown.
- p2 still needs journal recovery.
- p3 is clean, unlike the 0086 return.

Host experiments after the return:

- pid 1 started from an SD-like root, `pivot_root` succeeded, then `umount /oldroot` failed with errno 16, `Device or resource busy`. After the pivot, pid 1's executable path was `/oldroot/init`.
- pid 1 started from RAM, with the SD-like disk mounted only as data, `umount` of that data mount succeeded.

The 0087 helper is a child of the menu. BusyBox init remains pid 1 and was started from the SD root. `stop_sd_users` skips pid 1. Unmounting the SD root while pid 1's executable still lives on that root returns EBUSY. Lazy unmount was not used, and it is not a substitute for a real detach.

OSTree leaves the physical p2 at `/sysroot` under the deployment root. That layout adds more SD mounts that must be released. The radio errno for those unmounts was not saved.

## Comparison with 0086

0086 ran seven sequential steps and wrote `DIAG DONE` at 76 s. 0087 started the interactive menu and then went straight to FINISH. 0086 remains the verified hardware baseline for 12 MHz SD, storage integrity, FM reception, and stereo lock.

## 0088 direction

0088 maps touch with the 0..4095 ABS range, keeps the shutdown log open, and shows the failing operation and errno on the screen. Safe removal still requires pid 1 to start from RAM, with the SD card mounted only as data. The current boot script loads no initramfs. 0088 is not ready for a card write or another car visit until that RAM pid 1 path is integrated and validated. The live card was not rewritten.
