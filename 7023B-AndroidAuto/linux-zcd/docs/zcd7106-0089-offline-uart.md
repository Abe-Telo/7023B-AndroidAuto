# Offline UART, Bluetooth, audio, and controls scan

Read-only, 2026-12-23 after the 0089 install. No UART bytes were transmitted. No SPI, MCU, or SD write happened in this scan.

## Plugin caller

The extracted images still do not name the `startx` site that plugins `uart.drv` and `uart_com.drv`.

| File | `uart_com.drv` | `uart.drv` | `UART_COM` | `key_ic` |
|---|---|---|---|---|
| `orange.mod` sections | none | none | none | none |
| `update.mod` | none | none | none | none |
| `init.axf` | none | none | `UART_COM_CMD_GET_SYS_STATE_P` | none |
| `app_root.axf` | none | none | `b:\USER\UART_COM` | `b:\input\key_ic` |
| `desktop.mod` | none | none | `b:\USER\UART_COM` | `key_ic_para` |
| `epos.img` | none | none | none | none |
| `startup.esh` | none | none | none | none |
| `key_ic.drv` | none | none | none | packed `ePDK.mod` |

`app_root` opens `b:\USER\UART_COM` and `b:\input\key_ic`. `desktop.mod` opens `b:\USER\UART_COM` for Bluetooth. `key_ic.drv` has no readable `UART_COM` string. The factory UART index and baud remain UNKNOWN.

## What stays closed

- Listen-only UART remains in force.
- Host `0x83` and `0x84` stay unsent.
- Bluetooth host commands stay unsent until Abe names the exact bytes and those bytes are technically verified.
- Cabin sound stays UNKNOWN. Do not replay 0082 or 0084. Do not raise volume.
- Front buttons and the second knob stay MCU-side until a new capture names them. Do not repeat the 0081 pin watches.

0089 keeps the listen-only Bluetooth and MCU screens, the observe-only audio screen, and the physical-controls screen.
