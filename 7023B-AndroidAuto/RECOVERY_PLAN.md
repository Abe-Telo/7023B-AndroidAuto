# Recovery plan

Internal firmware stays as it is until a backup and a way back both exist.

## Current recovery position

There is no original dump of this radio. FEL has not been entered. The SPI chip has not been identified in circuit. The only recovery action that is known to be safe is: leave the flash alone.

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
3. `sunxi-fel spiflash-info` — JEDEC id and capacity. This replaces the assumption that the chip is 8 MB.
4. `sunxi-fel spiflash-read` of the full reported size, twice, to two new files.
5. SHA-256 both files. Keep them only if the hashes match.

`version`, memory `read` of SRAM, and `sid` do not erase flash. `spiflash-read` is a read. `spiflash-write` is not in this sequence.

DRAM is not readable until a DRAM init payload has run. The first identification commands do not need DRAM. A full-flash read uses the SPI controller, not a dump of DRAM.

FEL on this ROM is full speed. A multi-megabyte read will be slow. Slow is acceptable. A second tool writing the chip at the same time is not.

## If nothing can read the flash

No SPI write, no MCU update, and no "compatible" MP5 package. The SD slot can still be tested with the stub because failure leaves SPI in place. A Linux port that only lives on the SD card has the same property. An image that programs SPI does not, and it waits until the two matching reads exist.

## MCU

The MCU update choice in the menu is out of bounds. V129.49 stays. A mismatched MCU image on this family drops the tuner, the steering-wheel keys, or the power-up path, and the MP5 backup does not contain that image.

## Vehicle

Physical tests happen with the vehicle parked, in Park, with the brake applied as the car requires. The reset pinhole is the recovery control on the face. It is not a firmware tool.
