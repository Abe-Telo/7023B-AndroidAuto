# ZCD7106 1 MHz / 1-bit activation

The 1 MHz DTB is validated:

- file `suniv-f1c200s-lctech-pi-1mhz.dtb`
- SHA-256 `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`
- `bus-width = <1>`
- `max-frequency = <0xf4240>`

The 400 kHz rollback remains:

- file `suniv-f1c200s-lctech-pi-400k-rollback.dtb`
- SHA-256 `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`

Abe approved the Disk 1 write at 2:52 PM ET. The 0083 install copied the 1 MHz DTB onto FAT. The 0083 boot still loaded p2 OSTree `devicetree-6.18.42`, hash `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`, 400 kHz. Live `max-frequency=400000`. Timed p2 reads were about 47 KB/s. The next 1 MHz activation must replace that p2 OSTree DTB and keep the 400 kHz rollback. Do not advance to 4 MHz or 12 MHz until 1 MHz has booted. Throughput must read `/dev/mmcblk0p2`, not a cached rootfs file.
