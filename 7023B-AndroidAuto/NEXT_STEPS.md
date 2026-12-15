# Next steps

## Where things stand

The front USB-A port on the radio stays unplugged from the computer. The cable question is unchanged in `RESEARCH.md`.

The front microSD slot is BootROM SDC0. RAW01 and RAW02 ran from SRAM and wrote raw sectors. RAW03 read ARM926 MIDR `0x41069265` and SPI JEDEC `1C 70 17` (8 MB), then entered DRAM and did not return.

SPI-A.BIN SHA-256 `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is the factory read. It contains the ZCD7106 FEX. The file stays out of git. DRAM in that FEX is 168 MHz, DDR, 16-bit, cas field 4 (flags; timing CAS 2; constant `0xA7CEC942`). LCD 800×480 in the same file is data for later software. Boot0 does not program LCD or LED pins. LEDs PD20, PD21, and PE4 are mux 0 inputs.

DRM01 stopped at the DDR/SDR type scan. DRM02 moved DDLYR from `0x00090900` to `0x00090901`, and bit 0 stayed set on all 8 pipes. DRM03 completed the factory clock switch (CPU 408 MHz, AHB 204 MHz, APB 102 MHz, peripheral 816 MHz). SD writes survived, the timer counted, and DDLYR bit 0 was still stuck.

Genuine Android Auto is still not a hidden checkbox in the menus that were tested. LEHU (formerly FastCarPlay) is the open-source receiver that speaks Android Auto on this class of CPU. It still has to match this board's panel, touch, audio switch, and MCU. SRAM boot is already shown. DRAM training is not finished.

## Do this next

The next factory step the DRAM series skipped is the codec sequence at `0x1E74`. That address is the place the series stopped. It is not approval to program SPI, the LCD, or the LED pins.

Leave the SPI image out of git. Leave JSON snapshots that can contain device serial numbers on the PC that captured them.

## Explicitly later

- FEL USB observation, only with a separate VBUS decision. The front USB-A stays unplugged until that decision names a cable.
- `sunxi-fel version` and `sid`, only after `1F3A:EFE8` is actually visible and a WinUSB install has been approved.
- A second SPI read, for a matching pair. JEDEC `1C 70 17` and the 8 MB size are already known from RAW03. One hashed read is not that pair.
- A board port of LEHU, only from SD, only after DRAM training returns and the panel path is known. LCD 800×480 in the FEX is later-software data.
- Opening the dash, only if the flash still has to be read by a programmer. The front slot can already boot.

## Will not be done on the evidence so far

- Flashing any 7012B, 7018B, or 7023B file because the model number is close.
- MCU update.
- Writing `f1c200s-linux` `sdcard.img` into this radio.
- Publishing SPI-A or the factory FEX body.
- More password guesses without a specific code and a specific menu to look for.
