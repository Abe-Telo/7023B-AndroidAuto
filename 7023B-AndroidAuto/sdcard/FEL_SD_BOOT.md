# MicroSD FEL plan

The front slot is BootROM SDC0. RAW01 and RAW02 proved SRAM boot and raw writes. DRM04 through DRM28, including the DRAM result and the locked panel clock, are in `TEST_RESULTS.md`. This file is the plan for the public FEL stub. That stub does not program SPI. The program that did program SPI, and the image it wrote, are in `SPI_RECOVERY.md`.

## What the stub is

`fel-sdboot.sunxi` in this directory is the official sunxi-tools FEL SD boot file.

- 8192 bytes
- SHA-256 `2ccec08a026840571f3804671ba72afae840db27112a43f2b1f122075bc808bc`
- `eGON.BT0` at offset 4
- Upstream path: `https://github.com/linux-sunxi/sunxi-tools/blob/master/bin/fel-sdboot.sunxi`
- Branch tip at download: `60191637fffdfac08cdf5dbe5523afe63af7002d`

The BootROM on an F1C100S/F1C200S checks SDC0 (PF0–PF5) before SPI flash. A valid image at byte offset 8192 runs from SRAM. This image's purpose is to enter FEL. It does not program SPI.

The front slot is that SDC0. A blank screen still has more than one cause. USB `1F3A:EFE8` was not used to name FEL, because the front USB-A port stayed unplugged.

## What will not be written

- `sdcard.img` from `mbt28/f1c200s-linux`
- Any remont-aud or 4PDA update
- Any image that formats the card as a vendor update (`update.img` and similar names stay off the card)
- The Windows system disk, or any disk that has not been identified in the same session by number, model, serial, and size

## Approved sequence, when the operator asks for it

The slot question is already answered. This sequence stays the rule for any later use of the stub. A vendor update stays off the card. A wrong disk is still the hazard.

1. Run `Watch-UsbDevices.ps1 -Mode disks` with the spare card in the **PC** reader.
2. Read the disk number, model, serial, and size back. Stop if more than one removable disk is plausible.
3. Copy the whole card to a file under `backups/` so the card can be restored. That copy is a read of the card.
4. Write only the 8192-byte stub at offset 8192 of that disk.
5. Eject the card from the PC.
6. With the vehicle parked, insert the card into the radio and power it up.
7. On this radio the front slot is SDC0. A valid stub keeps the normal home screen away. The stub does not write SPI. Recovery is: remove the card, press the reset pinhole, cycle ignition.
8. If the home screen appears with the card inserted, the card was not accepted. Remove the card.
9. Do not answer a format prompt. Do not start FW Update.

A PC USB cable is not part of this sequence. FEL can be inferred from the missing home screen, with the limitation that a blank screen has more than one cause. Distinguishing "FEL" from "failed boot" by seeing USB `1F3A:EFE8` needs a later, separate decision about VBUS, after this behavior is known.

## UART

`sunxi-tools` also builds `uart0-helloworld-sdboot`, which prints a line on UART0. The radio's UART pins are not on the front panel. A silent card that only toggles a trace is a weaker first test than `fel-sdboot`, because there is nothing to see without opening the case. It stays unused for now.
