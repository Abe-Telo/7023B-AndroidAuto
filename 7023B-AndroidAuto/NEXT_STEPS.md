# Next steps

## Where things stand

The front USB-A port on the radio stays unplugged from the computer. The cable question is unchanged in `RESEARCH.md`.

The front microSD slot is BootROM SDC0. RAW01 and RAW02 ran from SRAM and wrote raw sectors. RAW03 read ARM926 MIDR `0x41069265` and SPI JEDEC `1C 70 17` (8 MB).

DRM04 initialized DRAM. SCTLR bit 0 cleared in 4 polls, all eight delay lines cleared, the type is DDR, the read pipe is 4, and the size is 64 MB with 0 mismatches. The factory clocks still read CPU 408 MHz, AHB 204 MHz, APB 102 MHz, and peripheral 816 MHz.

Both copies of the one 8 MiB SPI chip match. SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. JEDEC of that read is `0x0017701C`. That image is `backups/spi-original.bin`. The factory FEX body stays out of git. The earlier hash `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is the incomplete file. The 16 Dec 2026 restore is `SPI_RECOVERY.md`.

The panel clock that held a steady picture on DRM10 is video PLL `0x81002C03` (270 MHz, lock bit set on readback `0x91002C03`), divider 8, vertical timing `0x042A0021`. DRM16 set the TCON FIFO underflow bit after a display-engine restart, and the glass stayed blue and half white while memory held a black/white split. DRM20 through DRM22 scanned a correct frame with the underflow bit clear, and the glass showed bands or the old blue and white picture. DRM24 entered the second stage 2036 bytes before `stage_main`, so the pictures never started. DRM25 enters at `0x80000000`. Its picture 4 was a clean white field. The FIFO then underflowed, and pictures 2–4 logged the stuck scan word `0x91370000`. DRM28, read at 5:16 AM Eastern (America/New_York) on 16 Dec 2026, entered at `0x80000000`, showed a brief white and then a stable vertical split, and left the underflow flag set after the first clear sample.

Genuine Android Auto is still not a hidden checkbox in the menus that were tested. LEHU (formerly FastCarPlay) is the open-source receiver that speaks Android Auto on this class of CPU. It still has to match this board's panel, touch, audio switch, and MCU. SRAM boot and DRAM init are already shown. The scan does not yet show the framebuffer.

## Do this next

The open measurement is the path from a correct framebuffer to the glass. The clock is locked. The FIFO underflow flag sets once the panel is armed the way DRM28 armed it, and earlier images smeared a frame while that flag stayed clear. DRM28 is the image that ran. This note does not write the card, the SPI chip, or the MCU.

Leave the factory FEX body out of git. Leave JSON snapshots that can contain device serial numbers on the PC that captured them. The SPI backup stays at `backups/spi-original.bin`.

## Explicitly later

- FEL USB observation, only with a separate VBUS decision. The front USB-A stays unplugged until that decision names a cable.
- `sunxi-fel version` and `sid`, only after `1F3A:EFE8` is actually visible and a WinUSB install has been approved.
- A programmer read of the SPI chip. The SD read already produced two matching copies. A programmer is the fallback if that pair has to be checked again.
- Linux from SD is already running. 0074 brought up LEHU, touch, and both knob devices. Cabin audio, buttons, and a faster SD clock are still open. The notes are in [linux-zcd](linux-zcd/README.md).
- Opening the dash, only if the flash still has to be read by a programmer. The front slot can already boot.

## Will not be done on the evidence so far

- Flashing any 7012B, 7018B, or 7023B file because the model number is close.
- MCU update.
- Writing an unverified donor `sdcard.img`. The ZCD7106 Linux images in `linux-zcd` are the ones that have been booted on this radio.
- Publishing the factory FEX body. The SPI backup is already in `backups/spi-original.bin`.
- More password guesses without a specific code and a specific menu to look for.
