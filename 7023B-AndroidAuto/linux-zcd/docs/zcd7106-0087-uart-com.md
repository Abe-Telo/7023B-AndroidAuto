# UART_COM startup path

Read-only decode, 2026-12-22 evening ET. No UART bytes were transmitted. The live card still holds 0086.

## Recovered path

1. Factory ramdisk contains `drv/uart_com.drv`. SPI also names `uart_com.drv`.
2. `uart_com` `MInit` at `0xE2800E94` zeros 0x420 bytes of driver state. It does not hardcode a UART port.
3. Device open is `MOpen` at `0xE2800F24`. `r2` is the port: 0 opens `b:\BUS\UART0`, 1 opens `b:\BUS\UART1`, 2 opens `b:\BUS\UART2`. `r3` is baud. If `r3` is 0, the driver stores 115200 from literal `0xE2800E20`.
4. After the UART device opens, setup at `0xE2800D18` programs that baud, starts the receive thread, and sets an opened flag. This setup path does not send a `55 AA` handshake.
5. The receive thread waits for `55` then `AA`.
6. Userspace Bluetooth helpers in `desktop.mod` open `b:\USER\UART_COM` with name and mode `r+` only. They do not pass a UART index or baud. Desktop `0xD00C` then uses ioctl 2. Desktop `0x8D24` uses ioctl 13. Desktop `0x8D64` uses ioctl 15, which reprints the stored baud and reprograms the UART.
7. `app_root` helper `0x9F4` opens `b:\USER\UART_COM` with mode `r+` and uses ioctl 16. Ioctl 16 builds host command `0xA8` with length 5. That command meaning stays UNKNOWN.
8. `init` `0x8f44` is the error text `UART_COM_CMD_GET_SYS_STATE_P failed`. `init` `0x8CAC` points at that error text. It is not a recovered `UART_COM` open. `init` has no `uart_com.drv` string.
9. `uart.drv` formats `uart_para%d`. SPI `sys_config` value base `0x607C` gives `uart_para0` used=1 port=0 type=2 and `uart_para2` used=1 port=2 type=2. There is no `uart_para1`.
10. Pinmux rechecked: UART0 PE0/PE1 mux 5 at SPI `0x9D78` and `0x9D90`. UART2 PE7/PE8 mux 3 at `0x9DB4` and `0x9DCC`.
11. Ramdisk `startup.esh` runs `update`, then `startx` beside the comment `# Install modules`. The same `startx` block is in SPI at `0x53E9F`. `init` names `touchpanel_res.drv`, `touchpanel_cap.drv`, `audio.drv`, and `tcon.drv`. It does not name `uart_com.drv` or `uart.drv`. `epos.img.dec` names `UART0`, `UART1`, and `UART2`. It does not name `UART_COM`. The `startx` installer symbol remains UNKNOWN.
12. Receive `0x12` can send host `0x0F` after a timing check. That send is not part of `MOpen`.

## Still UNKNOWN

- The actual factory UART index passed to `MOpen`
- Whether factory baud is 115200 because the caller passes 0, or because the caller passes 115200
- A recovered startup command after `UART_COM` opens
- The Melis kernel site that passes `r2` and `r3` into `MOpen`

Linux UART2 listen captures have traffic. Linux UART0 stayed almost silent. That is consistent with MCU traffic on UART2. It is not a recovered open constant.

Do not transmit unidentified commands.
