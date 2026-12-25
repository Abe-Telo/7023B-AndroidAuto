# ZCD7106 0095 hardware diagnostic

Offline combined revision after the independent review of published source `f0e0f7e`. Not deployed. The card still holds 0093.

## Installed 0093 boot path

Read-only FAT hash of the installed script is `85ED527370D4BA1B6E785DC769C9B16BF9681A4DACD4AB7C60B4A788C82D9E15`. That script defines:

```
setenv f1c_bt_reset 'gpio clear PE4; sleep 0.1; gpio input PE4'
```

The 0093 RAM boot path executes `run f1c_bt_reset`. The same script also runs `f1c_dram_sync` on every boot, which can rewrite the SPL DRAM header.

This PE4 operation is inherited from the Lctech Pi ESP32 enable sequence. It is not assumed to be the cause of the audio or MCU failure.

## Factory pin comparison

Decoded from SPI backup `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Factory `gpio_para` is absent.

| Pin | Factory key | Factory assignment | Inherited Linux assumption |
|---|---|---|---|
| PE4 | `led_b` | GPIO mux 0, pull-up, data 1 | ESP32 Bluetooth EN reset |
| PE5 | touch `int` | GPIO mux 0, pull-up, data 1 | Wi-Fi C3 reset |
| PD20 | `led_r` | GPIO mux 0 | unused LED |
| PD21 | `led_g` | GPIO mux 0 | unused LED |
| PA2 | touch `reset` | GPIO mux 0 | unused |
| PE0/PE1 | `uart0_rx`/`uart0_tx` | mux 5 | UART0, `ttyS1` |
| PE7/PE8 | `uart_para2` TX/RX | mux 3 | UART2, `ttyS2` |
| PE12 | `lcd_pwm` | mux 4 | backlight PWM |
| PE9/PE10 | `DIRECT_KNOB_*` | GPIO input | second knob, never moved |
| PE11 | `reverse_det` / `back_input_io` | GPIO input | reverse, stayed 0 |

The 12 MHz diagnostic DTB model is still `Lctech Pi F1C200s`. UART0 and UART2 pinmux match the factory script. `spi1` is disabled, so PE7/PE8 stay UART2. DTB GPIO consumers are the PF4/PF5 knob and the unused PE9/PE10 knob. No DTB consumer claims PE4 or PE5. Codec, UART, MMC, USB, and TVD resets are SoC bus resets. The fixed 3.3 V regulator has no GPIO enable. Chosen console is `serial0:115200n8`, which aliases the disabled UART1; diagnostic bootargs use `console=ttyS0,115200 console=tty0`.

0093 Linux recorded `PE_CFG0=0x37707755` and `PE_DAT=0x00001000`. PE4 mux is 0 after boot. PE4 data reads 0. Factory `led_b` data is 1. 0080, which showed a camera picture, also recorded `PE_DAT=0x00001000`.

## 0095 diagnostic changes

- Diagnostic boot skips the inherited PE4 pulse.
- Diagnostic boot skips the inherited DRAM header rewrite.
- Camera preview stops if `VIDIOC_S_INPUT` fails, times out by elapsed monotonic time, and uses the negotiated row stride.
- Host camera tests run the same TVD discovery path.
- UART listen compares UART0 and UART2 at 115200 and 460800, verifies termios, uses monotonic timestamps, and reports receive-error deltas.
- CONTROLS reports clockwise, counterclockwise, touch, and panel-key events separately.
- AUDIO still records the 0093 cabin FAIL and does not repeat factory startup or tone.

## Hashes

- Initramfs `309BA13B6B52703149BC816211AB2EED6614EAD31DA444BDE1485442E7E9D905`
- Boot script `AAA4CE8ADDEFCEF0C0A5C299617E72AA280699067BDC03BCD26DB18AD93D62D7`
- Init `5D2251FC09A83DE2A90057F7DC15DB0D41647C17FD2219B08CAA689B38AB7F90`
- Predeploy `PREDEPLOY_0095_OK`

Do not write the SD card, SPI, or MCU until Abe approves this named build.
