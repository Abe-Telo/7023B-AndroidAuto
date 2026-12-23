# 0088 kernel panic

Photo: `internal/0088-kernel-panic.jpg`. The screen shows Linux 6.18.42, `mmcblk0p4` and `mmcblk0p5`, then:

`Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(0,0)`

Call trace ends in `mount_root_generic`. Then `Rebooting in 30 seconds`.

This read did not write the card, SPI, or MCU.

## Which boot path ran

This was the 0088 path.

The 0088 boot script sets:

`console=ttyS0,115200 console=tty0 panic=30 rdinit=/init cma=28M ...`

That command line has no `root=`. The script then runs `bootz` with the initramfs. If the initramfs is missing, the script falls back to the OSTree boot.

Every saved OSTree boot on this card used:

`panic=30 rootwait root=/dev/mmcblk0p2 rw rootfstype=ext4 ...`

A failed OSTree root mount would name `mmcblk0p2` or block `179:2`. The photo names `unknown-block(0,0)`, which is what the kernel prints when no root device was given.

The device-tree chosen bootargs are the NAND line with `panic=5` and `root=/dev/mtdblock2`. The screen says 30 seconds, so the kernel used the U-Boot 0088 arguments, not the raw device-tree NAND arguments.

`panic=30` alone does not separate the paths. Both the 0088 line and the OSTree line use it. The missing root device does separate them.

The card still has `/boot/zcd-0088.flag`, so the installed script runs the 0088 boot immediately.

## Why the panic happened

0088 userspace never started. The kernel started, found no usable RAM root, and then tried to mount a block root. The 0088 command line gave it no root device, so it panicked and rebooted after 30 seconds.

That is why p3 has no 0088 log. `/init` writes that log only after it starts. The kernel panic happens before that.

The initramfs file on the returned p2 is still `27CFFC7ABF1838D068CC120017804AD351422EB0646621AE43DBF594F70B58FA`. It still contains a static ARM `/init`. The kernel image still contains the initramfs unpacker and reads `linux,initrd-start` from the device tree. The installed U-Boot contains `bootz` raw-initrd support and the device-tree initrd properties.

## What is still unknown

The photo starts at the partition list. It does not show the U-Boot lines or the early kernel lines. Those missing lines would say whether U-Boot passed the initramfs, whether the kernel rejected it, or whether unpacking failed.

Possible remaining causes, not yet separated:

- U-Boot started the kernel and did not hand over the initramfs.
- The kernel received the initramfs and disabled or failed to unpack it.
- `/init` was not reached for another early reason.

No UART capture of this boot exists.

## Factory power check

The no-card power check is still needed. The photo shows an SD boot, because `mmcblk0` partitions are present. It does not show the factory SPI screen. The card is in the PC. Leave it there. With the card removed, a full power cycle still has to show whether factory firmware starts.
