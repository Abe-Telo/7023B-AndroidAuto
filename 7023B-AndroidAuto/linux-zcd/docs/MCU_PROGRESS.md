# 7023B MCU evidence tracker

ZCD7106-6925C-V2.0 • MCU display V129.49 • factory host UART_COM V7.33 • UART2 460800

**62 direction-specific entries** (36 TX, 26 RX). These include two ignored RX slots and the excluded update selector. The inventory covers recovered host paths, not every command the MCU might support. TX means host to MCU. IDs are hexadecimal. RX 0F and TX 0F are separate.

[Wire inventory and offsets](MCU_UART_V733.md) · [CSV](MCU_UART_V733.csv) · [Button evidence](MCU_BT_UI_TRACE.md) · [Handler analysis](MCU_UART_V733_DEEP.md) · [Source comparison](MCU_SOURCE_COMPARISON.md)

## Measured baseline through 0102

Across 0096, 0097, 0098, 0099, 0100 and 0102, 23,265 valid frames cover 10 RX IDs. The other 16 RX entries have no samples in this set. Only two TX IDs appear in the 0102 Linux write history. Counts of writes do not establish acknowledgments.

* Bluetooth music reached the car speakers after factory speaker restoration plus TX 84. Both restore-only trials were silent. Preserve this working combination. There is no evidence that UART carries PCM.
* Linux media accepted 96,000 frames and drained. Preserve the HEARD tap and Abe's correction that only a blip was audible. Sustained tone remains unresolved. FM locked but hearing was skipped on 0102. Do not repeat 0102.
* No MCU firmware backup exists. The SPI contains host software. PE2 load, A5 ownership and amplifier wiring remain unknown. No extra command is enabled by this document.

## Host to MCU

| TX | Strongest evidence | Missing evidence |
|---|---|---|
| 83, 84 | Mute and unmute requests. 11 and 3 writes respectively in 0102 | Isolated electrical effect and media route |
| 88, 8A, 8B | Play/pause, next, previous from named controls | Live transport responses |
| 85, 86, 87 | End, reject, answer from call state branches | Live effects |
| 8C, 8D | Keypad character and dial string | In-call handling and character rules |
| 8F | Empty dial action | Whether it redials |
| 90, 91 | Get phonebook and get history | Returned records and completion |
| 92, 93 | Clear confirmation workflow and call switch | Deletion scope and audio transfer direction |
| 94, 95 | Automatic request when BT state crosses 3 upward, name string writer | Purpose of 94 and persistence of 95 |
| 0F, A8 | Clock retry and gated mirroring touch/action writer | Full gate lifecycle, MCU effects |
| 80, 81 | Date/time builder and modulo-nine writer | Ordinary callers and effects |
| 82, 99 | Startup and conditional restore | Which loads respond, if any |
| 9A, 98 | Standby/shutdown and later shutdown request | Electrical targets |
| 96, 97 | LINE IN entry and exit | Actual switching behavior |
| 9B, A4 | Window creation request and zero cached version branch | Whether either solicits RX 1B |
| 9D, A9 | Indexed key data and four-word calibration reply builder | Physical key associations |
| AA | 91-byte table copy | Consumer and relation to RX 42 |
| B9 | 14 bounded bytes | Caller and field meanings, EQ unproven |
| D0, D2 | Distinct builders, D0 clears RX 50 state | Actual feature and reply semantics |
| 9F | Update selector | Excluded from runtime testing |

## MCU to host

| RX | Seen in six boots | Strongest evidence | Missing evidence |
|---|---|---|---|
| 12 | Yes | Clock/calendar | Retry effects |
| 13 | Yes | Key/status, paired bitmap | Physical button map |
| 14 | Yes | BT and call status, factory display mapping | Remaining transitions |
| 15, 19 | Yes | Number-like text and phone-name buffer | Trailer meaning and lifecycle |
| 30, 31, 32 | Yes | 6, 6, 13 printable payloads. Use envelope length | Title, artist, album order |
| 33, 34 | Yes | Likely duration and position in minute/second pairs | Known-track match and seeking |
| 0F | No | Conditional validation path | Normal exchange |
| 10, 11, 1C | No | Key tables and selected values | Physical controls |
| 16, 17 | No | Paired records. Types 2/3/4 map to dialed/received/missed lists | Type 0 phonebook hypothesis and field order |
| 18, 1A | No | Default exits in V7.33 | No function assigned |
| 1B | No | Decimal MCU version display path | Live report and initiating request |
| 1D, 1E, 1F | No | Six-byte state, bounded buffer, BT address field | Consumers and triggers |
| 40, 41 | No | Four-word event and key ADC maxima | Calibration sequence |
| 42 | No | Tag and time-like triples | Schedule hypothesis and AA relation |
| 50 | No | Word and flag shared with D0 | Cause, timing and meaning |

## Next searches

1. Compare the audible Bluetooth and silent media sequences at matched timestamps. Trace source selection, speaker restoration, mute order and codec routing. Keep UART control separate from audio samples.
2. Follow 94 and 95 through their callers and compare RX 14 transitions with 30–34. Use named artwork and language IDs to assign fields. Keep personal text out of Git.
3. Trace A4 and 9B to RX 1B consumers, D0/D2 to RX 50, and AA to RX 42. Require a caller or response link before claiming a pair.

## Updating this list

With each finding, update this file, both wire inventories and the relevant handover notes in the same PR. Cite module offsets or a saved run and distinguish host intent, observed frames, recorded writes and user-confirmed effects. Keep negative results. Recount direction/ID pairs after inventory edits. Add the evidence link and remaining question here. Never infer TX permission from a row.

Run from linux-zcd with local read-only files. SAVED contains the six ZCD7106 run directories.

```sh
python3 tools/audio/audit_bt_ui.py "$SPI"
python3 tools/audio/audit_uart_inventory.py "$SPI" "$SAVED"
python3 tools/audio/audit_uart_semantics.py "$SPI" "$SAVED"
```

### Evidence history

- 0102 return and [inventory](MCU_UART_V733.md) established the Bluetooth baseline and TX counts.
- [Handler review](MCU_UART_V733_DEEP.md) corrected metadata framing and separated mirroring from audio.
- Commit 95ff11e resolved 12 factory control paths and separated panel ID from call status. Earlier guesses assigning 8A/8B to telephone controls are superseded.
