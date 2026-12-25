# ZCD7106 0095 hardware diagnostic

Installed 2026-12-25 after Abe approved the 0095 diagnostic revision with the final UART, failure-reporting, and audio-classification corrections. 0095 later booted on the radio and saved results. UART2 at 460800 captured factory `55 AA` frames. CAMERA preview captured frames. Abe has not marked SEEN or NOT SEEN. Cabin not newly tested.

## Installed 0093 boot path

Read-only FAT hash of the previous installed script was `85ED527370D4BA1B6E785DC769C9B16BF9681A4DACD4AB7C60B4A788C82D9E15`. That script defined:

```
setenv f1c_bt_reset 'gpio clear PE4; sleep 0.1; gpio input PE4'
```

The 0093 RAM boot path executed `run f1c_bt_reset`. The same script also ran `f1c_dram_sync` on every boot, which can rewrite the SPL DRAM header.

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
- Camera preview stops if `VIDIOC_S_INPUT` fails, times out by elapsed monotonic time, and uses the negotiated row stride. Preview failure is recorded as diagnostic FAIL.
- Host camera tests run the same TVD discovery path.
- UART listen compares UART0 and UART2 at 115200 and 460800 for 10 seconds each, verifies termios, uses monotonic timestamps, and reports receive-error deltas. Capture failure is recorded as diagnostic FAIL.
- CONTROLS reports clockwise, counterclockwise, touch, and panel-key events separately.
- AUDIO records the 0093 cabin FAIL, plays no sound, and classifies cabin audio as UNKNOWN / not newly tested.
- Graphical menu, RAM-first boot, safe SD removal, touchscreen reboot, and the verified 12 MHz SD configuration stay in place.

## Installed hashes

- Initramfs `F602C18A2ECDF8A4202AA542CE144D193843FE501837BC585CA724322C6C2F6C`
- Boot script `73CDAB37FEC575E4C60DC4212E0DE6AC739349594B00AF79279BEF136C7236AE`
- Init `5D2251FC09A83DE2A90057F7DC15DB0D41647C17FD2219B08CAA689B38AB7F90`
- Installed p2 `1157C1028BAD61D6B6F98604BD7EB827285BF98ED4D7F7EA79805DD9256E9C01`
- Return p3 `73051DB3FD608741C72AE43A6BD252EEFB371805C594AAE247488DE0CE53C36F`
- Predeploy `PREDEPLOY_0095_OK`
- Live verify `VERIFY_0095_LIVE_OK`

Earlier undeployed 0095 hashes `F2E3DCBB…` / `3A4858ED…` are superseded. SPI and MCU were not written. The combined physical procedure is in `NEXT_HARDWARE_TEST.md`.
