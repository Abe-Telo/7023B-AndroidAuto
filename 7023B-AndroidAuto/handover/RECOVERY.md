# Recovery instructions

Keep the original SPI firmware and MCU V129.49 recoverable. Custom software boots from the front microSD slot.

## If the radio will not boot custom software

1. Power the radio off.
2. Remove the microSD card.
3. Power the radio on. BootROM then tries SPI. Factory firmware should return.

This is the normal recovery for a diagnostic card. It does not rewrite SPI.

## SPI backup

| Item | Value |
|---|---|
| File | `spi-original.bin` |
| Size | 8388608 bytes |
| SHA-256 | `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` |
| Chip | JEDEC `1C 70 17`, 8 MB |

The published procedure is `7023B-AndroidAuto/SPI_RECOVERY.md` in the GitHub repository. Use that procedure only for a named recovery Abe approves. Do not write SPI for development.

The factory FEX body stays out of ordinary git commits. `main` already contains the backup that was published for recovery.

## MCU

No MCU V129.49 dump exists. FW Update MCU is a UART file server for `hsn_6905.bfu`. It does not read MCU flash back. Do not run FW Update MCU. Do not install a forum MCU file.

## SD recovery DTBs

FAT holds 4 MHz, 1 MHz, and 400 kHz recovery DTBs. The live 0093 boot uses the 12 MHz p2 DTB. Production source keeps the verified 4 MHz limit.

## What not to do

- Do not write Disk 0.
- Do not join the front USB-A port to the PC.
- Do not flash a vendor SD update package.
- Do not restore a nearby 7012B, 7018B, or 7023B dump onto this unit.
