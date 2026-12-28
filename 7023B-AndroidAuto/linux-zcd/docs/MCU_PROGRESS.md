# 7023B MCU evidence tracker

## 0103R2 offline comprehensive diagnostic

0103R2 is the guided parked-session diagnostic after two Codex reviews. Call freshness requires a validated `0x15` heartbeat, and Bluetooth confidence is separate from UART liveness. All 64 direction-specific entries are classified in [zcd-0103-coverage.csv](zcd-0103-coverage.csv). TX is limited to an active stage. Ordinary runtime TX proposed for later live review: `0x83`, `0x84`, `0x85`, `0x86`, `0x87`, `0x88`, `0x8A`, `0x8B`, `0x93`. Call commands need a fresh call state and one-shot consent. Optional with one-shot consent: `0x8C`, `0x90`, `0x91`. `0x8D` and `0x8F` are closed. Closed: firmware, reset, identity, guessed and unverified commands, including `0x9F`, `0x9C`, `0x9D` and `0x9E`. Factory media now has a packaged `0x49` then `0x4D` plan. Combined modifier plus `0x84` remains untested on the radio. Offline hashes and the Codex review package are in [zcd7106-0103-offline.md](zcd7106-0103-offline.md). Installed on the diagnostic card on 2026-12-28. The radio has not booted it. Do not repeat 0102. See [zcd7106-0103-live.md](zcd7106-0103-live.md).

[Steering key indices, reset order and music routing corrections](MCU_STEERING_MUSIC.md)

ZCD7106-6925C-V2.0 • MCU display V129.49 • factory host UART_COM V7.33 • UART2 460800

**64 direction-specific entries** (38 TX, 26 RX). These include two ignored RX slots and the excluded update selector. The inventory covers recovered host paths, not every command the MCU might support. TX means host to MCU. IDs are hexadecimal. RX 0F and TX 0F are separate.

[Wire inventory and offsets](MCU_UART_V733.md) · [CSV](MCU_UART_V733.csv) · [Button evidence](MCU_BT_UI_TRACE.md) · [Handler analysis](MCU_UART_V733_DEEP.md) · [Source comparison](MCU_SOURCE_COMPARISON.md) · [Bluetooth versus Linux audio](zcd7106-bt-linux-audio-compare.md) · [Remaining research](zcd7106-remaining-mcu-research.md)

Evidence classes used below: **factory software verified**, **observed in saved UART captures**, **physically transmitted**, **physically confirmed working**, **probable interpretation**, **unknown**, **contradicted or superseded**.

## Measured baseline through 0102

Across 0096, 0097, 0098, 0099, 0100 and 0102, 23,265 valid frames cover 10 RX IDs. The other 16 RX entries have no samples in this set. Only two TX IDs appear in the 0102 Linux write history. Counts of writes do not establish acknowledgments.

* Bluetooth music reached the car speakers after factory speaker restoration plus TX 84. Both restore-only trials were silent. Preserve this working combination. UART2 at 460800 cannot carry stereo PCM, and no capture shows PCM on UART.
* Linux media accepted 96,000 frames and drained. Preserve the HEARD tap and Abe's correction that only a blip was audible. Sustained tone remains unresolved. FM locked but hearing was skipped on 0102. Do not repeat 0102.
* No MCU firmware backup exists. The SPI contains host software. PE2 load, A5 ownership and amplifier wiring remain unknown. No extra command is enabled by this document.

## Independent review of Codex 95ff11e and d7356b4

The twelve named Bluetooth actions were retraced from this radio's SPI backup, theme, language tables, `app_root.axf` and `desktop.mod`. Codex's correction that `0x8A` is next track and `0x8B` is previous track is confirmed. Earlier telephone guesses for those two bytes are superseded.

| TX | Factory software verified | Remaining limit |
|---|---|---|
| 85 | End call. `BT_CALL_HANGUP` and the later incoming-panel hangup use slot `0x688`. | Live effect untested |
| 86 | Reject incoming call. `BT_CALL_IN_HANGUP` uses slot `0x68C` while local status is incoming. | Live effect untested |
| 87 | Answer incoming call. `BT_CALL_IN_ANSWER` uses slot `0x684`. | Live effect untested |
| 88 | Play/pause. Two wrappers send the same bytes on opposite sides of BT state 5. | Live transport untested |
| 8A | Next track. `BT_MUSIC_NEXT` uses slot `0x6C8`. | Live transport untested |
| 8B | Previous track. `BT_MUSIC_PREV` uses slot `0x6C4`. | Live transport untested |
| 8C | Keypad character. Digit, `*` and `#` handlers call `A1283C`, which sends slot `0x694`. Codex's named-control table omitted this row. | In-call rules unknown |
| 8D | Dial string when either dial buffer is nonempty. | Live effect untested |
| 8F | Empty dial when both lengths are zero. | Redial unproven |
| 90 | Get book. | Returned records unseen |
| 91 | Get record. Three wrappers, identical payload. | Category is not encoded |
| 92 | Clear book / clear record confirmation. Extra direct slot-`0x620` sends also request `0x92`. | Deletion scope unknown |
| 93 | Call audio switch while speaking. Two wrappers. | Transfer direction unknown |

Bluetooth panel ID at `C9F54` and local display status at `C9F50` are separate. Panel 4 is the music panel. Panel 7 gates the keypad handlers. Local status 4 means Call In. Confusing the two variables reverses several buttons.

RX `0x14` first byte is ioctl 8 state. Value 5 maps to local Play, 3 to Connection, and values through 2 to No Connection. Value 4 delegates to ioctl 9. Second byte 2 is the incoming branch and becomes Call In or NO. depending on number availability. Values 3 and 6 become Call Out. Value 4 becomes Speaking. Saved 0102 has 224 valid reports: 120 `05 05`, 13 `03 05`, 44 `04 03` and 47 `04 04`. Those counts match Codex. RX `0x16`/`0x17` joined types 2/3/4 use lists `C9F70`/`C9F74`/`C9F78` and the Dialed/Received/Missed tabs. Type 0 remains a phonebook candidate. No paired records appear in the six saved boots.

Codex mistakes repaired in this pass:

* The named-control table omitted `0x8C`. The keypad path is now pinned.
* Slot `0x6CC` is a UART handle getter. `0x95` is slot `0x6D0`.
* Several `app_root` immediates that look like `0xA9` or `0xD2` are rotated constants `0x2A4` and `0x348`, not UART commands.
* `app_root` `Title` / `Artist` / `Album` strings sit in a local ID3 walker with Year and Genre. They do not assign RX `0x30`/`0x31`/`0x32` order.

## Host to MCU

| TX | Strongest evidence | Class | Missing evidence |
|---|---|---|---|
| 83, 84 | Mute and unmute requests. 11 and 3 writes in 0102. Bluetooth music heard only with factory restore plus 84. | physically transmitted; sequence, not pin proof | Isolated electrical effect |
| 88, 8A, 8B | Play/pause, next, previous from named music controls | factory software verified | Live transport responses |
| 85, 86, 87 | End, reject, answer from call-state branches | factory software verified | Live effects |
| 8C, 8D | Keypad character and dial string | factory software verified | In-call handling |
| 8F | Empty dial action | factory software verified; redial probable only | Whether it redials |
| 90, 91 | Get phonebook and get history | factory software verified | Returned records |
| 92, 93 | Clear confirmation workflow and call switch | factory software verified | Deletion scope and audio direction |
| 94 | UART_COM sends `0x94` when RX 14 state rises from below 3 to at least 3 | factory software verified | Purpose and MCU reply |
| 95 | Slot `0x6D0` sends a name. Fallback string is `CAR-KIT`. | factory software verified | Persistence and MCU use |
| 0F, A8 | Clock retry and gated mirroring writer | factory software verified | Full gate lifecycle |
| 80, 81 | Date/time builder and modulo-nine writer | factory software verified | Ordinary callers |
| 82, 99 | Startup and conditional restore | factory software verified | Which loads respond |
| 9A, 98 | Standby/shutdown and later shutdown request | factory software verified | Electrical targets |
| 96, 97 | LINE IN entry and exit | factory software verified | Actual switching |
| 9B, A4 | Window-create payload `0B 01`, and zero cached-version branch | factory software verified; query hypothesis for A4 | Whether either solicits RX 1B |
| 9C, 9E | Steering settings `setting_steer.c`. `0x9C` passes a stack byte 0 or 1. `0x9E` precedes the table save in the reset handler. | factory software verified; probable steering-learn control | MCU effect and live frames |
| 9D | KEY_IC ioctl 20, BE16 value plus index. [Eight named UI assignments and one ambiguous icon](MCU_STEERING_MUSIC.md) | factory software verified | Physical key map |
| AA | 91-byte table copy | factory software verified | Consumer and RX 42 relation |
| B9 | 14 bounded bytes, EQ label, no UART_COM caller | factory software verified builder only | Caller and band map |
| D0, D2 | Distinct UART builders. Application `mov #0xD0` sites recovered so far do not use slot `0x620`. | factory software verified builders; callers unknown | Feature and reply |
| 9F | Update selector | factory software verified; excluded | Runtime testing stays closed |

## MCU to host

| RX | Seen in six boots | Strongest evidence | Class | Missing evidence |
|---|---|---|---|---|
| 12 | Yes | Clock/calendar | observed | Retry effects |
| 13 | Yes | Key/status. 0102 payloads start `00`, second byte 0 or 1, paired bytes 3–4 stayed 0. | observed | Physical button map |
| 14 | Yes | BT and call status, factory display mapping | observed and factory software verified | Remaining transitions |
| 15, 19 | Yes | Number-like text and phone-name buffer | observed | Trailer meaning |
| 30, 31, 32 | Yes | Printable payloads. Driver copy uses envelope length. | observed; metadata probable | Title/artist/album order |
| 33, 34 | Yes | Two-byte pairs with second byte below 60. 0102 duration values include 5:15, 3:33, 4:02, 4:24 and 2:45. | observed; duration/position probable | Known-track match |
| 0F | No | Conditional validation path | factory software verified | Normal exchange |
| 10, 11, 1C | No | KEY_IC tables | factory software verified | Physical controls |
| 16, 17 | No | Paired records. Types 2/3/4 match Dialed/Received/Missed lists. | factory software verified | Live contents and type 0 |
| 18, 1A | No | Default exits | factory software verified | No function assigned |
| 1B | No | Decimal MCU version display path | factory software verified; synthetic display only | Live report |
| 1D, 1E, 1F | No | Six-byte state, bounded buffer, BT address field | factory software verified | Consumers |
| 40, 41 | No | Four-word event and key ADC maxima. UART then builds `0xA9`. | factory software verified | Calibration sequence |
| 42 | No | Tag and time-like triples | factory software verified; schedule probable | Relation to AA |
| 50 | No | Word and flag shared with D0 store | factory software verified | Cause and meaning |

## Remaining research after PR 20

The recovered `app_root` slot-`0x620` send list is 19 sites and does not include `0xD0`, `0xD2`, `0xAA` or `0xB9`. Desktop `D00C` callers are the Bluetooth UI wrappers plus mute-helper `0x84`. Leftover immediates that look like those opcodes are printf line numbers, structure stores or SVC arguments. Factory EQ restore writes AuxDevice ioctls 6–8 and 14–15. Loudness uses ioctl 9. `app_root` has no `setting_eq.c`. UART_COM stores RX `0x30`–`0x32` at `+0x50` / `+0x118` / `+0x1E0` and has no ioctl getter for those buffers. Saved 0102 RX `0x13` paired bytes stayed 0. AuxDevice jump recount with ARM PC+8 matches desktop ioctl 1 and ioctl 4. See [remaining research](zcd7106-remaining-mcu-research.md).

## Next searches

1. Keep the audible Bluetooth path separate from the Linux DAC path. The analog signal level and routing into the media input remain unmeasured. Missing factory ioctl 9 after `0x49` is a real software difference. 0100 already wrote `0x4D` without `0x84` and stayed silent, so the modifier alone is not the fix.
2. Application callers of `0xD0`, `0xD2` and `0xAA` remain unrecovered after the slot-`0x620` and `D00C` closeout. Require a UART_COM ioctl 2 site before treating a later immediate as UART.
3. Keep RX `0x30`–`0x32` order unassigned until a known-track capture exists. Keep personal text out of Git. No UART_COM ioctl returns those buffers.
4. Trace `0x9C`/`0x9E` payloads beyond the recovered 0/1 and 00 bytes. Do not send them.
5. Combined factory media `0x49` then `0x4D` together with qualified `0x84` is packaged in 0103 and remains untested on the radio. Do not send Abe to the car until Codex reviews 0103 and a later write is approved.

## Updating this list

With each finding, update this file, both wire inventories and the relevant handover notes in the same PR. Cite module offsets or a saved run and distinguish host intent, observed frames, recorded writes and user-confirmed effects. Keep negative results. Recount direction/ID pairs after inventory edits. Add the evidence link and remaining question here. Never infer TX permission from a row.

Run from linux-zcd with local read-only files. SAVED contains the six ZCD7106 run directories.

```sh
python3 tools/audio/audit_bt_ui.py "$SPI"
python3 tools/audio/audit_mcu_progress.py "$SPI" "$SAVED"
python3 tools/audio/audit_mcu_remaining.py "$SPI" "$SAVED"
python3 tools/audio/audit_uart_inventory.py "$SPI" "$SAVED"
python3 tools/audio/audit_uart_semantics.py "$SPI" "$SAVED"
```

### Evidence history

- 0102 return and [inventory](MCU_UART_V733.md) established the Bluetooth baseline and TX counts.
- [Handler review](MCU_UART_V733_DEEP.md) corrected metadata framing and separated mirroring from audio.
- Commit 95ff11e resolved 12 factory control paths and separated panel ID from call status. Earlier guesses assigning 8A/8B to telephone controls are superseded.
- Independent review after PR 19 confirmed those twelve actions, added the omitted `0x8C` keypad path, and recovered steering-settings sends `0x9C` and `0x9E`. Inventory coverage is now 64 direction-specific entries.
- Remaining-research pass closed the slot-`0x620` and `D00C` caller lists, kept leftover `0xD0`/`0xD2`/`0xAA`/`0xB9` immediates classified as non-UART, confirmed factory EQ/Loud as AuxDevice rather than MCU `0xB9`, and recounted the AuxDevice jump with ARM PC+8. Public sources still do not assign this radio's opcodes.
- 0103 offline comprehensive diagnostic classified all 64 entries, packaged factory media `0x49`/`0x4D` and FM `0x42`/`0x46`, and kept guessed, reset, identity and firmware commands closed. Card not written.
- 0103R1 replaced the global optional-TX flag with staged one-shot authorization and closed dial and redial. Card not written.
- 0103R2 validated call heartbeats against the 329 saved `0x15` reports, separated Bluetooth confidence from UART liveness and blanked sensitive raw payloads by default. Card not written.
