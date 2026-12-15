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
| SPI NOR | JEDEC `1C 70 17`, 8 MB (RAW03). The image stays out of git |
| SPI-A.BIN | SHA-256 `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84`. Contains the ZCD7106 factory FEX |
| Factory DRAM | 168 MHz, DDR, 16-bit, cas field 4. The field is flags. Timing CAS is 2. Constant `0xA7CEC942` |
| Factory clocks | CPU 408 MHz, AHB 204 MHz, APB 102 MHz, peripheral 816 MHz (DRM03). SD writes survived and the timer counted |
| LCD 800×480 | Factory data for later software. Boot0 does not program LCD or LED pins |
| LED pins | PD20, PD21, and PE4 are mux 0 inputs |
| DRAM training | RAW03 entered DRAM and did not return. DRM01 stopped at the DDR/SDR type scan. DRM02 moved DDLYR from `0x00090900` to `0x00090901`, and bit 0 stayed set on all 8 pipes. DRM03 left that bit stuck. Next skipped factory step: codec sequence at `0x1E74` |

The software-version field `2021-01-01` and the build timestamp `2021.10.22 19:35:21` are different fields. Both are recorded as displayed. This profile does not collapse them into one date. The SPI-A hash identifies the read. The file itself is not in this repository.

## Password codes that have not been entered

These appear in forum posts and seller manuals for *other* head units. They are not confirmed on this radio, and this project is not using the password screen as a brute-force port.

6699, 1983, 8888, 5678, 6556, 0000, 7890, 3711, 1111.

`8800` is printed as a factory password in a HiEHA 7023B seller manual. On this unit it produced no menu. `1617` is mentioned for a boot-logo screen on a different CAR-KIT software string. On this unit the logo screen opens with `1234`.

## Not yet verified on this unit

| Item | Working hypothesis | Why it is still a hypothesis |
|---|---|---|
| SoC package | Allwinner F1C200S | MIDR `0x41069265` is the ARM926 core. F1C100S and F1C200S share that core. The package has not been photographed, and DRAM training did not return a capacity. |
| Mainboard | ZCD7106-C200S-MAIN, some V2.x | A 4PDA report tying `ZCD7106-6925C-V2.0` to `ZCD7106-C200S-MAIN-V2.2` (2022-04-02) was supplied in the project brief. The forum page did not load during this session, so the silkscreen is unverified. |
| RAM capacity | 64 MB if the package is F1C200S, 32 MB if it is F1C100S | The factory FEX gives the DRAM timing above. Training did not return a size, and the chip mark is unread. |
| Operating system | Proprietary Melis / lightweight MP5 firmware, not Android | The SPI read contains the ZCD7106 factory FEX. The bytes stay out of git. Melis remains the family description. |
| Front USB role | USB host, VBUS sourced by the radio | The socket is USB-A. USB-A has no ID pin. The same family uses that socket for USB sticks and for phone mirroring, which requires the radio to be the host. The PCB strap and the VBUS switch have not been traced. |
| P-Link | Phone screen mirroring, not Android Auto | The 4PDA thread header for this family calls P-Link "mirror screen" and points at a hi-link phone app. The protocol on this unit has not been captured. |
| Live panel timing and touch controller | Factory FEX holds 800×480 for later software | Boot0 does not program the LCD pins. The Lctech board used by the open-source receiver is 480×272 with a GT911. The touch controller on this unit is still unread. |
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
