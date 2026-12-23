# 0088 return

Read on 2026-12-23 after Abe reported the card is in the PC and the radio reboots and does not turn on. This read did not write the card.

## Card evidence

- Disk 0 and Disk 1 matched the required identity.
- Boot magic remains `eGON.BT0`.
- FAT boot script, `zImage`, and 12 MHz DTB hashes still match the 0088 install.
- Return p2 hash `3E289DCE36FE60CEB9255A04857DE0BB55959B7728B22B3C0A6A309244108012`, unchanged from the install.
- Return p3 hash `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144`, unchanged from the 0087 return.
- p2 and p3 `e2fsck -n` are clean.
- `/boot/zcd-0088.flag` and `/boot/zcd-0088.cpio.gz` are still present.
- OSTree `uEnv.txt` and the 12 MHz DTB are unchanged.
- p3 has no `ZCD7106-20261222-0088` directory.
- The last saved Linux boot is still the 0087 OSTree boot. `messages` still ends at sysctl after the 0087 p3 mount.
- Launcher log still ends at `ZCD7106-20261222-0087`.

## Meaning

0088 RAM pid 1 mounts p3 and writes `ram-init.log` as soon as it starts. That file is absent, and p3 is unchanged. The returned card therefore has no record that 0088 Linux userspace started.

The current radio symptom is reported with the card in the PC. Factory firmware boots from SPI when the card is absent. This read cannot show the factory screen, the power state, or a reboot loop on the radio.
