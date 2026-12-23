# 0089 RAM-first boot repair

Prepared 2026-12-23. The card was not written. 0086 remains the verified recovery baseline.

## 0088 finding

The deployed `f1c-boot.scr` matches the 0088 source. Its image name is `ZCD7106 0088`. The 0088 boot line loads the initramfs at `0x81000000`, then uses `${filesize}` in `bootz`.

`filesize` is stored as hexadecimal by this U-Boot. `echo` and `setenv` between the initramfs load and `bootz` do not change it. The 0088 initramfs is gzip, 4200458 bytes, `0x40180a`. `/init` is a static ARM executable.

The installed kernel has `CONFIG_BLK_DEV_INITRD=y` and `CONFIG_RD_GZIP=y`. The installed U-Boot supports raw initramfs sizes and writes `linux,initrd-start` and `linux,initrd-end`. The static device tree has no initrd properties. U-Boot adds them at boot.

0088 also set `initrd_high=0x81800000` and `fdt_high=0x81800000`. U-Boot copies the initramfs to the top of that window, then relocates the device tree under the same ceiling. The memory allocator is supposed to keep those copies apart. The 0088 check only validated the original load addresses.

The radio photo shows Linux started and then panicked on `unknown-block(0,0)`. That is the 0088 command line, which has no `root=`. `/init` did not start. The photo starts at the partition list, so the exact early failure line is still unknown. Adding `root=/dev/mmcblk0p2` would hide that failure and make the SD card the running root.

## 0089 repair

0089 stays RAM-first. The diagnostic boot:

- saves the initramfs size in `f1c_rdsize` immediately after the load
- keeps the initramfs at `0x81000000` with `initrd_high=ffffffff`
- keeps the 12 MHz device tree relocation at `fdt_high=0x81800000`
- prints a stage line for each load and for the `bootz` arguments
- uses `panic=0`
- halts if `bootz` returns, instead of rebooting or falling into the SD root

The in-place initramfs ends at `0x81401861`. That is above the kernel decompressor relocation end `0x80d162d0` and below the relocated device tree at `0x817fa000`.

`/init` prints `STAGE PID1 FROM RAM` before the menu. Touch calibration, RUN ALL, listen-only Bluetooth and MCU, FM and audio diagnostics, the 12 MHz SD path, safe SD removal, and the touchscreen factory reboot stay in the RAM diagnostic.

Embedding the initramfs in a new kernel is not required for this repair. The verified kernel already accepts an external gzip initramfs. A dedicated embedded kernel remains the next step only if 0089 still does not start `/init`.

## Host result

`PASS host_0089_ram`. Initramfs SHA-256 `18947A07EFA093D402559A5B8B9534541100A38C310A82CF1C91865D03A3C830`. Boot script SHA-256 `00FFED5DADD71D8304451EF1EB5DD80E78E5C0EF3AA9B3EA8C9049FDE4F94A7E`. The live card boot script is still the 0088 hash. Do not install 0089 until Abe approves that write.
