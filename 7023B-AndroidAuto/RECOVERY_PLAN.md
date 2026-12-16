# Recovery plan

The way back now exists. [SPI_RECOVERY.md](SPI_RECOVERY.md) is the procedure that restored this radio on 16 Dec 2026, and [backups/spi-original.bin](backups/spi-original.bin) is the image it writes. Use that document to put the chip back. This file keeps the earlier limits: FEL, a programmer, and the MCU choice.

## Current recovery position

The committed backup is 8388608 bytes, SHA-256 `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`. JEDEC `0x0017701C` is one 8 MB part, and the factory script has one chip select, so the two reads that produced this hash are two reads of that chip. The earlier hash `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is the incomplete file. FEL has not been entered.

A diagnostic card that only ran a SRAM program is still recovered by removing the card and restarting. That is not the recovery for a chip that was erased. A black screen after an interrupted update is the SPI recovery in `SPI_RECOVERY.md`. Do not open FW Update to write `spi-original.bin`. That file is not an update package.

Removing the head unit to hang a programmer on the SPI chip is the fallback after the SD experiment, not the next step. A March 2026 repair of a related board used a CH341A in 3.3 V mode and NeoProgrammer to read a 25QH64. That worked as a read. The same thread also shows that writing someone else's file did not restore a working radio. A programmer is a way to read and to restore a **known-good image of this unit**. It is not a reason to try a donor file.

## If the FEL SD stub is used later

| Observation | Meaning | Action |
|---|---|---|
| Home screen returns with the card inserted | BootROM did not boot the card | Remove the card. The existing firmware is running. Do not format the card if the radio asks. |
| Home screen stays away, buttons dark or idle | BootROM may have taken the card | Remove the card, press the reset pinhole, cycle ignition. The SPI image was not written by `fel-sdboot.sunxi`. |
| Home screen stays away after the card is out | Something other than the stub ran, or the unit lost power state | Stop. Do not install an update. Do not write SPI. Recover from ignition and reset only. Opening the unit comes after that fails. |

`fel-sdboot.sunxi` has no SPI write code. A vendor update file does. The card used for this test must contain the stub and must not contain an update package.

## If FEL USB becomes visible later

Windows can list VID `1F3A` PID `EFE8` with the inbox PnP stack. That observation does not need a new driver.

Talking to the device with `sunxi-fel` needs WinUSB (Zadig is the usual installer). Installing that driver is a separate approval. Until then the tool is not run.

Command order after approval, and after the SoC support in the installed `sunxi-fel` is checked:

1. `sunxi-fel version` — protocol and SoC ID. Stop if the ID is not a suniv / F1C100S / F1C200S part the tool knows.
2. `sunxi-fel sid` — chip unique id, read-only.
3. `sunxi-fel spiflash-info` — confirm JEDEC `1C 70 17` and the 8 MB size already read by RAW03.
4. `sunxi-fel spiflash-read` of the full reported size, twice, to two new files.
5. SHA-256 both files. Keep them only if the hashes match.

`version`, memory `read` of SRAM, and `sid` do not erase flash. `spiflash-read` is a read. `spiflash-write` is not in this sequence.

DRAM is not readable until a DRAM init payload has run. The first identification commands do not need DRAM. A full-flash read uses the SPI controller, not a dump of DRAM.

FEL on this ROM is full speed. A multi-megabyte read will be slow. Slow is acceptable. A second tool writing the chip at the same time is not.

## What stays closed

No donor image, no remont-aud dump, and no MCU update. The front slot is already SDC0. A Linux port that only lives on the SD card is a different experiment. The only image this recovery programs is `backups/spi-original.bin`.

## MCU

The MCU update choice in the menu is out of bounds. V129.49 stays. A mismatched MCU image on this family drops the tuner, the steering-wheel keys, or the power-up path, and the MP5 backup does not contain that image.

## Vehicle

Physical tests happen with the vehicle parked, in Park, with the brake applied as the car requires. The reset pinhole is the recovery control on the face. It is not a firmware tool.
