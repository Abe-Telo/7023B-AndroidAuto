# UART_COM startup path

Read-only decode, 2026-12-22 evening ET. No UART bytes were transmitted. The live card still holds 0086.

## Module loading

1. Ramdisk `startup.esh` runs `update`, then `startx` beside `# Install modules`. The same text is in SPI at `0x53E9F`.
2. The factory ramdisk contains `drv/uart_com.drv`. It does not contain `uart.drv`.
3. `uart.drv` lives in the main SPI image at `drv\uart.drv`. SPI file-table names `uart.drv` at `0x24794`, `0x25300`, and `0x8FB50`, and `uart_com.drv` at `0x4DE38` and `0x6A880`.
4. No extracted caller contains the plugin path `\drv\uart.drv` or `\drv\uart_com.drv`. `epos.img.dec` names `uart_para` and does not name either driver. `init` plugins `audio.drv` and one touchpanel driver. The `startx` installer that loads these two UART drivers remains UNKNOWN.
5. Melis plugin uses `esDEV_Plugin`. Driver `MIoctrl` sees `DRV_CMD_PLUGIN` `0xFFFF0000`. `svc 0xE02` is `esDEV_DevReg`.

## uart.drv

`uart.drv` is the bus UART driver. Offline Unicorn emulation of the relocated image at `0xE2000000` recorded:

- `MInit` at file offset `0x4F4` maps UART MMIO `0x01C25000`.
- Plugin `MIoctrl` at `0x5D4` registers `BUS` `UART0`, `UART1`, and `UART2` in one loop. `pOpenArg` is the 20-byte port record.
- Device open reads `uart_paraN` / `uart_used`. Ports 0 and 2 open. Port 1 fails because `uart_para1` is absent and `uart_used` is 0.
- Device open does not program baud. Baud is ioctl cmd 0. A zero baud becomes 115200.
- ioctl cmd 0 then opens hardware: pin request for two pins, type 2 writes `MCR=0`, `FCR=0x47`, `IER=5`, and 8N1.
- Port address is `0x01C25000 + port<<10`. Emulation of port 2 wrote `0x01C25810`, `0x01C25808`, and `0x01C25804`.
- With an emulator UART clock of 24 MHz, 115200 wrote divisor `0x0D`. That clock value is an emulator input, not a recovered factory constant.
- `InsISR` reads port-table `+8`. After `MInit`, plugin, open, and baud ioctl, that slot was still 0. No store to that slot was found. The factory IRQ numbers remain UNKNOWN.

## uart_com.drv

`0xE2800F24` is module `MIoctrl`, not `MOpen`. Module table: `MInit 0xE2800E94`, `MOpen 0xE2800ECC`, `MClose 0xE2800F04`, `MIoctrl 0xE2800F24`.

Plugin path, confirmed by Unicorn:

- `r2` / plugin aux is the UART index. Port 0 opens `b:\BUS\UART0`, port 1 opens `UART1`, port 2 opens `UART2`.
- `r3` / plugin `p_arg` is baud. Baud 0 stores 115200 and ioctl cmd 0 passes 115200. Baud 460800 is passed through.
- `DevReg` registers `USER` `UART_COM` with `pOpenArg=0`.
- Setup `0xE2800D18` ioctl cmd 0, starts the receive thread, and does not send `55 AA`.
- ioctl 15 calls `0xE2800D90`, which reprograms UART ioctl cmd 3 with `0x70800` = 460800.

Userspace `fopen` of `b:\USER\UART_COM` does not pass the UART index or baud. Those values come from the unrecovered plugin caller.

## Still UNKNOWN

- The `startx` site that plugins `uart.drv` and `uart_com.drv`
- The factory UART index and baud argument passed at `uart_com` plugin time
- The factory UART IRQ numbers written into `uart.drv`
- A recovered startup `55 AA` command after `UART_COM` opens

Linux UART2 traffic is consistent with UART2. It is not a recovered plugin constant. The 0086 DTB and dmesg map Linux `ttyS2` to UART2 at MMIO `0x01C25800` and `ttyS1` to UART0 at MMIO `0x01C25000`. See `docs/zcd7106-0087-uart-map.md`.

Do not transmit unidentified commands.
