# 0084 OSTree 1 MHz activation

0083 copied the 1 MHz DTB onto the FAT boot partition. The bootloader script reads `/boot/loader/uEnv.txt` from partition 2. That file names:

`/boot/ostree/buildroot-d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf/devicetree-6.18.42`

0084 replaces that p2 file with the validated 1 MHz / 1-bit DTB:

- SHA-256 `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`
- `bus-width = <1>`
- `max-frequency = <1000000>`

The 400 kHz rollback stays off-card and on FAT. Do not treat a FAT DTB copy as the activated boot DTB.
