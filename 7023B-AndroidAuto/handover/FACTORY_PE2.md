# Factory PE2 and standby requests

Independent review of Codex `47c3244`, 2026-12-26. Factory software behavior below is verified from the extracted firmware and saved logs. Electrical roles are hypotheses only. Do not configure or drive PE2. Do not transmit MCU commands.

## Verified factory software behavior

Hashes: `init.axf.sec0.dec` `f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536`, `app_root.axf.sec0.dec` `8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b`, `desktop.mod.sec0.dec` `9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce`, SPI backup `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`.

| Path | Call | PE2 mux / pull / latch | Nearby software |
|---|---|---|---|
| init startup | `0x4B0` calls `0x6AC` | 1 / 1 / high | precedes slot `0x620` request `0x82` at `0x50C` |
| app_root standby | `0x93A58` calls `0x418B8` | 1 / 2 / low | follows slot `0x628` request 0; precedes request `0x9A` at `0x93A94` and source `0x49` |
| app_root restore | `0x93CF0` calls `0x4196C` | 1 / 1 / high | follows request `0x99` at `0x93CDC` |
| init shutdown | inline `0x9D1C`–`0x9D50` | 1 / 2 / low | follows slot `0x628` request 0 and source `0x43`; precedes request `0x9A` then `0x98` |

Each GPIO helper has one recovered caller. Startup at `0x464` branches to `0x4A8` even if opening `app_config` fails. Both paths reach the GPIO call. The application uses virtual PIO base `0xF1C20800`. Port 5 resolves to `PE_CFG0` bits 10:8, `PE_PULL0` bits 5:4 and `PE_DAT` bit 2. Shutdown loads the PE bank address `0xF1C20890` directly.

Desktop slot `0x620` is the `UART_COM` ioctl 2 wrapper at `0xD00C`. Slot `0x628` is the Boolean audio helper at `0xD8FC`, which selects host `0x83` or `0x84`. Those mute commands are separate from `0x82`, `0x98`, `0x99` and `0x9A`. A wrapper return does not prove UART delivery or an electrical effect.

Slot `0x5E0` returns record 10 byte 2. Slot `0x600` is the source switch at `0x8408`. It accepts `0x41`, `0x42`, `0x43`, `0x49` and `0x50`, uses AuxDevice ioctl 4, and stores the source at record byte 2. At `0x93CC4` the getter is compared with `0x43`. Equality branches to `0x93E34` and skips both the `0x99` request and the PE2 high transition. Init shutdown selects source `0x43` at `0x9C84` before the low transition.

The factory script declares PE2 only as `csi0_para` `CSI0_PCK` mux 2. That declaration does not describe the hardcoded GPIO use. CSI activity is unverified. Reverse preview uses CVBS/TVD. The three local DTBs contain no PE2 string.

Saved 0093 `PE_CFG0=0x37707755` and 0095 `PE_CFG0=0x37777755`, both labeled live-or-saved. PE2 mux bits 10:8 are 7 in both values. Saved `PE_DAT=0x00001000` has bit 2 clear. That register read is not a voltage measurement. `PE_PULL0` was not logged on those boots.

## Separate host requests

| Command | Verified nearby factory use | Not the same as |
|---|---|---|
| `0x82` | init startup after PE2 high, payload 0, slot `0x620` | mute `0x83`/`0x84` |
| `0x98` | init shutdown after `0x9A`, payload 0, slot `0x620` | mute `0x83`/`0x84` |
| `0x99` | app_root restore before PE2 high, unless source is `0x43` | mute `0x83`/`0x84` |
| `0x9A` | app_root standby after PE2 low, and init shutdown after PE2 low | mute `0x83`/`0x84` |

Other immediate `0x82` sites exist in `app_root`. They are not all MCU sends. Desktop also stores `0x98`, `0x99` and `0x9A` on a receive path that starts from commands `0x90`–`0x94`. That receive path is separate from the host requests beside the PE2 transitions.

## Electrical hypotheses, not verified

No extracted string names PE2, amplifier, antenna or A5. The harness label A5 is "Power Antenna/amplifier Turn On" and does not name a SoC pin. PE2 could be amplifier enable, a board-power control, a display or LED control, or an unused CSI clock pin. Those remain hypotheses. Saved Linux mux 7 means those boots did not leave PE2 as a GPIO output. It does not identify the factory load.

The FM path near `0x309A0` selects source `0x42` and calls slot `0x628` without the same PE2 sequence. Cabin silence on Linux boots is not explained by the PE2 register snapshot alone.

Display GPIO separation is in `PE2_DISPLAY_EVIDENCE.md`. Factory `display.drv` direct calls use PE12 and PD pins. The recovered calls do not use PE2. That makes ordinary LCD backlight control less likely. It does not identify amplifier, A5 or shared-rail control.

## 0096 observe-only logging

0096 should log `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests, and decode PE2 mux, pull and data bit. The reads must not write those registers. Passive logging can show whether a Linux boot left PE2 at mux 7. It cannot identify the load, measure voltage, or replace a continuity check.

Run:

```
python3 -B tools/audio/audit_standby.py EXTRACTED_DIR SPI_BACKUP --log-0093 MENU_0093 --log-0095 MENU_0095
python3 -B tools/audio/audit_display_gpio.py EXTRACTED_DIR SPI_BACKUP
python3 -B tools/audio/test_standby.py
python3 -B tools/audio/test_display_gpio.py
```

The closed model checks instruction effects only. It cannot show which branches ran on a specific boot.
