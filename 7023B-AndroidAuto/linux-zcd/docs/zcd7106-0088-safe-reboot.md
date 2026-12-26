# 0088 RAM-first diagnostic

Installed 2026-12-22 after Abe approved final validation and deployment at 10:22 PM ET. The radio has not yet booted 0088.

## Boot

The FAT boot script loads the OSTree kernel, the p2 12 MHz device tree, and `/boot/zcd-0088.cpio.gz`, then boots with `rdinit=/init`. Production OSTree files remain on p2. If the RAM files are missing, the script falls back to the OSTree boot.

Load addresses:

- kernel `0x80008000`, inflated end `0x808D1C64`
- DTB `0x80C00000`, end `0x80C04D2F`
- initramfs `0x81000000`, end `0x8140180A`
- `fdt_high` and `initrd_high` `0x81800000`
- CMA starts `0x82400000`

These ranges do not overlap. Unpacked initramfs is 8488863 bytes. Peak estimate with the two 4 MB tmpfs mounts is 16877471 bytes, inside 27336704 available bytes.

## Runtime

`/init` is static ARM pid 1 from the initramfs. BusyBox, the menu, touch helper, and required libraries are in that initramfs. p3 is mounted only to store results. p2 is not the running root.

The first screen is a four-corner touch calibration, then a center tap that shows coordinates. The menu has the nine test screens, RUN ALL, a spacer row, and FINISH. FINISH requires a second confirmation tap.

After FINISH, pid 1 syncs and closes result files, unmounts SD filesystems normally, checks that no SD mount remains, and only then shows `SAFE TO REMOVE SD CARD`. After the card is removed, a two-second hold reboots to factory firmware. Touch stays available from RAM.

## Installed hashes

- p2 `3E289DCE36FE60CEB9255A04857DE0BB55959B7728B22B3C0A6A309244108012`
- initramfs `27CFFC7ABF1838D068CC120017804AD351422EB0646621AE43DBF594F70B58FA`
- boot script `67271EEF3C04E59BFBF2791C6F4B3C4784A493B475478F87B7EDC33F359AA954`
- 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`
- zImage `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`
