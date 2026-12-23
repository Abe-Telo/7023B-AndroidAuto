# RAM-resident diagnostic finish

Prepared 2026-12-22 after Abe's 5:53 PM ET priorities update. This is host-side source. The live card still holds 0086. This helper is not installed.

## Why

0086 ends with `DIAG DONE` while root is still `/dev/mmcblk0p2`. Taking the card out at that point is not a safe detach.

## Sequence

1. Flush diagnostic logs.
2. Copy the static helper onto tmpfs and exec it from RAM.
3. Move `/dev`, `/proc`, and `/sys` onto a tmpfs root.
4. `pivot_root` onto that tmpfs. `switch_root` is not used.
5. Unmount p3, FAT, OSTree `/sysroot`, and any remaining `mmcblk` mounts, then the old SD root.
6. Read `/proc/mounts`. If any `mmcblk` or `/dev/root` mount remains, show `POWER OFF THE RADIO` and `DO NOT REMOVE THE SD CARD`.
7. Only after that check passes, show `SAFE TO REMOVE SD CARD`.
8. Card-removal detection watches `/sys/block/mmcblk0` and `/proc/partitions`. After the card is gone, the screen changes to `CARD REMOVED`.
9. Touch stays on `/dev/input/event1` after the verified detach. The helper keeps polling that device from the tmpfs root.
10. Hold `REBOOT TO FACTORY RADIO` for two seconds. If the card is still present, the hold is ignored. After removal, the helper calls the kernel restart syscall. If that syscall fails, the screen says `POWER OFF THE RADIO`.
11. BootROM order is SD then SPI. A reboot with the card removed is the factory SPI path. That SPI boot is not yet measured on this new helper.

Touch on this radio is the SoC resistive controller `1c24800.rtp`, Linux `event1`. Display is `fb0` plus `tty0`.

## Host validation

`HOST_0086_OK` after the helper was added to the diagnostic flow. Host tests confirm:

- success path prints `SAFE TO REMOVE SD CARD`
- failed detach prints `DO NOT REMOVE THE SD CARD`
- the helper uses `pivot_root` and does not call `switch_root`
- host test reports card-removal detection
- simulated removal prints `CARD REMOVED`
- host test reports that touch remains available after verified detach
- host test reports that factory reboot uses the kernel restart syscall

The helper does not open `/dev/watchdog`. 0086 already sat at `DIAG DONE` without a 16 s reboot, so the finish path must not start a watchdog it does not pet.

## Not done

The live card was not written. The radio has not run this helper. SPI boot after card removal is not yet verified for this path. Do not deploy until Abe approves that write.
