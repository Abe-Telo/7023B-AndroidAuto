# PE2 and the factory display path

Independent review of Codex `9579c6f`, 2026-12-26. Factory software behavior below is verified from the extracted firmware, SPI backup and saved logs. Electrical roles remain hypotheses. Do not configure or drive PE2. Do not transmit MCU commands.

## Verified display GPIO use

The factory MINFS image at SPI byte 316432 matches `ramdisk.iso` SHA-256 `9bb4e5e8e810363b761f35230c089446088046966d4b20cb7f9c0758f5b3b678`. Expanding that image yields 12 drivers and two modules. Among those 14 names, only `display.drv` contains an aligned literal for `0xF1C20800` or `0x01C20800`, at `0xE03019A8`. That scan cannot exclude computed addresses, system calls, indirect calls or external circuitry.

`display.drv` helpers at `0x18B4`, `0x1D28` and `0x1FB0` program or read a GPIO. Every recovered aligned branch to those helpers uses an immediate bank and pin:

| Call | Helper | Port | Pin |
|---|---|---|---|
| `0x1A18` | `0x18B4` high | PE | 12 |
| `0x1DE8`–`0x1EB4` except PD12 | `0x1D28` low | PD | 1–11 and 13–19 |
| `0x1F38` | `0x1D28` low | PE | 12 |

No recovered direct call uses PE2. `0x1DEC` is PD2, not PE2. Many other `mov r1,#2` immediates exist in `display.drv` and are not PE2 GPIO arguments. The third helper reads a pin. No direct branch to it was recovered.

Factory configuration names `lcd_bl` as PA4 mux 2, `lcd_pwm` as PE12 mux 4, `led_b` as PE4 mux 0, `reverse_det` and `back_input_io` as PE11 mux 0, and `CSI0_PCK` as PE2 mux 2. PE2 and PE12 are distinct pins. The factory script does not declare PE2 as a power-state output.

## Standby branches and LCD slots

`app_root` drives PE2 low at `0x93A58` before testing settings field `+0x11C` at `0x93A6C`. A nonzero field at `0x93A74` bypasses desktop slot `0x54`. Restore drives PE2 high at `0x93CF0` before the later `+0x11C` test at `0x93D30`. A nonzero field at `0x93D38` bypasses slots `0x40` and `0x50`.

Desktop slots resolve to `0x8E20`, `0x924C` and `0x92FC`. Each of those helpers opens `b:\DISP\DISPLAY`. This is a static branch distinction. The setting on the radio was not measured. PE2 transitions occur before these conditional LCD branches, which makes ordinary LCD backlight control less likely. It does not prove that the LCD path never runs after a PE2 change, and it does not identify the PE2 load.

## Source cache

Desktop slot `0x5E0` resolves to `0x8280` and reads cached record 10 byte 2. Slot `0x600` resolves to `0x8408`, accepts `0x41`/`0x42`/`0x43`/`0x49`/`0x50`, uses AuxDevice ioctl 4, and stores the source at record byte 2 after a zero return. The `0x43` restore guard therefore reads cached software state. It does not sample electrical routing or amplifier state. Init requests source `0x43` during shutdown at `0x9C84` before the PE2 low transition. A software shutdown interlock is plausible. It is not a proven electrical interlock.

## Historical Linux GPIO records

The selected primary logs from 0081-ext, 0089, 0091, both 0092 returns, 0093 and 0095 contain 12 `PE_CFG0` records with PE2 mux 7 and 229 `PE_DAT` records with bit 2 clear. No examined record shows PE2 configured as a high GPIO output. Those records can repeat, can be live-or-saved, and are not simultaneous electrical measurements or proof of voltage.

A wider card-read inventory of saved `*.log` files found 58 `PE_CFG0` records, all mux 7, and 2944 `PE_DAT` records, all bit 2 clear. That wider set includes repeated copies of earlier boots. It still does not identify the load.

## Electrical hypotheses

No extracted string names PE2 as amplifier enable, amplifier mute, a shared peripheral rail, or harness A5. A5 is the harness label "Power Antenna/amplifier Turn On" and does not name a SoC pin. MCU firmware was not available, so independent MCU control of A5 remains unresolved. PE2 could control an internal amplifier standby or enable, an amplifier mute, A5 through a transistor, shared peripheral power, or another board-level function. Those remain hypotheses.

## 0096 snapshot timing

The previous offline 0096 package `8653B787...` started the player asynchronously and immediately requested the during-playback snapshot. That race is repaired in the current offline package. During-playback classification now requires a live player, ALSA `RUNNING` state and an advancing hardware pointer. Process existence or a delay alone is not treated as confirmed playback.

Run:

```
python3 -B tools/audio/audit_display_gpio.py EXTRACTED_DIR SPI_BACKUP
python3 -B tools/audio/test_display_gpio.py
```
