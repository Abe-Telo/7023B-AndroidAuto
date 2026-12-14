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
| CPU | ARM926EJ-S, about 408 MHz, no FPU | Believed F1C200S. Chip mark unread. |
| RAM | 64 MB | Believed 64 MB if the chip is F1C200S. Unread. |
| Display | DRM/KMS, project docs cite 800×480; the Lctech board tree is 480×272 | 7-inch panel, timing unread. These two public figures already disagree with each other, so neither is this panel's timing. |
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
| Boot device | SD card image | Front slot may or may not be the bootable SDC0. SPI must stay untouched until a backup exists. |

## Practical conclusion

The software path that can produce genuine Android Auto on this silicon is a Linux build in the LEHU family, started from the SD card, with the original SPI firmware left in place. The work inside that path is a board port: panel timing, touch, USB host kept on the front socket, audio routing, and the MCU serial protocol.

That port does not start by writing `sdcard.img` to a card and inserting it. The first external-boot experiment is the 8 KB FEL stub, and only after the card's disk identity is approved. If the slot cannot boot, the remaining Android Auto options that keep the dashboard radio are limited to whatever is already inside the existing MP5 image. Nothing found so far shows an Android Auto implementation in this software string.
