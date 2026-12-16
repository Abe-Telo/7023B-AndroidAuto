# SPI recovery

On 16 Dec 2026 an interrupted firmware update left this radio with a black screen. The front microSD card booted the radio, and the program on the card wrote the original 8 MB image back onto the internal SPI chip and verified the readback. The radio then came back. This file is how to do that again.

The backup is [backups/spi-original.bin](backups/spi-original.bin). The factory FEX body stays out of git. A donor dump, including any remont-aud file, is not a substitute for this image.

## The image

| | |
|---|---|
| File | `backups/spi-original.bin` |
| Size | 8388608 bytes |
| SHA-256 | `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498` |
| Chip | JEDEC `1C 70 17` (Eon EN25QH64, 8 MB), one chip select |
| Boot header | `eGON.BT0`, factory boot0 length `0x3600` |

The flasher refuses to erase unless the card's copy hashes to that value and the chip answers `1C 70 17`. Those two checks are in the program, not only in the PC script.

## Two different cards

Restoring this image is not a menu update.

- **Recovery.** The card boots, copies `spi-original.bin` onto the SPI chip, and halts. Do not open FW Update for this. The recovery image is not an `ePDKv100.img`.
- **A later menu update.** The radio has to boot from the SPI chip and reach the menu. The recovery program must not still be in the card's boot slot, or the radio runs the flasher again and never shows the menu. The only menu choice this work allows is MP5, and only for a package whose payload is the image you mean to try. MCU stays unselected. V129.49 stays.

A black screen with the recovery card inserted means the program is running or has halted. It does not, by itself, mean the chip was programmed. Sector 2000 stage 15, or the home screen after the card is removed, is the result.

## What the program does

BootROM SDC0 (the front slot, pins PF0–PF5) loads `eGON.BT0` from card offset 8192 into SRAM before it tries SPI. The installer builds that boot image from the first `0x3600` bytes of the backup. The instruction at file offset `0x2070` normally loads boot1 from SPI. The installer replaces it with a branch to `0x3600`, which is [sdcard/diag/sram-spirec/flash.c](sdcard/diag/sram-spirec/flash.c). Factory boot0 has already set up DRAM by then.

The flasher reads the 8 MB file from the NTFS file `D:\SPIREC\original.bin` by its on-disk extents, into DRAM at `0x81000000`. It hashes that buffer. Then it reads the chip's JEDEC id. Then it checks that a 36-byte SPI transfer matches a short read. Only after that does it clear block protection, chip-erase, program in 32-byte chunks, and compare the full readback. It writes a record to card sectors 2000 and 2001 and halts. It does not jump to boot1, and it does not talk to the MCU.

The erase wait is 170 seconds. Leave the car on through the erase, the programming, and the verify. Turning the ignition off in the middle of a write is how the screen went black the first time.

The combined boot image on the 16 Dec recovery card was 21504 bytes, eGON checksum `DEB13102`, sectors 16 through 57. The file itself sat at LBA 58440 for 16384 sectors. A later run can print a different checksum and a different LBA, because both follow where Windows placed the file. The 8 MB hash does not change. The installer prints the values it wrote.

## Rebuild the loader

The source is [sdcard/diag/sram-spirec](sdcard/diag/sram-spirec). `flash.bin` is a build product and is not in git. From the `7023B-AndroidAuto` directory:

```powershell
docker run --rm -v "${PWD}:/src" ubuntu:24.04 bash /src/sdcard/diag/sram-spirec/build-inner.sh
```

The script hashes the backup with the same SHA-256 code on the host compiler and under QEMU, then links `start.S` and `flash.c` at `0x3600` for an ARM926. The link fails if the image, including BSS, passes `0x6800`. Ubuntu 24.04 reproduces the loader that ran in the car: 7489 bytes, `ORIGEXT1` at offset 7349, `flash_entry` at `0x3600`, `_end` at `0x5790`. The script prints that size. The installer refuses a loader that has no `ORIGEXT1` marker or is longer than `0x3200`. A different GCC can place the marker a few bytes later and still be accepted; the car ran the 7489-byte file.

## Write the card

The writer is [sdcard/diag/Install-SpiRecovery.ps1](sdcard/diag/Install-SpiRecovery.ps1). It elevates itself. It reads `backups/spi-original.bin`, checks the size and the SHA-256, and stops if either is wrong.

On this laptop it also stops unless the disks are still the pair from the USB-02 inventory:

- Disk 0: NVMe, 1024209543168 bytes, the boot disk
- Disk 1: `Realtek PCIE Card Reader`, SCSI, 127865454592 bytes, not boot, not system, and the only such disk
- Partition D: NTFS on disk 1 at offset 1048576

Those checks exist so the laptop disk is never the target. On another PC, change them only after reading the disk number, model, and size in the same session. The script writes `\\.\PhysicalDrive1` and nothing else.

It also stops if `\C500_7\ePDKv100.img` is still on E, F, G, or H. A recovery card and an update package do not belong on the card at the same time. Delete those files, then run the script.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\sdcard\diag\Install-SpiRecovery.ps1
```

A finished run logs `EXTENTS match the original image`, `BOOT readback ok`, `LOG sector 2000 WAITING`, and `EJECT True`. If the boot-slot readback fails, the script writes the previous bytes back. The MBR is compared and must be unchanged. Take the card only after it has ejected.

## In the car

Park the vehicle. Put the card in the front microSD slot. Turn the car on and leave it on. The screen can stay black the whole time. Wait well past the erase. Power off, take the card out, and power on. The home screen should return.

If the home screen is back and the card's sector 2000 is stage 15 with the hash below, the chip matches the backup. Take the card out for normal use. Leaving it in boots the flasher again.

If the screen stays black after the card is out, put the same card back in and leave the car on again. Do not open FW Update. Do not choose MCU. Do not write a different file.

## Sector 2000

The flasher writes this record to LBA 2000 and LBA 2001. Offsets are little-endian.

| Offset | Field |
|---|---|
| 0 | `SPIREC1` and a zero byte |
| 8 | `SPIREC-20261216A` |
| 24 | stage |
| 28 | error |
| 32 | JEDEC id, `1C 70 17 00` when the chip matches |
| 36 | status register |
| 40 | pages programmed |
| 44 | bad bytes on the last verify |
| 48 | first mismatch, or `FFFFFFFF` when the compare finished |
| 52 | timer flag |
| 56 | SHA-256, 32 bytes |

| Stage | Meaning |
|---|---|
| text `stage=0 WAITING` | The PC wrote the card. The radio has not run the flasher. |
| 1 | Entered |
| 2 | Image read from the card |
| 3 | Hash matched. The chip is still untouched. |
| 4 | Hash did not match. The chip was not erased. |
| 5 | JEDEC matched |
| 6 | JEDEC missing or wrong. The chip was not erased. |
| 7 | The SPI transfer check failed. The chip was not erased. |
| 8 | Block protection would not clear |
| 9 | Write enable failed |
| 10 | Erase started |
| 11 | Erase failed |
| 12 | Programming |
| 13 | Programming failed |
| 14 | Verifying |
| 15 | Verified. `first` is `FFFFFFFF` and the SHA-256 is the backup hash. |
| 16 | Readback did not match |
| 17 | The card log or the image read failed |

Before the boot slot was cleared for the later update try, sector 2000 on the card that had just restored the radio was stage 15: JEDEC `1C 70 17`, `first` `FFFFFFFF`, and SHA-256 `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`.

## The update tried after the restore

Once the radio was up, the same card was prepared for one menu update and ejected. This is not the recovery image.

- Sectors 16 through 57 (21504 bytes at offset 8192) were set to zero so the radio boots the restored chip instead of the flasher. The MBR was unchanged.
- `\C500_7\ePDKv100.img` was copied to E, F, G, and H. The package is 8390656 bytes, magic `IMAGEWTY`, SHA-256 `d35e50060cc7a6521205424c5221a41adca67dea0d69c4348b6b1763f1de1bd2`.
- The payload starts at file offset 2048 and is 8388608 bytes, SHA-256 `7c1fa936b8ec7142eca313dfa58f4b6cbbe274386a9f929654c54490f679fcada`. Sixteen bytes differ from the backup: ASCII `2021-01-01` becomes `MP5-C-0001` at payload offsets 164824 and 165963. Nothing else in the image changes. The package is not in git.

In the car: card in, car stays on, the normal screen should appear. Open FW Update and choose **MP5**. Leave the car on until it finishes. The version string should then read `MP5-C-0001`. A black screen with this card means the recovery boot slot is still occupied. Do not choose MCU.

If that update fails, delete `\C500_7\ePDKv100.img` from the card and run `Install-SpiRecovery.ps1` again. The backup on GitHub is the image that script writes.
