# Device profile

Confirmed facts come from the unit's own screens or from a measurement. Everything else stays in the assumption table until the hardware shows it.

## Confirmed on this unit

| Item | Value |
|---|---|
| Faceplate model | 7023B |
| Display | 7-inch touchscreen |
| Software version field | 2021-01-01 |
| Platform string | ZCD7106-6925C-V2.0 |
| MCU string | V129.49 |
| Firmware build timestamp | 2021.10.22 19:35:21 |
| Bluetooth name | CAR-KIT |
| Bluetooth PIN | 0000 |
| Update choices in the menu | MCU and MP5 |
| Front panel | USB-A, microSD, AUX, reset pinhole, power/mode, previous/next, volume knob, IR receiver, microphone |
| Home icons | Radio, Music, Movie, Photo, Explorer, Bluetooth, AUX, Setting, Wheel, P-Link |
| Settings entries | Output, Parking setting, Savescreen setting, Backlight, FW Update, Logo Setting, VCOM, Factory Default, Adjust, Product Info |
| Logo Setting password length | Exactly four digits |
| Password 1234 | Opens startup logo selection |
| Password 1617 | Closes the password screen. No menu appeared |
| Password 8800 | Closes the password screen. No menu appeared |
| Password 3368 | Closes the password screen. No menu appeared |
| Holding Product Info | No response |
| Factory Default | Asks for a factory reset. It is not an engineering menu |
| Front microSD | BootROM SDC0. RAW01 and RAW02 booted from SRAM and wrote raw sectors |
| CPU | ARM926, MIDR `0x41069265` (RAW03) |
| SPI NOR | JEDEC `1C 70 17` and `0x0017701C`, one 8 MB device. The image stays out of git |
| SPI pair | Both copies match. SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. The earlier hash `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is the incomplete file |
| Factory DRAM | 168 MHz, DDR, 16-bit, cas field 4. The field is flags. Timing CAS is 2. Constant `0xA7CEC942` |
| Measured DRAM | DRM04: SCTLR bit 0 cleared in 4 polls. Eight delay-line scans cleared. DDR, pipe 4, 64 MB, column 10, row 13, 0 mismatches |
| Factory clocks | CPU 408 MHz, AHB 204 MHz, APB 102 MHz, peripheral 816 MHz (DRM03, repeated after DRAM init). SD writes survived and the timer counted |
| Panel clock | PLL `0x81002C03` (270 MHz), read back `0x91002C03` with the lock bit. Divider 8. Vertical `0x042A0021` (533 lines). DRM10 held the color bars |
| LCD pins | Boot0 leaves them alone. From DRM04 the diagnostic muxes the LCD data pins and PE12 as the lamp. PD20, PD21, and PE4 stay undriven |
| Glass | A correct framebuffer smears or drops out. DRM16 set the FIFO underflow bit after an engine restart. DRM25 showed a clean white field, then pictures 2–4 stuck at scan word `0x91370000`. DRM28 armed the panel after DRAM training and the underflow flag stayed set |
| Second stage | DRM24 entered 2036 bytes before `stage_main`. DRM25 and DRM28 enter at `0x80000000` |

The software-version field `2021-01-01` and the build timestamp `2021.10.22 19:35:21` are different fields. Both are recorded as displayed. This profile does not collapse them into one date. The SPI hash identifies the completed pair. The file itself is not in this repository.

## Password codes that have not been entered

These appear in forum posts and seller manuals for *other* head units. They are not confirmed on this radio, and this project is not using the password screen as a brute-force port.

6699, 1983, 8888, 5678, 6556, 0000, 7890, 3711, 1111.

`8800` is printed as a factory password in a HiEHA 7023B seller manual. On this unit it produced no menu. `1617` is mentioned for a boot-logo screen on a different CAR-KIT software string. On this unit the logo screen opens with `1234`.

## Not yet verified on this unit

| Item | Working hypothesis | Why it is still a hypothesis |
|---|---|---|
| SoC package | Allwinner F1C200S | MIDR `0x41069265` is the ARM926 core. F1C100S and F1C200S share that core. DRM04 measured 64 MB, which is the F1C200S size. The package has not been photographed. |
| Mainboard | ZCD7106-C200S-MAIN, some V2.x | A 4PDA report tying `ZCD7106-6925C-V2.0` to `ZCD7106-C200S-MAIN-V2.2` (2022-04-02) was supplied in the project brief. The forum page did not load during this session, so the silkscreen is unverified. |
| Operating system | Proprietary Melis / lightweight MP5 firmware, not Android | The SPI image in `backups/spi-original.bin` contains the ZCD7106 factory FEX. An extracted FEX file stays out of git. Melis remains the family description. |
| Front USB role | USB host, VBUS sourced by the radio | The socket is USB-A. USB-A has no ID pin. The same family uses that socket for USB sticks and for phone mirroring, which requires the radio to be the host. The PCB strap and the VBUS switch have not been traced. |
| P-Link | Phone screen mirroring, not Android Auto | The 4PDA thread header for this family calls P-Link "mirror screen" and points at a hi-link phone app. The protocol on this unit has not been captured. |
| Touch controller | Resistive block or an external controller | The locked timing is 800×480, PLL `0x81002C03`, divider 8, vertical `0x042A0021`. The glass does not yet follow the framebuffer. The touch controller is still unread. The Lctech board used by the open-source receiver is 480×272 with a GT911. |
| Wi-Fi | Probably absent | Bluetooth name CAR-KIT does not imply Wi-Fi. No Wi-Fi chip has been identified. |
| MCU implementation | Separate from the F1C200S image | The menu updates MCU and MP5 as different choices. The MCU part number under V129.49 is unread. |

## What the menus are

FW Update switches between the labels MCU and MP5. It has not been used to install anything.

Factory Default is a reset confirmation. It is not a hidden engineering menu.

Logo Setting with `1234` changes the startup graphic. That is the only hidden screen confirmed so far.

## Identifiers that must stay distinct

- `7023B` is a faceplate / seller model used on more than one mainboard.
- `ZCD7106-6925C-V2.0` is this unit's platform string. The `C` is part of the string.
- `ZCD7106-6925-V2.0` without the `C` shows up on other dumps and is not treated as the same build.
- `ZCD7106-6925-HD-V20` with MCU V129.78 is a 2024 software line on a later V2.2d board.
- MCU `V129.49` is the small controller image. It is not the MP5 image.
