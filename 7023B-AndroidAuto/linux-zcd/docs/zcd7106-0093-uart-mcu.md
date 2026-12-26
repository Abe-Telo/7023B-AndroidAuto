# 0093 UART, MCU, and Bluetooth decode

Offline read of factory firmware and saved UART captures, 2026-12-25. No UART bytes were transmitted. MCU `0x83`/`0x84` stay unsent.

## Factory protocol

`55 AA | length | command | payload | checksum`.

Recovered host frames that stay unsent:

- mute candidate `0x83`: `55 AA 01 83 00 7C`
- unmute candidate `0x84`: `55 AA 01 84 00 7B`
- Bluetooth name `0x95` `CAR-KIT`: `55 AA 07 95 43 41 52 2D 4B 49 54 79`

Desktop mute helper `0xD8FC` sends `0x83` when the caller argument is 0. Otherwise it delays 10 ticks, checks mute flags, and sends `0x84`. That is the recovered factory mute/unmute UART path. Cabin behavior is not established.

## Saved Linux captures

Linux UART2 has never shown a `55 AA` frame.

| Capture | Bytes | `55 AA` | Repeating family |
|---|---|---|---|
| 0081 UART2 | 7956 | 0 | `e3 66` |
| 0083 UART2 | 2792 | 0 | `e3 24` |
| 0092 MCU | 91 | 0 | `e3 24` |
| 0092 Bluetooth connect | 637 | 0 | `e3 24` |
| 0092 Bluetooth play | 475 | 0 | `e3 24` |
| 0092 Bluetooth search | 639 | 0 | `e3 24` |
| 0092 Bluetooth pause | 474 | 0 | `e3 24` |
| 0092 Bluetooth disconnect | 524 | 0 | `e3 24` |
| 0093 Bluetooth connect | 706 | 0 | `e3 24` |
| 0093 Bluetooth play | 253 | 0 | `e3 24` |
| 0093 Bluetooth search | 279 | 0 | `e3 24` |
| 0093 Bluetooth pause | 199 | 0 | `e3 24` |
| 0093 Bluetooth disconnect | 202 | 0 | `e3 24` |

Common 0092 four-byte units include `e32426fe`, `e324a6ff`, and `e324a6fe`. Invert and XOR `0x55`/`0xAA` of the 0092 MCU capture still produce 0 `55 AA`. 0093 UART2 captures remain 0 `55 AA` and 0 `e3 66`.

`zcd-mcu-parse` now counts `e324` as well as `e366` and `55AA`.

## Bluetooth audio activation

Factory desktop and `app_root` select AuxDevice source `0x50` for the Bluetooth region. That I2C source byte is recovered. The UART command that starts Bluetooth audio, and any Bluetooth volume UART command, remain unrecovered. 0093 does not send guessed Bluetooth UART bytes.

## Offline amp, standby, and mute scan

2026-12-25 scan of extracted factory firmware found no `antenna`, `amplifier`, `amp_en`, `pa_ctrl`, or `pa_gpio` string. `app_root` standby strings are `standby\app_standby.c`. `epos` standby strings are the SoC `d:\standby.bin` / `HID\POWER` path. Desktop `0x83`/`0x84` remain the only recovered mute/unmute UART candidates. Cabin behavior is not established. A5 amplifier activation stays an open investigation. Do not drive unknown pins. A3 KEY function stays unverified until its wiring is confirmed.

## 0093 car tests

MCU and Bluetooth stay listen-only. After capture, 0093 parses the new files and logs the recovered unsent frames. It does not transmit.

The 0093 return ran Bluetooth listen and did not start the MCU test. UART2 captures are published in `linux-zcd/logs/0093-return/`. No `55 AA` frame appeared. MCU `0x83`/`0x84` stayed unsent.
