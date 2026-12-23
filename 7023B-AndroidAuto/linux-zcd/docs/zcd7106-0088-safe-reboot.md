# 0088 RAM-first diagnostic

Prepared 2026-12-22 after the 10:10 PM ET request. The live card still holds 0087. This revision is ready for deployment review. It is not installed. Do not write the card until Abe approves that write.

## 0087 result

0087 booted, wrote `MENU FINISH`, started RAM finish, and showed `SAFE DETACH FAILED`. The helper did not save the failing errno. Details are in `output/card-read/extract-0087-return/ANALYSIS.md`.

A child helper cannot unmount the SD root while pid 1 still runs from that root. Host experiment `sdroot-pin-experiment.txt` recorded errno 16 for that case. A RAM-started pid 1 unmounted a data disk successfully.

## RAM diagnostic

0088 builds a minimal initramfs. `/init` is the static ARM program `zcd-ram-init`. The diagnostic menu, touch helper, listen-only UART helpers, and observe scripts live in that initramfs.

The SD card is storage:

- p3 is mounted at `/var/log` for diagnostic results
- p1 may be mounted read-only for optional files
- p2 is not the running root

Production OSTree boot stays in the boot script. The RAM path runs only when `/boot/zcd-0088.flag` is present on p2. Without that flag, the existing OSTree boot remains.

Boot script `output/0088/f1c-boot-0088.cmd` loads:

- kernel from the OSTree `kernel_image` at `0x80008000`
- the p2 12 MHz device tree named by `uEnv.txt` at `0x80C00000`
- `/boot/zcd-0088.cpio.gz` at `0x81000000`
- `bootz 0x80008000 0x81000000:${filesize} 0x80C00000`
- `rdinit=/init`

The installed kernel image contains `Unpacking initramfs` and `rdinit=`. 0087 dmesg already showed the kernel checking `rdinit=/init`.

## Memory

0087 reported `Memory: 26696K/65536K available`.

Built initramfs:

- unpacked 8395903 bytes
- compressed 4155642 bytes
- compressed image fits the 6 MB load slot below `0x81800000`

Unpacked size is about 8.0 MB, inside the 26 MB available after the kernel.

## Touch

The helper reads `EVIOCGABS` for ABS_X and ABS_Y. It maps those driver ranges onto the 800x480 panel, then onto menu rows. The touch screen prints raw and mapped coordinates.

Host checks with range 0..4095:

- Y 853, 11 rows → row 3
- Y 1429, 11 rows → row 4
- X 0 → 0
- X 2048 → 400
- X 4095 → 799

Orientation stays the driver orientation. `swap`, `invert_x`, and `invert_y` default to 0 in `/etc/zcd-touch.cal`. 0075 did not record named corner taps, so a full glass calibration is still incomplete.

FINISH requires a second confirmation tap. One tap on FINISH does not shut down.

## Safe removal

After the menu exits, RAM pid 1:

1. syncs and closes result files
2. unmounts `/var/log` and any FAT data mount with a normal unmount
3. checks `/proc/mounts` for `mmcblk`, `/dev/root`, or `/dev/loop`
4. shows `SAFE TO REMOVE SD CARD` only after that check
5. keeps framebuffer, touch, and reboot in RAM
6. reboots only after the card is gone and REBOOT is held for two seconds

A failure shows `FAIL <operation> errno=<n>` and `DO NOT REMOVE THE SD CARD`. Lazy unmount is unused.

## Menu

The nine interactive screens remain. Row 10 is `RUN ALL`, which runs the independent observe and listen tests. FM tuner writes and the guided Bluetooth phone session stay on their own screens.

## Host validation

`PASS host_0088_ram` and `HOST_0088_RAM_OK`.

- boot script contains the initramfs load and `bootz` initrd argument
- initramfs contains `/init`, BusyBox, the menu, and the touch helper
- `/init` is a static ARM executable
- kernel image contains initramfs unpack support
- RAM pid 1 workflow mounted a data disk, saved a result, unmounted, and printed `SAFE TO REMOVE SD CARD`

The radio has not booted this initramfs. That physical boot waits for an approved deployment. The live card was not written.
