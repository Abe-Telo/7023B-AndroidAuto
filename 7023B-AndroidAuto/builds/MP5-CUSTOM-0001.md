# MP5-CUSTOM-0001

Visible version string: `MP5-C-0001`.
Build name: `MP5-CUSTOM-0001`.

The two version fields in the SPI image are 10 bytes. `MP5-CUSTOM-0001` is 14 bytes. Writing it would shift the product string that follows. The screen string is the 10-byte form.

## Change

Two replacements of ASCII `2021-01-01` with `MP5-C-0001`:

- `app_config.fex` key `soft_ver`, the value after `string:`
- The product-info block immediately before `ZCD-7089`

16 bytes differ. Boot0, boot1, eGON checksums, MINFS headers, and every other byte stay as in the original. The patch is `patches/mp5-custom-0001.json`, produced by `tools/mp5-image.ps1 -Command custom0001`.

No USB, Bluetooth, menu, or boot path is changed.

## What this image is not

It is not an `ePDKv100.img` update package. The stock updater looks for `g:\C500_7\ePDKv100.img` and `f:\C500_7\ePDKv100.img`. This file is not named that, and it is not written to the radio.

Boot0 loads boot1 from the internal SPI NOR (`read from spinor`, destination `0x80400000`). A copy of this file on the SD card does not become the running system. The BootROM only loads the small `eGON.BT0` at card offset 8192 into SRAM. The rest of an 8 MiB image does not fit in that SRAM, and this boot0 does not read the rest from the card.

## Test on the PC

```
powershell -NoProfile -ExecutionPolicy Bypass -File tools\mp5-image.ps1 -Command selftest
```

Expect `selftest ok`, original SHA-256 still `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`, and the new image differing in 16 bytes.

## Rollback

Do not program the chip. The radio still runs the untouched SPI image. Removing the SD card and pressing the reset pinhole returns to that image if a card boot program had taken the screen. This build does not replace that boot program.

## Update package

`tools/New-UpdateImage.ps1` wraps this image in the container `update.mod` asks for: magic `IMAGEWTY`, header version `0x300`, one item with maintype `12345678` and subtype `FULLIMG_00000000`. The payload starts at file offset 2048. `builds/ePDKv100.img` is that package. It is not in git.

Choosing MP5 in FW Update writes this image to the SPI NOR. MCU is a separate menu choice and is not in the package.

## Next hardware step

Do not insert the card expecting this image to run, and do not start FW Update.

The card's first partition starts at 1 MiB, so the 8 MiB image cannot be placed at BootROM offset 8192 without overwriting that partition. The file `E:\MP5-CUSTOM-0001\MP5-CUSTOM-0001.bin` is a copy for the PC. The radio will not open it as firmware.

A later SD loader has to reuse this boot0's DRAM setup, then read the image from the card into DRAM and jump to `0x80400000`, without issuing a SPI program command. That loader is not on the card.
