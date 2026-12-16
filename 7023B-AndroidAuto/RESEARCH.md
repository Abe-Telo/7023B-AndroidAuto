# Research

This file separates chip facts, board-family reports, and choices for this radio. A forum dump is evidence about the unit it was read from. It becomes evidence about this radio only when the platform string, MCU string, panel, and flash chip match.

## USB connection decision

The front USB-A port stays disconnected from the PC.

The Allwinner F1C200S has one USB 2.0 OTG controller. It can be a host or a device, not both at once. The radio's front socket is a USB-A receptacle. A USB-A plug has four pins: VBUS, D−, D+, and ground. It has no OTG ID pin, so a cable cannot change the role the board wired in.

Normal use of this socket is host mode:

- USB sticks appear in Explorer, Music, Movie, and Photo on this family of players.
- P-Link / mirror-screen instructions connect the phone to the radio with an ordinary phone cable. The phone is the USB device. The radio is the host and supplies VBUS.

A PC USB-A port is also a host and also supplies 5 V. An ordinary USB-A male-to-male cable ties those two 5 V rails together. That is the connection this project will not use.

Cutting VBUS removes the 5 V fight and still leaves two hosts on D+ and D− while the MP5 firmware is running. Windows will not see a device during normal operation, startup, or P-Link, because those states keep the controller in host mode. P-Link expects a phone on the other end of the cable.

FEL mode is the BootROM state that does switch this same controller to device mode. The USB identity is vendor `1F3A`, product `EFE8`. Getting there requires the BootROM, not a cable. Whether the board stops driving 5 V onto the USB-A shell when the controller becomes a device depends on a VBUS switch that has not been traced. Until that switch is known, a FEL session is also not a reason to plug the port into the PC.

U-Boot's sunxi page notes that some TV boxes wire USB0 to a USB-A socket and use a non-standard A-to-A cable in FEL. That note is about boards whose VBUS is not hard-driven during FEL. This head unit's VBUS circuit is unmeasured, so that note is not a procedure for this radio.

Absence of a `1F3A:EFE8` device on the PC says nothing about whether the chip can enter FEL. The port was not connected.

Sources: F1C200S user manual (USB OTG, single controller, boot from SPI and SD); [U-Boot sunxi board page](https://docs.u-boot.org/en/latest/board/allwinner/sunxi.html); [sunxi-tools FEL description](https://github.com/linux-sunxi/sunxi-tools/blob/master/README.FEL.md).

## BootROM

The F1C100S and F1C200S share the suniv boot ROM. Public write-ups of that ROM, checked against the V3s boot description because the F1C100S manual omits the sequence, agree on this order:

1. MicroSD or eMMC on SDC0, pins PF0–PF5. The ROM reads 8 KB in (sector 16) and looks for a valid `eGON.BT0` image. The boot read is 1-bit SD at a low clock. CMD, CLK, and D0 are enough for the ROM.
2. SPI0 NOR, then SPI0 NAND, on PC0–PC3.
3. FEL over USB if nothing bootable was found. FEL on this chip enumerates at full speed, 12 Mbps.

There is no documented strap that reorders this. A valid SD card at sector 16 is tried before the internal SPI flash. A card the ROM accepts runs instead of the radio firmware. A card the ROM rejects is ignored, and the SPI firmware starts as usual.

The ROM enters FEL when SDC0 and SPI0 have no valid image, or when later code jumps back into the FEL entry. Shorting SPI chip-select or clock to ground is a bench method that hides the flash from the ROM. That requires the board out of the dash and is not part of the current plan.

Sources: [WhyCan F1C100s boot order](https://whycan.com/t_1746.html); [F1C100S BootROM notes](https://www.cnblogs.com/yanye0xcc/p/16341719.html); [WhyCan, SD card is highest priority](https://whycan.com/t_6089.html).

## fel-sdboot

`sunxi-tools` ships `bin/fel-sdboot.sunxi`, described as an "ARM native sdcard bootloader forcing the device into FEL mode." A WhyCan user tested that file on an F1C100S and reported that it enters FEL. The same ROM family covers the F1C200S.

The copy in `sdcard/fel-sdboot.sunxi` was taken from sunxi-tools master while that branch tip was `60191637fffdfac08cdf5dbe5523afe63af7002d` (2026-12-10). The file itself is the identity that matters:

| Property | Value |
|---|---|
| Size | 8192 bytes |
| SHA-256 | `2ccec08a026840571f3804671ba72afae840db27112a43f2b1f122075bc808bc` |
| Header | `eGON.BT0` at offset 4 |
| Printable strings | `eGON.BT0` only |

`scripts/classify_firmware.py` labels it an Allwinner BROM boot stub. It is not an MP5 update package and it contains no flash-programming strings. The BootROM loads it into SRAM and runs it. The stub's job is to return into FEL. It does not write SPI.

The front slot is SDC0. RAW01 and RAW02 proved that by booting from SRAM and writing raw sectors. With the card removed and the unit restarted, the SPI firmware runs again, provided the card was a diagnostic image and not a vendor update. A wrong disk on the PC remains the hazard for any later card write. The command is not scripted here.

Vendor SD updates are a different thing. An Elektroda report (March 2026) describes a 7023B on `ZCD7106-C200S-MAIN V2.2G` that went dark after a 7010B update installed from SD. That update wrote internal flash. This project will not put an update package on a card.

## P-Link and the seller "Android Auto" manuals

The 4PDA thread for the 70xxB family (topic 896283) lists, in its header, a hi-link phone application "for launching P-Link (also known as mirror screen)." That is screen mirroring.

A forum-monitor thread on the 7023B describes Mirror Link the same way: an Android phone with USB debugging enabled, and firmware that contains `minicap` blobs for the phone ABIs. Binwalk output posted there shows gzip members named `minicap`, `minicap.so`, and `lib_*_cap.so`. Those are remote-display helpers. They are not the Android Auto protocol.

A HiEHA 7023B seller manual uses different icons:

- Auto Play: "iOS uses CarPlay, Android uses Android Auto," over a USB cable.
- A-Link: project the phone display.
- Factory password printed as 8800.

This unit's home screen has P-Link and does not have Auto Play. Password 8800 closed the dialog and showed no factory page. The manual is a different software build. Its update steps are not safe to follow here.

Bluetooth on this unit is hands-free and media audio under the name CAR-KIT, PIN 0000. That stack is not Android Auto wireless.

## Firmware files that are public but not downloaded

Repair sites require an account before the file transfer starts. Those files were not fetched.

| Source | What the listing says | Why it stays unused |
|---|---|---|
| [remont-aud 7012B / ZCD7106-C200S](https://remont-aud.net/dump/car_audio/2din_no_name/noname_2din_7012b_shassi_main_board_zcd7106_c200s/352-1-0-139244) | Software `ZCD7106-6925-V2.0`, date 2021.10.16, chip cFeon QH64A, archive about 764 KB | Different platform string (`6925` vs `6925C`). Build day is 2021.10.16; this unit says 2021.10.22. The archive is far smaller than an 8 MB SPI image, so it is an update package or a partial file, not a full dump. |
| [4PDA topic 896283](https://4pda.to/forum/index.php?showtopic=896283) | Several `ZCD7106-C200S-MAIN` dumps, V1.5 through V2.0, multi-megabyte archives | Board revision and panel are not this unit's confirmed identity. The V2.0 archive dated 2021.07.29 is earlier than this build. |
| [Elektroda, bricked 7023B](https://www.elektroda.com/rtvforum/topic4169346.html) | `ZCD7106-C200S-MAIN V2.2G` (2024-10-25), F1C200S, 25QH64DHIQ, buttons `ZCD-RF701-KEY_v2.0` | Later board. The owner had no original read. Foreign dumps booted to a black screen or button-only light. Useful as a warning, not as a donor image. |
| [Elektroda topic 3911444](https://www.elektroda.com/rtvforum/topic3911444.html) | CAR-KIT units, MCU V129.18 and V129.49, strings `zcd-7106-6925-apk` and `ZCD7106-6925-V2.0` | Same marketing name and, in one post, MCU V129.49. The software string still lacks the `C`, and the build date in that post is 2022.02.27. |

A full SPI dump of a 64 Mbit part is 8,388,608 bytes, or that size plus a short programmer trailer. Archives of roughly 6–14 MB on remont-aud are compressed full reads. A 764 KB archive is not one of those.

When a file is obtained legally it goes through `scripts/classify_firmware.py` before anyone discusses installing it. The classifier records SHA-256, size, entropy, `eGON` / ZIP / gzip / RAR magic, and keyword offsets. Keyword offsets are search hits.

## Android Auto on this class of CPU

The F1C200S cannot run Android, ZLink as an Android APK, or a Play Store head-unit image. Community repair notes say this directly: the chip is an ARM9 with a hardware video decoder and a small memory map, and the player firmware is Melis or a similarly small system. Navigation units in the wider 70xxG range sometimes carry a second board for Android or Windows CE. This unit's menu and platform string do not show that second system.

What *has* been built for the F1C200S is a Linux receiver that speaks Android Auto itself:

- [mbt28/lehu](https://github.com/mbt28/lehu) is the current project. It is a Rust head unit. Wired and wireless Android Auto are listed features. Video is H.264 decoded in hardware (cedrus, V4L2 stateless). Audio is fixed-point because the ARM926EJ-S has no FPU. The stated minimum is the F1C200S: one core at 408 MHz nominal, 64 MB DDR, 800×480 in their requirement table.
- [mbt28/FastCarPlay](https://github.com/mbt28/FastCarPlay) is the retired C++ version. Its README says the same chip, native AOAP Android Auto, no interposer dongle, and wired Android Auto video, touch, music, and voice working on the F1C200S.
- [mbt28/f1c200s-linux](https://github.com/mbt28/f1c200s-linux) is the Buildroot and mainline-Linux image for a **Lctech Pi F1C200S**, 480×272 LCD, GT911 touch in the board patches. `scripts/build.sh` produces `sdcard.img`. The USB OTG port on that board is forced to host mode. The README also says VBUS on that socket is tied to board Vin. That image is for the development board. It is not an image for the ZCD7106.

CarPlay in LEHU needs an Apple MFi coprocessor on I2C. Nothing on this radio's known chip list is an MFi part. Wired Android Auto does not need MFi. Wireless Android Auto in that project needs BlueZ plus a Wi-Fi access point. This radio has a Bluetooth module and no identified Wi-Fi radio, so the plausible protocol is wired AOAP: the head unit is USB host, the phone is the USB device. That is the direction the front USB-A port already uses.

OpenAuto and aasdk target desktop machines and Raspberry Pi class boards. They are the protocol ancestors of several receivers. They are not a build that fits in 64 MB of ARMv5 memory without the kind of reduction LEHU already did.

## What would still be missing after Linux boots

The front slot is SDC0. RAW01 and RAW02 already ran from SRAM. DRM04 initialized DRAM and the memory check matched at 64 MB. Linux has not booted. The clock that held a steady picture is PLL `0x81002C03`, divider 8, vertical `0x042A0021`. Later images put the right pixels in DRAM, and the glass smeared them or set the FIFO underflow flag. Android Auto on this dashboard also needs:

- A panel path that shows the framebuffer. The measured timing is 800×480 at 33.75 MHz. The Lctech image's 480×272 timing is a different board. LEDs PD20, PD21, and PE4 stay undriven.
- The touch controller. The F1C200S has a resistive touch interface. Many cheap 7-inch units use it. Some use a capacitive controller on I2C. Untested.
- Audio leaving the SoC codec and reaching the amplifier. Related boards use a TM2313 and a TDA7388 or YD7388. The MCU often owns source switching between the tuner and the SoC. A Linux image that plays to the codec can still be silent in the car.
- The MCU link for power, ignition, steering-wheel keys, illumination, and the reverse-camera trigger. Replacing the SPI firmware without that protocol drops those functions even if video works.
- The FM tuner, which is on the MCU side of that link.
- Reverse video, usually a CVBS input. The F1C200S has a CVBS input. The connector and the switching GPIO are board-specific.

The SD-boot path is attractive because the original SPI firmware remains the software that runs when the card is out. That is the recovery property worth keeping. It is not, by itself, Android Auto.

## Hidden software features

No engineering menu has been found. The confirmed password behavior is in `DEVICE_PROFILE.md`. Further four-digit guesses are not a useful test: Factory Default is a reset, and unrelated factory passwords from other builds have already failed visibly.

Feature flags for Android Auto, if they exist, would be in the MP5 image. They are not something the settings UI exposes. The SPI image is `backups/spi-original.bin`. The factory FEX in it is ZCD7106. An extracted FEX file stays out of git. A string in that file is not a feature.
