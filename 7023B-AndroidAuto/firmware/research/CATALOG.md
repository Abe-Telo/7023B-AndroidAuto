# Firmware catalogue

No research binary has been downloaded. Forum file hosts asked for an account, and a dump from a different board is not a sample of this radio.

## How a future file will be labeled

| Label | Evidence the classifier looks for |
|---|---|
| Complete SPI dump | Length 8,388,608 bytes for a 64 Mbit part, or another exact power-of-two NOR size. Chip ID still has to match a read from this board. |
| SPI dump plus trailer | Exact NOR size plus a few kilobytes. Programmers sometimes append an OTP or buffer tail. |
| MP5 update package | Much smaller than the chip, or a ZIP/RAR whose members are not an 8 MB image. The 764 KB remont-aud object dated 2021.10.16 fits this bucket until it is opened. |
| MCU update | A small image intended for the V129.x controller. Size and header are unknown until one is inspected. Never written by this project. |
| BootROM stub | `eGON.BT0` in the first 64 bytes and a file of tens of kilobytes or less. `sdcard/fel-sdboot.sunxi` is this kind of file. |
| Resource archive | ZIP, RAR, or gzip with UI assets and no full flash image. |
| Compressed or encrypted container | High entropy, no `eGON` header, no obvious archive magic. |

## Strings the classifier searches

Android Auto, AndroidAuto, CarPlay, Auto Play, D-Play, P-Link, A-Link, MirrorLink, USB, OTG, FEL, Debug, UART, Factory, Engineer, Password, License, 1234, plus the platform tokens ZCD7106, F1C200, eGON, Melis, and minicap.

ASCII, UTF-16LE, and UTF-16BE are scanned. Offsets go into the report. The report states that a hit is not a working feature.

## Rejected as an install candidate without further identity

- Any image whose platform string is not `ZCD7106-6925C-V2.0`.
- The 2021.10.16 `ZCD7106-6925-V2.0` package.
- The 7010B SD update that bricked a later ZCD7106 board.
- `mbt28/f1c200s-linux` `sdcard.img`, which is built for a 480×272 Lctech board.
- MCU images of any V129 build, including V129.49 builds from other dates.
