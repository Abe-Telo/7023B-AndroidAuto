# UART_COM startup path

Read-only decode, 2026-12-22 evening ET. No UART bytes were transmitted. The live card still holds 0086.

## Recovered path

1. Factory ramdisk contains `drv/uart_com.drv`. SPI also names `uart_com.drv`.
2. `uart_com` `MInit` at `0xE2800E94` zeros 0x420 bytes of driver state. It does not hardcode a UART port.
3. Device open is `MOpen` at `0xE2800F24`. `r2` is the port: 0 opens `b:\BUS\UART0`, 1 opens `b:\BUS\UART1`, 2 opens `b:\BUS\UART2`. `r3` is baud. If `r3` is 0, the driver stores 115200 from literal `0xE2800E20`.
4. After the UART device opens, setup at `0xE2800D18` programs that baud, starts the receive thread, and sets an opened flag. This setup path does not send a `55 AA` handshake.
5. The receive thread waits for `55` then `AA`.
6. Userspace Bluetooth helpers in `desktop.mod` open `b:\USER\UART_COM` with name and mode only. They do not pass a UART index or baud.
7. `app_root` and `init` also contain `UART_COM` strings. `init` `0x8f44` is the error text `UART_COM_CMD_GET_SYS_STATE_P failed`. That is a command name, not a recovered open constant.
8. `uart.drv` formats `uart_para%d`. SPI `sys_config` has `uart_para0` and `uart_para2`. There is no `uart_para1`.
9. Pinmux already recorded: UART0 PE0/PE1 mux 5. UART2 PE7/PE8 mux 3.

## Still UNKNOWN

- The actual factory UART index passed to `MOpen`
- Whether factory baud is 115200 because the caller passes 0, or because the caller passes 115200
- A recovered startup command after `UART_COM` opens

Linux UART2 listen captures have traffic. Linux UART0 stayed almost silent. That is consistent with MCU traffic on UART2. It is not a recovered open constant.

Do not transmit unidentified commands.
