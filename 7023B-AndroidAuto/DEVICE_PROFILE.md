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

The software-version field `2021-01-01` and the build timestamp `2021.10.22 19:35:21` are different fields. Both are recorded as displayed. This profile does not collapse them into one date.

## Password codes that have not been entered

These appear in forum posts and seller manuals for *other* head units. They are not confirmed on this radio, and this project is not using the password screen as a brute-force port.

6699, 1983, 8888, 5678, 6556, 0000, 7890, 3711, 1111.

`8800` is printed as a factory password in a HiEHA 7023B seller manual. On this unit it produced no menu. `1617` is mentioned for a boot-logo screen on a different CAR-KIT software string. On this unit the logo screen opens with `1234`.

## Not yet verified on this unit

| Item | Working hypothesis | Why it is still a hypothesis |
|---|---|---|
| SoC | Allwinner F1C200S, ARM926EJ-S, ARMv5TE | Same board family is documented with that chip. This board has not been photographed or read by FEL. |
| Mainboard | ZCD7106-C200S-MAIN, some V2.x | A 4PDA report tying `ZCD7106-6925C-V2.0` to `ZCD7106-C200S-MAIN-V2.2` (2022-04-02) was supplied in the project brief. The forum page did not load during this session, so the silkscreen is unverified. |
| SPI flash | 64 Mbit (8,388,608 bytes), a 25Q64-class part | Repair dumps of related boards use W25Q64, EN25QH64, 25QH64, UC25HQ64, or cFeon QH64. This unit's chip has not been read. |
| RAM | 64 MB DDR inside an F1C200S | True for F1C200S silicon. An F1C100S has 32 MB. The chip mark is unread. |
| Operating system | Proprietary Melis / lightweight MP5 firmware, not Android | Repair threads describe this family that way. This image has not been dumped. |
| Front USB role | USB host, VBUS sourced by the radio | The socket is USB-A. USB-A has no ID pin. The same family uses that socket for USB sticks and for phone mirroring, which requires the radio to be the host. The PCB strap and the VBUS switch have not been traced. |
| microSD boot path | May be Allwinner SDC0 on pins PF0–PF5 | The F1C100S BootROM boots SDC0 first. The front slot may instead be a media-only controller. |
| P-Link | Phone screen mirroring, not Android Auto | The 4PDA thread header for this family calls P-Link "mirror screen" and points at a hi-link phone app. The protocol on this unit has not been captured. |
| Panel timing and touch controller | Unknown | Related 7-inch panels in dumps include several different flex names. The Lctech F1C200S board used by the open-source receiver is 480×272 with a GT911. This radio is 7 inches. |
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
