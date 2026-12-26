# UART and MCU communication investigation

Checked 2026-12-25 against factory firmware, saved Linux captures, the 0093 return logs, the 0095 return logs, and Abe's 4:09 PM ET observations. UART2 `ttyS2` at 460800 is the verified MCU receive configuration. No UART bytes were transmitted. MCU `0x83`/`0x84`/`0x0F` stay unsent.

## Factory protocol

FACTORY-CODE from `uart_com.drv`:

`55 AA | length | command | payload | checksum`

- Receiver waits for `55`, then `AA`.
- Checksum is the two's complement of the sum from `length` through the payload.
- Plugin `r2` selects UART0, UART1, or UART2. Plugin `r3` is baud. Baud 0 stores 115200.
- ioctl 15 reprograms baud to 460800.
- Setup starts the receive thread and does not send a `55 AA` handshake.
- Userspace opens `b:\USER\UART_COM` with name and mode only.

UNRESOLVED: the `startx` plugin caller.

0095 listen-only compare ran on the radio. UART2 `ttyS2` at 460800 captured 429 bytes and 33 factory `55 AA` frames, all checksum OK, command `0x12`, with 0 framing errors in that 10 second window. UART2 at 115200 still has 0 `55 AA`. UART0 `ttyS1` stayed silent at both bauds. Transmit stayed disabled. UART2 at 460800 is the verified receive configuration, including later Bluetooth and physical-control tests. The factory UART index for this path is UART2.

Receive `0x12` payloads on 0095 ran `07 E4 01 04 00 00 32 32` through `32 3B`, then `33 00`. Handler `0xE2800658` stores year `payload[0]<<8|payload[1]`, month, day, then hour/minute/second from `payload[5..7]`. That sequence is 2020-01-04 00:50:50 through 00:51:00. It is a periodic clock report, not a static version report. The same handler can send host `0x0F` payload 0 through `0xE2801564` if helper `0xE2800544` allows it, elapsed time since the last send is greater than 100, and retry count is below 5. Frame `55 AA 01 0F 00 F0`. MCU receive `0x0F` handler `0xE2800C38` is a keyed 6-byte check. 0095 MCU kept sending `0x12` with no host transmit, so clock reports are not blocked on host ACK. Whether other MCU functions require the `0x0F` exchange remains unproven.

2026-12-25 offline scan of the SPI backup, extracted tree, and `uart_com.drv`:

- FACTORY-CODE: unpacked `uart_com.drv` V5.17 contains `b:\BUS\UART0`, `b:\BUS\UART1`, and `b:\BUS\UART2`. Those names are the plugin port table. They are not a recovered default index.
- FACTORY-CODE: `startup.esh` runs `update` then `startx`. SPI `startx` is at `0x53E9F`.
- FACTORY-CODE: SPI names `uart_com.drv` at `0x4DE38` and `0x6A880`, `uart.drv` at `0x24794`, `0x25300`, and `0x8FB50`, and `key_ic.drv` at `0x4D88C`.
- Userspace `app_root`, `init`, and `desktop.mod` open `b:\USER\UART_COM`. They do not name the plugin path.
- No extracted caller named `\drv\uart_com.drv`. The plugin caller stays unrecovered.
- FACTORY-CODE: `epos.img` startup names `\drv\sdmmc.drv`, `\drv\spinor.drv`, `\drv\nand.drv`, `\drv\twi.drv`, `\drv\power.drv`, `\drv\spi.drv`, `\drv\rtc.drv`, `\drv\monitor.drv`, and `\drv\display.drv`. `init` names the touch-panel and audio drivers. None of those tables names `uart_com.drv`.
- FACTORY-CODE: the ramdisk `drv` directory contains `uart_com.drv`. `startx` is still the only install hook that can load it. The port index passed to `MIoctrl` stays unrecovered.

## Linux port map

PHYSICALLY VERIFIED on 0093:

| Linux name | UART | Pins | 0093 result |
|---|---|---|---|
| `ttyS1` | UART0 | PE0/PE1 mux 5 MATCH | search capture 2 bytes `00 00`. Other Bluetooth windows 0 bytes. |
| `ttyS2` | UART2 | PE7/PE8 mux 3 MATCH | repeating `e3 24` family, 0 `55 AA` |
| `ttyS0` | UART1 | disabled | not registered |

Listen helper opened the ports read-only. UART2 `tx` stayed 0. UART0 `ttyS1` recorded `tx=4 rx=2 brk=2` during the Bluetooth windows. Those four transmitted bytes are unexplained. They are not a recovered MCU command.

## Why UART2 shows E3 frames instead of 55 AA

PHYSICALLY VERIFIED on the 0093 Bluetooth listen:

| Window | UART2 rx | UART2 framing errors | Capture bytes | `55 AA` | `e3 24` |
|---|---|---|---|---|---|
| search | 283 | 153 | 279 | 0 | 43 |
| connect | 993 | 566 | 706 | 0 | 47 |
| play | 1250 | 737 | 253 | 0 | 35 |
| pause | 1452 | 861 | 199 | 0 | 32 |
| disconnect | 1654 | 964 | 202 | 0 | 36 |

About 58 percent of UART2 received bytes were counted as framing errors. Overrun and parity stayed 0. One break was counted.

That framing-error rate is a new fact. Earlier notes treated the saved streams as clean 115200 captures. A healthy 8N1 115200 link should not mark more than half of the received bytes as framing errors.

Possible causes, none proven:

1. **HYPOTHESIS:** Linux 115200 does not match the live MCU baud. Factory `uart_com` can switch to 460800. A 460800 sender sampled at 115200 produces framing errors and a repeating false pattern.
2. **HYPOTHESIS:** UART2 is carrying a different device protocol, and the `e3 24` / `e3 66` units are that protocol sampled at the wrong rate or the right rate.
3. **HYPOTHESIS:** factory `UART_COM` is UART0, and Linux UART0 stayed silent because Linux never ran the factory plugin. UART0 silence does not prove UART0 is unused on original firmware.
4. Invert and XOR `0x55`/`0xAA` still do not recover `55 AA`.

Search and pause captures are mostly 4-byte aligned `e3 24 | mode | trailer`. Connect and play captures also contain other bytes, including `f8 77 38 f6` on connect.

PHYSICALLY VERIFIED from the 0093 stamps:

- Search: after the first empty poll, UART2 delivered 4 bytes about every 0.301 s for most of the window. The last polls dropped to 0.100 s and 2 or 3 bytes.
- Pause: the same 4-byte, about 0.301 s cadence.
- Connect: the 0.100 s poll saw mixed 2-, 3-, and 4-byte reads, plus one 19-byte read.

That cadence is the arrival of the captured stream. It is not only the poll timer. A simple 8N1 resampler of the unsent mute frame `55 AA 01 83 00 7C` at 460800 sampled as 115200 did not produce `e3 24`. The same model at 230400, 57600, and the reverse rates also missed `e3 24`. Invert and XOR `0x55`/`0xAA` still do not recover a `55 AA` protocol. One accidental `55 AA` pair appeared after XOR `0x55` in the connect and play captures. That is not a recovered frame.

`e3 24` and `e3 66` do not establish button IDs. The 0093 framing-error rate was about 58 percent. The 0095 comparison established clean reception at 460800. The exact origin of the older four-byte patterns remains unresolved. Do not repeat the comparison.

## Recovered host commands that stay unsent

| Command | Frame | Meaning | Status |
|---|---|---|---|
| mute `0x83` | `55 AA 01 83 00 7C` | desktop `0xD8FC` when volume is 0, then `0xD00C` ioctl 2 | FACTORY-CODE, unsent |
| unmute `0x84` | `55 AA 01 84 00 7B` | desktop `0xD8FC` when volume is nonzero, then `0xD00C` ioctl 2 | FACTORY-CODE, unsent |
| startup ack `0x0F` | `55 AA 01 0F 00 F0` | `uart_com` `0x12` handler retry | FACTORY-CODE, unsent |
| host `0x82` | payload 0 | init startup after PE2 high, slot `0x620` | FACTORY-CODE, unsent |
| host `0x98` | payload 0 | init shutdown after `0x9A`, slot `0x620` | FACTORY-CODE, unsent |
| host `0x99` | payload 0 | app_root restore before PE2 high, unless source `0x43` | FACTORY-CODE, unsent |
| host `0x9A` | payload 0 | standby and shutdown after PE2 low | FACTORY-CODE, unsent |
| Bluetooth name `0x95` | `55 AA 07 95 43 41 52 2D 4B 49 54 79` | send `CAR-KIT` | FACTORY-CODE, unsent |
| keypad `0x8C` | one character | FACTORY-CODE | unsent |
| source-become-3 `0x94` | host reply | FACTORY-CODE | unsent |

Do not send guessed commands.

## Next listen-only work

0096 keeps a persistent MCU service on UART2 at 460800. Transmit stays gated. Do not send `0x83`, `0x84`, or `0x0F` until Abe approves the documented test. Do not enter firmware-update mode.

## 2026-12-25 independent MCU replay

0095 mcu-ttyS2-460800.bin SHA-256 8E022B16B09794FC838EBA990BADD4D38EB47140AD69EAA505701904AE950D60 matches the extracted return. Split menu.log at the last zero-byte start marker (230.004 s) to exclude the stopped attempt. The .stamp file confirms 33 reads of 13 bytes from 230.167 to 239.786 s. Mean read gap 300.594 ms, range 285 to 314 ms. These are host read times. All 33 frames valid 0x12, three or four reports per complete clock second. Bluetooth windows used 115200 and cannot exclude Bluetooth events at 460800.

## 2026-12-25 independent 0096 review

302fdc8 verifies configured baud and 8N1, flushes every raw read before dispatch, waits at shutdown and records raw byte and valid frame counters around MCU and Bluetooth windows. A simulated terminal retained all 429 bytes. Clock-only activity proves receipt only. No Bluetooth transaction or mute command was validated on hardware.

## 2026-12-26 repaired 0096 integration

The repaired service keeps SIGTERM shutdown, drains remaining UART bytes, and rejects truncated replay leftovers. The 0095 capture still has 33 valid clock reports. Bluetooth `0x14`/`0x15`/`0x19` decoding is implemented offline. No live Bluetooth transaction or mute command has been validated.

## 2026-12-26 offline audio and MCU findings

app_root 0x1249C uses source from 0x14 and consults mode for source 4. State 0xC9F50 controls alternate volume selection and the Boolean audio request at 0xB864. Mode 2 can depend on prior state and ioctl 10. See the state table in the 1c5a36f audit. No 0x14 observed in the final 0095 window. Stay listen-only.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.

## Independent offline follow-up to 0096 timing work

Codex branch codex/0096-aux-restore based on 9ff656a, in wt-codex-aux. Commit 1817df3 fixes stale AuxDevice state after mute or volume zero. The full four-channel mute left audio.auxinit=1 and master-only updates could not restore the speakers. Five mocked cases failed before. A temporary copy combining the fix with Cursor timing script (SHA-256 prefix FEFDBAD5) passed 19 diagnostic tests. Commit b5c0438 matches the factory balance/fade calculation across 961 positions. Only center matched before and the 0096 center plan stays identical. Nine audio unit tests and C protocol tests passed. Temporary ARM helper compiled. Neither finding explains first-play silence.

Correction from 9f27352. Direct MINFS uart_com.drv is V7.33. The earlier V5.17 ELF matches the separate uart_com.rar member by size and CRC. Prefer V7.33 for static research, runtime selection unconfirmed. The clock retry comparison is 20 in V7.33 versus 5 in V5.17. Receive 0x14 reports BT state and call state. Neither is amplifier confirmation. See wt-codex-aux/7023B-AndroidAuto/linux-zcd/docs/UART_COM_VARIANTS.md. No hardware test or image built by Codex. No card access, transmission, deployment or repeat request. PE2 and A5 wiring remains unresolved. No permission to drive either.

## 2026-12-26 independent Codex 9579c6f review

Codex commits `47c3244` and `9579c6f` were reviewed against the extracted factory firmware, SPI backup, Linux source and saved hardware logs. Factory `display.drv` direct GPIO calls use PE12 and PD1–PD11 / PD13–PD19. No recovered direct call uses PE2. Factory config names PA4 as `lcd_bl`, PE12 as `lcd_pwm`, PE4 as `led_b` and PE11 as reverse detection. PE2 remains a factory GPIO output in the startup, standby, restore and shutdown sequences. Calling it a power-state output overstates the evidence. Desktop slots `0x40`, `0x50` and `0x54` open `b:\DISP\DISPLAY`. PE2 transitions occur before the conditional LCD branches. Cached source `0x43` is software state, not electrical routing. Selected logs still show 12 `PE_CFG0` mux-7 records and 229 `PE_DAT` bit-2-clear records. Those records are not voltage measurements. PE2 load, amplifier enable and A5 ownership remain hypotheses. MCU control of A5 remains unresolved.

The previous 0096 during-playback snapshot raced asynchronous player startup. The current offline package waits for a bounded ALSA PCM readiness check, requires `RUNNING` and an advancing hardware pointer before classifying playback as active, and takes a later sustained snapshot. Requested software state, actual PCM playback, electrical output and human-confirmed cabin sound stay separately classified. Gain was not raised. PE2 stays observe-only.

Current offline 0096 hashes: initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes), boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes); interim initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes), boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes). Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md` and `linux-zcd/docs/PE2_DISPLAY_EVIDENCE.md`.
