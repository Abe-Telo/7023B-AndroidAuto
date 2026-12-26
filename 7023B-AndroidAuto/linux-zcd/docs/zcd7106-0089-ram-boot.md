# 0089 RAM-first boot repair

Installed 2026-12-23 after Abe approved the write at 2:41 PM ET. 0086 remains the verified recovery baseline.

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

`PASS host_0089_ram`. Initramfs SHA-256 `18947A07EFA093D402559A5B8B9534541100A38C310A82CF1C91865D03A3C830`. Boot script SHA-256 `00FFED5DADD71D8304451EF1EB5DD80E78E5C0EF3AA9B3EA8C9049FDE4F94A7E`.

## Memory map

`MEMORY_0089_OK`. The in-place initramfs is `0x81000000-0x81401861`. The kernel decompressor relocation ends at `0x80d162d0`. The relocated 12 MHz DTB is `0x817fa000-0x817fed2f`, under `fdt_high=0x81800000`. CMA starts at `0x82400000`. Those regions do not overlap. The DTB load address `0x80C00000` sits inside the decompressor window only until U-Boot relocates the DTB.

## Install

Abe approved the write at 2:41 PM ET. Installed p2 `5B0C9F5AD59DBF72B7774C7079945ACC1898B913569EA9602B2D8EDBC1172213`. Live dump matched. The installed boot script contains the 0089 stage lines, `initrd_high=ffffffff`, `panic=0`, and `rdinit=/init`. That boot line has no `root=` and no `quiet`. p3 stayed `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144`. Recovery DTBs, `zImage`, and the SPI backup hash are unchanged. The card was ejected. The 3:08 PM ET photo shows `ZCD7106 MENU ZCD7106-20261223-0089`. RAM `/init` started. Abe said the menu rows are too small, and he wants a readable calibration pause. Do not write a later image until he approves it.
