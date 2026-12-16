# Compatibility

Genuine Android Auto here means the head unit implements the Android Open Accessory Protocol and decodes the phone's H.264 stream. Screen mirroring, P-Link, and a phone app that draws a map are a different feature.

## Paths

| Path | Fits this radio? | Why |
|---|---|---|
| Install Android, an APK, or ZLink on the existing firmware | No | F1C200S-class parts in this family run a small MP5 firmware. They do not have an Android BSP, and 64 MB is not an Android memory budget. |
| Use the existing P-Link icon | No, for this goal | The family documentation describes P-Link as mirror screen via a phone app (hi-link / minicap). This unit has that icon. It is the feature the project is trying to move past. |
| Follow a seller manual that shows an Auto Play icon | No | This home screen has P-Link, not Auto Play. Password 8800 from one such manual did nothing visible. |
| Flash a nearby 7012B/7018B/7023B dump because the model number matches | No | The same faceplate has shipped on more than one mainboard. A 2026 repair report on a later ZCD7106 board ended at a black screen after the wrong SD update. |
| LEHU / FastCarPlay on the F1C200S | Plausible only after a board port | Those projects speak wired Android Auto on an F1C200S with hardware H.264 decode, 64 MB RAM, and no FPU. They were validated on a development board, not on a ZCD7106. |
| `f1c200s-linux` `sdcard.img` as a drop-in card | No | That image is built for a Lctech Pi: 480×272 panel, GT911 touch, Type-C OTG. This radio is a 7-inch automotive board with an MCU beside the SoC. |
| Wireless Android Auto | Unlikely on the current board | LEHU's wireless mode needs a Wi-Fi access point. No Wi-Fi chip has been identified. Bluetooth CAR-KIT is not that access point. |
| Wired Android Auto, phone plugged into the front USB-A | The protocol direction matches | The head unit is the USB host and the phone is the device. That is how the front port already works. The missing piece is software that speaks AOAP, plus a display, touch, and audio path under that software. |
| CarPlay | Blocked by missing hardware | LEHU's CarPlay path needs an MFi coprocessor. None is known on this board. |
| External Android Auto screen or dongle as the user interface | Possible, and it replaces the radio's UI | It does not use this SoC as the receiver. It stays a fallback if SD boot cannot see the panel. |

## LEHU requirements against this unit

| Requirement | Development board LEHU uses | This 7023B |
|---|---|---|
| CPU | ARM926EJ-S, about 408 MHz, no FPU | MIDR `0x41069265`. DRM03 ran the factory clocks, CPU 408 MHz. F1C100S and F1C200S share this core. The package mark is unread. |
| RAM | 64 MB | DRM04 measured 64 MB, DDR, column 10, row 13, 0 mismatches. Factory timing: 168 MHz, DDR, 16-bit, cas field 4 (flags; timing CAS 2; constant `0xA7CEC942`). |
| Display | DRM/KMS, project docs cite 800×480; the Lctech board tree is 480×272 | This panel locked at PLL `0x81002C03`, divider 8, vertical `0x042A0021`. The glass does not yet follow the framebuffer. LEDs PD20, PD21, and PE4 stay undriven. |
| Video | cedrus H.264, V4L2 request API | The F1C200S video engine can do this. The board's LCD pins have to match the driver. |
| Touch | evdev | Controller unknown. May be the SoC's resistive touch block. |
| USB | Host mode for the phone | Front USB-A is already used as a host. VBUS is supplied by the radio. That matches wired AOAP and conflicts with plugging the port into a PC. |
| Audio | ALSA `hw:0,0`, fixed-point Opus/AAC | Codec is on the SoC. The amplifier and the tuner/MP5 switch are likely outside it, often via TM2313 plus the MCU. Unproven. |
| Microphone | Capture back to the phone | A front microphone exists. The electrical path is unverified. |
| Bluetooth | BlueZ, for wireless bootstrap | A module that advertises CAR-KIT exists. It may be a UART module the SoC cannot replace with BlueZ without a driver and pinout. |
| Wi-Fi | hostapd | No radio identified. |
| MCU | Not part of the dev board | V129.49 is present and owns radio, keys, and power. Custom Linux does not speak it yet. |
| Steering wheel | Not part of the dev board | The Wheel icon shows the unit has a key path today. That path is the MCU. |
| FM radio | Not part of LEHU | Would stay with the original firmware, or needs the MCU protocol. |
| Reverse camera | LEHU lists a composite input | The F1C200S has CVBS in. This harness and the trigger wire are unverified. |
| Boot device | SD card image | Front slot is SDC0. SRAM boot, DRAM init, and raw writes are already shown. Both SPI copies match. The image is `backups/spi-original.bin`. On 16 Dec 2026 that image was written back; see `SPI_RECOVERY.md`. |

## Practical conclusion

The software path that can produce genuine Android Auto on this silicon is a Linux build in the LEHU family, started from the SD card, with the original SPI firmware left in place. The work inside that path is a board port: panel timing, touch, USB host kept on the front socket, audio routing, and the MCU serial protocol.

SRAM boot on the front slot is already shown. DRM04 finished DRAM init: 64 MB, DDR, memory check matched. The panel clock is locked at PLL `0x81002C03`, divider 8, vertical `0x042A0021`. The glass still does not show that framebuffer. DRM16 set the FIFO underflow bit after an engine restart. DRM20 through DRM22 smeared a correct frame while the FIFO bit stayed clear. DRM25 showed a clean white field and then underflowed, with pictures 2–4 stuck at `0x91370000`. DRM28 armed the panel after memory training and the underflow flag stayed set. Writing `sdcard.img` is still the wrong card. With the diagnostic card removed, the SPI firmware is what runs. Nothing found so far shows an Android Auto implementation in this software string.
