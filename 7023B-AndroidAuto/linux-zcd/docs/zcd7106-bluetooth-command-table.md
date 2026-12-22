# Factory Bluetooth command table

Read-only decode, 2026-12-22. No UART bytes were transmitted. Factory Bluetooth is the CAR-KIT module on `UART_COM`. It is not an ESP32 and not a Linux HCI controller.

Sources:

- `firmware/extracted/mod/desktop.mod.sec0.dec`, `dsk_bluetooth.c` string at `0x890c`
- `uart_com.drv`
- `MCU_REVERSE_ENGINEERING.md`

## Link

| Item | Value | Confidence |
|---|---|---|
| Userspace device | `b:\USER\UART_COM` | VERIFIED. `desktop.mod` `0x88f8` |
| Open failure string | `open bt file handle failed!` | VERIFIED. `0x8940` |
| Frame | `55 AA \| length \| command \| payload \| checksum` | VERIFIED from `uart_com.drv` |
| Checksum | two's complement of the sum from `length` through payload | VERIFIED from `uart_com.drv` |
| Default baud when open argument is 0 | 115200 | VERIFIED. `uart_com` literal `0xE2800E20` |
| UART index | UART0, UART1, or UART2 from `MOpen` port argument | PARTIAL. Userspace does not pass the index. Factory open constant unrecovered. |
| Pins | UART0 PE0/PE1; UART2 PE7/PE8 | VERIFIED as SoC pinmux. Which UART `UART_COM` opens is unrecovered. |
| Linux HCI | none | VERIFIED. 0081 observe saw no HCI device. |
| Name / PIN | CAR-KIT, PIN 0000 | VERIFIED. Product Info. Pairing command bytes unrecovered. |

## Receive path used by `dsk_bluetooth.c`

| Ioctl | Site | What the driver returns | Confidence |
|---|---|---|---|
| 8 | `0x873c` | source byte written by receive `0x14` | STRONG |
| 9 | `0x87b4` | mode byte written by receive `0x14` | VERIFIED |
| 10 | `0x8830` | 30-byte buffer filled by receive `0x15` | VERIFIED |
| 11 | `0x88ac` | second 30-byte buffer filled by receive `0x19` | VERIFIED |

Receive `0x14`: if mode is 3, the driver can send host `0x94`. Confidence STRONG. Meaning of mode 3 is not named.

Receive `0x1F`: driver string `CMD_BT_MAC_ADDR`. Confidence VERIFIED as a MAC report. Payload layout is six printed bytes.

## Host commands named in earlier `dsk_bluetooth.c` decode

These command bytes are present in the factory Bluetooth path. Exact payloads and meanings are not yet recovered from the send sites. Do not transmit them.

| Direction | Command | Payload | Frame | Source | Meaning | Confidence |
|---|---|---|---|---|---|---|
| host to MCU | `0x85` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG that the byte is used |
| host to MCU | `0x86` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x87` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x88` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x8A` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x8B` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x8C` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x8D` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x8F` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x90` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x91` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x92` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x93` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| host to MCU | `0x94` | unrecovered | not computed | `uart_com` receive `0x14` path | UNKNOWN | STRONG |
| host to MCU | `0x95` | unrecovered | not computed | `dsk_bluetooth.c` | UNKNOWN | STRONG |
| MCU to host | `0x14` | source, mode | n/a | `uart_com` `0xE280082C` | status/mode report | STRONG |
| MCU to host | `0x15` | up to 30 bytes | n/a | `uart_com` `0xE280089C` | status buffer | STRONG |
| MCU to host | `0x19` | up to 30 bytes | n/a | `uart_com` `0xE2800AD8` | second status buffer | STRONG |
| MCU to host | `0x1F` | 6 bytes | n/a | `uart_com` string `CMD_BT_MAC_ADDR` | MAC address | VERIFIED as named |

## Volume and mute

`dsk_volume.c` string `bt_volume` is at `0xc138`. Factory `app_config` has `bt_volume=25`. That is a stored setting. The UART command that applies Bluetooth volume is unrecovered.

Host `0x83` and `0x84` are volume mute/unmute candidates on the same `UART_COM` link. Behavior is not established. Do not transmit them.

## Still UNKNOWN

- Initialization sequence after `UART_COM` open
- Pairing, connect, and disconnect command payloads
- A2DP routing and playback control
- Hands-free call control
- AVRCP media controls
- Bluetooth volume and mute command bytes
- Factory UART index

A later decode pass is still required before any Bluetooth command can be approved for transmit.
