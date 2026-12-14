# Next steps

## Where things stand

The front USB-A port on the radio stays unplugged from the computer. It is a host port and it supplies 5 V. The computer's USB-A ports also supply 5 V. There is no approved cable for that pair.

The Windows script `scripts/Watch-UsbDevices.ps1` is the Phase 1 tool. It inventories PnP devices, records VID/PID, hardware IDs, compatible IDs, manufacturer, driver service, serial ports, and unknown devices, and it flags Allwinner FEL `1F3A:EFE8`. It does not install a driver or write a disk.

Genuine Android Auto is not a hidden checkbox in the menus that were tested. The open-source receiver that actually speaks Android Auto on an F1C200S is LEHU (formerly FastCarPlay). It does not match this board's panel, touch, audio switch, or MCU. The way to try it without replacing the radio's flash is an SD boot, and only after the slot is shown to be the BootROM device.

## Do this next

On the Windows PC, with the radio USB port left disconnected:

```powershell
cd 7023B-AndroidAuto
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Watch-UsbDevices.ps1 -Mode baseline
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Watch-UsbDevices.ps1 -Mode disks
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Watch-UsbDevices.ps1 -Mode watch -DurationSeconds 15
```

Copy `logs/summary-baseline-*.txt` back. Leave the JSON snapshots on that PC. They can contain device serial numbers.

## After the baseline

SD-01, 4:45 PM Eastern on 14 Dec 2026: `D:` is disk 1, `Realtek PCIE Card Reader`, 127865454592 bytes, exFAT, health Warning, about 12 GB already used. Disk 0 is the NVMe system disk. Writing still waits for a yes that names disk 1. The next action after that yes is a full read of the card into a backup file, then the 8192-byte stub at offset 8192.

## Explicitly later

- FEL USB observation, only after the SD behavior is known and only with a separate VBUS decision.
- `sunxi-fel version` and `sid`, only after `1F3A:EFE8` is actually visible and a WinUSB install has been approved.
- SPI read, twice, only after `spiflash-info` reports the size.
- A board port of LEHU, only from SD, only after the slot boots and the panel timing is known.
- Opening the dash, only if the SD slot cannot boot and the flash still has to be read.

## Will not be done on the evidence so far

- Flashing any 7012B, 7018B, or 7023B file because the model number is close.
- MCU update.
- Writing `f1c200s-linux` `sdcard.img` into this radio.
- More password guesses without a specific code and a specific menu to look for.
