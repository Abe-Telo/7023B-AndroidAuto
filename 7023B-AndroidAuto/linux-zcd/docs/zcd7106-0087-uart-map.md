# Linux UART map

Read-only verification, 2026-12-22 evening ET. No UART bytes were transmitted. The live card still holds 0086. 0086 skipped UART capture, so this pass used the 0086 device tree, 0086 dmesg, and saved 0081 pinmux.

## Device-tree aliases

The 0086 OSTree DTB hash is `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. Decompiled aliases:

| Alias | Node | Physical UART | Status |
|---|---|---|---|
| `serial0` | `/soc/serial@1c25400` | UART1 | disabled |
| `serial1` | `/soc/serial@1c25000` | UART0 | okay |
| `serial2` | `/soc/serial@1c25800` | UART2 | okay |

Linux 8250 names a port from its `serialN` alias. That makes `ttyS1` UART0 and `ttyS2` UART2. `ttyS0` is the UART1 console alias. UART1 is disabled because PA2 is the factory touch reset, so 0086 dmesg never registered `ttyS0`.

## Driver registration

0086 kernel messages:

- `1c25000.serial: ttyS1 at MMIO 0x1c25000 (irq = 118, base_baud = 6250000)`
- `1c25800.serial: ttyS2 at MMIO 0x1c25800 (irq = 119, base_baud = 6250000)`

Hardware IRQs are UART0=1 and UART2=3. Saved 0081 `/proc/interrupts` named `ttyS1` on IRQ 1 and `ttyS2` on IRQ 3. UART2 IRQ counts rose during the 0081 listen window. UART1 MMIO `0x01C25400` was absent.

## Clock, divisor, pinmux, errors

- UART0/1/2 clocks are CCU ids `0x26`, `0x27`, and `0x28`, which are `CLK_BUS_UART0/1/2` 38/39/40. Parent is APB. Gates are CCU `0x068` bits 20/21/22.
- Kernel `base_baud = 6250000` implies `uartclk = 100000000`.
- Expected 115200 divisor is 54 from `uartclk / (16 * baud)`.
- Live DLL/DLH stayed unread. Reading them would require a DLAB write.
- Saved 0081 `PE_CFG0=0x37707755` and `PE_CFG1=0x00047663` decode PE0/PE1 mux 5 and PE7/PE8 mux 3.
- Saved logs do not contain `/proc/tty/driver/serial`. Receive error counters are unread. The 0087 menu helper `zcd-uart-map` reads that file on a live boot.

## Factory loading and E3 66

`startup.esh` still runs `update` then `startx`. `orange.mod` contains no `uart.drv` or `uart_com.drv` string. `desktop.mod` opens `b:\USER\UART_COM`. `init` names `UART_COM_CMD_GET_SYS_STATE_P`. The plugin caller remains UNKNOWN.

The saved 0081 UART2 sample remains 7956 bytes, 0 `55 AA`, 819 `e3 66`. 0086 UART files remain empty because 0086 skipped capture. No new capture was taken.

Do not transmit unidentified commands.
