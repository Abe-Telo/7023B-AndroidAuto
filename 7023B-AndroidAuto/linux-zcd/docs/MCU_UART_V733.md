# 7023B MCU UART protocol reference

[Progress tracker and open questions](MCU_PROGRESS.md)

See [factory button traces](MCU_BT_UI_TRACE.md) for Bluetooth actions, status values and limits.

[Source compatibility and factory version display](MCU_SOURCE_COMPARISON.md) covers the external references, RX 1B and the Linux frame-library comparison.

See the [PR 16 follow-up](MCU_UART_V733_DEEP.md) for the corrected ioctl map, callback sizes, clock and mirroring traces, privacy precautions and six-boot validation. Linux labels describe the source tree. They do not expand the 0102 transmit allowlist.

Authoritative host-side inventory for this radio, platform `ZCD7106-6925C-V2.0`, MCU reported `V129.49`. Independent review after PR 19, 2026-12-27. Offline only. MCU V129.49 firmware is unread. This table is the factory host protocol recovered from UART_COM V7.33 and the factory applications. It may be a subset of what the MCU supports. Coverage is 64 direction-specific entries after adding steering-settings `0x9C` and `0x9E`.

Do not transmit any command from this table unless Abe names those exact bytes and the bytes are technically verified. 0102 already used allowlisted `0x83` and `0x84`. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`.

## Evidence

| Item | Value |
|---|---|
| SPI backup | `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, 8388608 bytes. Both preserved copies rechecked. |
| UART_COM V7.33 decoded | `95586AFB4AF026E52C415D940B086B3B096E873F3080E809EFDAC7F8708F787E`, 18068 bytes. MINFS starts at SPI byte 316432. |
| desktop.mod section 0 | `9F83FAA2C0C6285670398FBC1518979A8B0062203E31A862B6518425AA6FA1CE` |
| app_root.axf section 0 | `8B6774DAB9D556D66580D483AEEB7568A9C935EC87C2D275CEC2B6BF5ACFA34B` |
| init.axf section 0 | `F3AA999770130AA64E8B2E60BF047E15AEAF61FBB44F6B2F40AB87D5D4AB1536` |
| Linux UART | `/dev/ttyS2`, 460800 |
| Frame | `55 AA \| length \| command \| payload \| checksum` |
| Length | payload byte count |
| Checksum | two's complement of the sum from length through payload |

`U` is a V7.33 decoded offset. `D` is desktop. Saved Linux captures contain MCU-to-host frames only, plus the 0102 allowlisted transmit history.

## Namespaces

Keep these separate. The same number can mean different things.

| Namespace | Path | Example that is not MCU UART |
|---|---|---|
| MCU UART | `b:\USER\UART_COM` | host `0x84` unmute request; host `0xB9` 14-byte packet |
| AuxDevice I2C | slave `0x44` | source `0x49`/`0x50`/`0x54`/`0x4D`; speaker `0x80`/`0x9F` |
| FM tuner | slave `0x10` | factory `fm.drv` register access |
| SoC codec | Linux ALSA / codec registers | DAC, headphone, `OM_DACA` |
| USB / AOAP | USB IDs | `0x18D1` Android accessory IDs |
| Radio send | desktop `dsk_radio_send.c` | desktop ioctl 17 at `D2AD0` |
| Display | `b:\DISP\DISPLAY` | orange.mod ioctl 17 at `1B98C` |
| Willow photo | `d:\mod\willow\willow.mod` | desktop/app/willow ioctl 17 through SVC `0x506` |

Desktop ioctl numbers are per opened device. Desktop `D2AD0` uses ioctl 17 after the error path names `engine\radio\send\dsk_radio_send.c`. That call is not UART_COM ioctl 17. Desktop `D45F4` and app_root `9BD38`/`9D39C` also load ioctl 17, then issue SVC `0x506` on the willow handle. Desktop `D11A5C` loads immediate 17 as a fill byte, not an ioctl. orange.mod `1B98C` issues ioctl 17 after opening `b:\DISP\DISPLAY`. None of those calls open `b:\USER\UART_COM`.

## Recovered UART_COM userspace ioctls

UART_COM `MIoctrl` accepts ioctl numbers through 17 (`U003C` compares `#17`). Jump table at `U0054`.

| Ioctl | V7.33 stub | Recovered caller | Role |
|---|---|---|---|
| 2 | `U00BC` | desktop `D00C`; key_ic `1EC` | generic or special host command send; key_ic sends `0x9D` |
| 4 / 5 | `U019C` / `U01A8` | unresolved | read / set cached date, 4 bytes. Setter falls through to clock builder |
| 6 | `U01B8` | unresolved | read cached time, 3 bytes |
| 7 | `U01C4` | none recovered on UART_COM | builds host `0x80`. Desktop ioctl 7 at `D8578` opens `b:\USER\AUX`. |
| 8 | `U01DC` | desktop `D873C` | Bluetooth state read |
| 9 | `U01E4` | desktop `D87B4` | Bluetooth mode read |
| 10 | `U01F0` | desktop `D8830` | counted `0x15` buffer |
| 11 | `U0218` | desktop `D88AC` | phone-name buffer |
| 12 | `U0248` | desktop `D8D0C` | stores two caller words and returns the joined RX 16/17 buffer pointer |
| 13 | `U0260` | desktop `D8D4C` | returns pointer 0xE2805F18 via r4 at U02A4 |
| 14 | `U0268` | desktop `D08C` | copies V7.33 and NUL from U02F4 |
| 15 | `U0288` | desktop `D8D64` | reprints baud and reapplies 460800 |
| 16 | `U0290` | app_root `A44` | mirroring UI `0xA8` subject to U0FE4 |
| 17 | `U02BC` | none recovered on UART_COM | builds host `0xB9` |

Recovered UART_COM opens are desktop `D86F8`/`D8770`/`D87EC`/`D8868`/`D8CE8`/`D8D28`/`D8D68`/`D018`/`D068`, app_root `A04`, and key_ic `1AC`/`18D8`. Those recovered opens then use ioctls 2, 8–15 or 16. key_ic ioctl 2 at `1EC` passes command `0x9D`. key_ic ioctl 1 at `18F4` is not the EQ builder. init uses desktop slots and does not open the path itself. orange.mod and update.mod have no recovered UART_COM open. app_root ioctl 19 at `BA80` opens KEY_IC, not UART_COM.

Ioctl 2 special compares: `0x9D`, `0x81`, `0x8D`, `0x95`, `0x9B`, `0x9F`, `0xAA`, `0xD0`, `0xD2`. Other ioctl 2 IDs use generic builder `U27EC`. The generic writer can accept other IDs. Missing call sites do not prove the MCU rejects an opcode.

## Host `0xB9` equalizer-gain packet

V7.33 ioctl 17 goes `U0098` → `U02BC` → builder `U2908`.

| Offset | Instruction fact |
|---|---|
| `U293C` | payload length 14 |
| `U2944` | command `0xB9` |
| `U2954` | reject any unsigned byte above decimal 20 |
| `U297C` | error path references `eq gain err@%d` at `U2B8C` |
| `U29B4` | UART writer |

Calculated unsent structure: `55 AA 0E B9` plus 14 bytes plus checksum. The only `mov #0xB9` in V7.33 is `U2944`. Desktop `mov #0xB9` sites are printf line numbers, not UART commands.

Answers required by the inventory review:

1. This radio's recovered factory callers do not show a UART_COM ioctl 17 call. Factory use of `0xB9` on this unit is unproven.
2. The driver names the packet EQ gain data. The 14 values are not mapped to named bands.
3. Factory neutral values are unrecovered. Do not guess them.
4. Factory default values are unrecovered. `app_config.fex` stores `volume=20` and `bt_volume=25` and has no EQ keys.
5. Bluetooth versus Linux media EQ is unresolved. No recovered caller distinguishes those sources for `0xB9`.
6. MCU EQ initialization is unproven. Linux 0102 never sent `0xB9`. Bluetooth music was still heard after factory Aux restore and MCU `0x84`.
7. `0xB9` is not shown to cause or cure the Linux AUDIO blip. Sustained Linux AUDIO tone FAIL stands.
8. AuxDevice already has separate tone, balance and fade controls. Whether the MCU contains more audio processing remains unread.
9. Other builders exist: ioctl 7/`0x80`, ioctl 16/`0xA8`, ioctl 2 specials, and the `0x9F` update path. Recovered V7.33 `55 AA` builders write commands `0x80`, `0xA9`, `0x81`, `0x8D`, `0x95`, `0xD0`, `0xD2`, `0x9B`, `0x9D`, `0xAA`, a generic ioctl 2 frame, `0xA8` and `0xB9`. Desktop, orange.mod and willow ioctl 17 calls are different devices.

Factory `lang.bin` contains a `BAL.FAD.EQ.LOUD` label group, EQ modes `User`/`Classic`/`Rock`/`Pop` and the localized names `Eq - normal` through `Eq - Rock`, plus `Loud On` and `Loud Off`. Those strings do not identify a `0xB9` sender or the 14 values. Decoded AuxDevice `4BE5EA6FCD5A7F4F859FB3894E66DC1DE9376EDE73C0D47CE9AE2818B66904F3` and audio.drv `FF0D51A5B9891EDA0D31A908F86C4C947D432F130EA4543BE6DB620A75602550` contain no `eq gain` string. `app_config.fex` stores `volume=20` and `bt_volume=25` and has no EQ key. Factory EQ restore writes AuxDevice ioctls 6–8 and 14–15. Loudness uses ioctl 9. `app_root` has no `setting_eq.c`. Those paths are not MCU `0xB9`. See [remaining research](zcd7106-remaining-mcu-research.md).

## Corrections to earlier inventories

- Cursor's earlier host list missed `0xB9`. Codex found the V7.33 builder. That software finding stands.
- Codex and the ChatGPT summary treated ioctl 17 as the EQ discovery. The driver path is correct. Recovered ioctl 17 calls in desktop, orange.mod and willow are radio send, display or photo paths, not UART_COM.
- V7.33 RX `0x0F` keyed processing starts at `U1C84`. The handler reads offsets 2, 3, 5, 6 and 7 from the length field, equivalent to payload indices 0, 1, 3, 4 and 5. Codex's note that `U1D00` reads index 5 is incomplete. No packet-length guarantee is inferred.
- Desktop `0x91` wrappers at `D8AC4`, `D8AE4` and `D8B04` all load command `0x91` and payload 0. Function starts are `D8AB4`, `D8AD4` and `D8AF4`.
- `0x9F` uses update path `U2A18`. One branch uses a 12-byte raw transfer at `U29F8`. Exclude firmware update from the ordinary MCU driver.
- `0x80` payload is 8 bytes: big-endian 16-bit field, two bytes, a zero, then three bytes. Calling the first field a 32-bit word overstates the builder.
- ChatGPT marked `0x83`/`0x84` as fully hardware-confirmed. 0102 Bluetooth music after factory restore plus `0x84` is sequence evidence. AUDIO still only blipped. The electrical amplifier pin is unknown.
- Six saved captures: 4955+2339+2446+972+2798+9755 = 23265 checksum-valid frames, 0 skipped bytes. 0102 TX history: 11 `0x83` writes and 3 `0x84` writes. A completed write is not an MCU acknowledgement.

## Host to MCU

Confidence: software = factory code path recovered; sequence = 0102 Bluetooth hearing after that request; unresolved = physical MCU action unknown; update = exclude from ordinary driver.

| ID | Payload | Factory offset | Caller | Preconditions | Response | Physical observation | Confidence | Linux | Tested |
|---|---|---|---|---|---|---|---|---|---|
| `0x0F` | 1 byte `00` | `U14CC` | UART_COM after RX `0x12` timing checks | clock path | none established | not seen as a host capture; do not send | software | named, not sent | no |
| `0x80` | date, 00, time (8 bytes) | `U21A4` ioctl 7 | no UART_COM caller recovered | ioctl 7 | none established | none | software builder only | named, not sent | no |
| `0x81` | 1 byte, value modulo 9 | `U2318` | ioctl 2 special | V7.33 writer exists | none established | none | software | named, not sent | no |
| `0x82` | `00` | init / app_root | startup after PE2 high in init | PE2 software sequence | none established | Linux never sent it | unresolved load | named, not sent | no |
| `0x83` | `00` | desktop `D8FC` / `D00C` | OFF, volume 0, or inhibit | mute helper | none established | 0102 wrote 11 times | sequence for mute request | live allowlist | 0102 TX only |
| `0x84` | `00` | desktop `D8FC` / `D00C` | ON, positive level, clear inhibit | unmute helper | none established | 0102 wrote 3 times; BT music heard only with factory restore plus `0x84` | sequence, not pin proof | live allowlist | 0102 TX only |
| `0x85` | `00` | desktop `D89A4` | outgoing or speaking | Bluetooth UI - End call | none established | none | factory UI intent only | named, not sent | no |
| `0x86` | `00` | desktop `D89C4` | incoming panel status 4 or 7 | Bluetooth UI - Reject incoming call | none established | none | factory UI intent only | named, not sent | no |
| `0x87` | `00` | desktop `D8984` | incoming panel status 4 or 7 | Bluetooth UI - Answer incoming call | none established | none | factory UI intent only | named, not sent | no |
| `0x88` | `00` | desktop `D8B54` / `D8B94` | opposite BT state 5 guards | Bluetooth UI - Play/pause | none established | none | factory UI intent only | named, not sent | no |
| `0x8A` | `00` | desktop `D8BD8` | music panel | Bluetooth UI - Next track | none established | none | factory UI intent only | named, not sent | no |
| `0x8B` | `00` | desktop `D8BB8` | music panel | Bluetooth UI - Previous track | none established | none | factory UI intent only | named, not sent | no |
| `0x8C` | 1 character | desktop `D8A24` | keypad digit, `*` or `#` | panel ID 7 | none established | none | factory UI intent only | named, not sent | no |
| `0x8D` | counted, max 30 | desktop `D8A04` / `U23E8` | nonempty dial input | Bluetooth UI - Dial string | none established | none | factory UI intent only | named, not sent | no |
| `0x8F` | `00` | desktop `D89E4` | both lengths zero, redial uncertain | Bluetooth UI - Empty dial request | none established | none | factory UI intent only | named, not sent | no |
| `0x90` | `00` | desktop `D8A84` | phonebook retrieval | Bluetooth UI - Get book | none established | none | factory UI intent only | named, not sent | no |
| `0x91` | `00` | desktop `D8AC4` / `D8AE4` / `D8B04` | three history wrappers, identical payload | Bluetooth UI - Get record | none established | none | factory UI intent only | named, not sent | no |
| `0x92` | `00` | desktop `D8AA4` | book or history confirmation, scope unknown | Bluetooth UI - Clear workflow | none established | none | factory UI intent only | named, not sent | no |
| `0x93` | `00` | desktop `D8A44` / `D8A64` | speaking, direction unknown | Bluetooth UI - Call switch | none established | none | factory UI intent only | named, not sent | no |
| `0x94` | `00` | `U1680` | RX `0x14` transition from below 3 to at least 3 | stored BT state | none established | none | software automatic send | named, not sent | no |
| `0x95` | counted, max 20 | desktop `D8C0C` / `U2498` | Bluetooth name | fallback `CAR-KIT` | none established | none | software name send | named, not sent | no |
| `0x96` | `00` | app_root LINE IN start | LINE IN entry | `b:\AUDIO\FM` open | none established | none | unresolved action | named, not sent | no |
| `0x97` | `00` | app_root LINE IN stop | between mute requests | LINE IN exit | none established | none | unresolved action | named, not sent | no |
| `0x98` | `00` | init | shutdown after PE2 low and `0x9A` | shutdown sequence | none established | none | unresolved load | named, not sent | no |
| `0x99` | `00` | app_root | startup and conditional restore | cached source `0x43` skips restore | none established | none | unresolved load | named, not sent | no |
| `0x9A` | `00` | app_root | standby or shutdown after PE2 low | PE2 software sequence | none established | none | unresolved load | named, not sent | no |
| `0x9B` | `0B 01` | `U267C` | app_root message 0 | window create success | none established | none | unresolved action | named, not sent | no |
| `0x9C` | 1 byte, recovered values 0 or 1 | app_root slot `0x620` | `setting_steer.c` | stack payload 0 or 1 | none established | none | factory software verified, MCU effect unknown | named, not sent | no |
| `0x9D` | BE16 value plus index | `U2704` | KEY_IC ioctl 20 | index 0–8 | none established | none | software key data | named, not sent | no |
| `0x9E` | `00` | app_root `8B368` / slot `0x620` | steering reset and broader settings | before table save on reset | none established | none | factory software verified, MCU effect unknown | named, not sent | no |
| `0x9F` | special update | init `A4C8` / `U2A18` | update selector | update path only | none established | none | update | named, excluded | no |
| `0xA4` | `00` | app_root `C7C4` | cached MCU version 0 | message 13 gates | none established | none | query hypothesis only | named, not sent | no |
| `0xA8` | mirroring touch (state + LE16 x + LE16 y) or UI action + four bytes | `U28A8` ioctl 16 | app_root `A04` | UART_COM open | none established | none | software builder | named, not sent | no |
| `0xA9` | 8 bytes, four BE words | `U1C24` / `U2298` | RX `0x41` | calibration report | host reply builder | RX `0x41` unseen | software | named, not sent | no |
| `0xAA` | 91 bytes | `U2788` / `U2798` | ioctl 2 special | table copy | none established | none | unresolved action | named, not sent | no |
| `0xB9` | 14 bytes, each 0–20 | `U2908` ioctl 17 | no UART_COM caller recovered | each byte `<= 20` | none established | not sent; not captured | software builder only | named, not sent | no |
| `0xD0` | 2 bytes | `U256C` | ioctl 2 special | clears shared status | RX `0x50` relationship only | RX `0x50` unseen | unresolved action | named, not sent | no |
| `0xD2` | 2 bytes | `U25F4` | ioctl 2 special | separate from `0xD0` reset | none established | none | unresolved action | named, not sent | no |

38 host entries. `0x0F` also exists as a receive command. Desktop and init immediates `0x9C`/`0x9E` beside printf line numbers are not UART sends. Recovered `app_root` slot-`0x620` sends are 19 sites and do not include `0xD0`, `0xD2`, `0xAA` or `0xB9`. Desktop `D00C` callers are the Bluetooth UI wrappers plus mute-helper `0x84`. Application callers of ioctl 2 specials `0xD0`, `0xD2` and `0xAA` remain unrecovered.

## MCU to host

Receive entry is `U1244`. Commands `0x0F` through `0x1B` use the jump table at `U1268`. Later IDs use compares, including `0x1C` at `U1A08`. Counts are checksum-valid frames from one `mcu-svc-rx.bin` per saved boot. Zero means unseen in these six files.

| ID | Offset | Payload / handler | Response | 0096 | 0097 | 0098 | 0099 | 0100 | 0102 | Linux | Confidence |
|---|---|---|---|---|---|---|---|---|---|---|---|
| `0x0F` | `U1C84` | check using zero-based payload indices 0,1,3,4,5 | none inferred | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x10` | `U13CC` | ID plus 6 payload bytes to KEY_IC | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x11` | `U1460` | ID plus 6 payload bytes to KEY_IC | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x12` | `U1484` | clock/calendar, 8 bytes | may trigger host `0x0F` | 1548 | 2339 | 990 | 972 | 1717 | 3074 | named | observed |
| `0x13` | `U1518` | key/status; paired bitmap at payload 3–4 | none established | 1541 | 0 | 648 | 0 | 350 | 2931 | named | observed |
| `0x14` | `U1608` | BT state and call state | may trigger host `0x94` | 75 | 0 | 31 | 0 | 144 | 224 | named | observed |
| `0x15` | `U16C4` | count + phone-number-like text + trailer | ioctl 10 buffer | 0 | 0 | 0 | 0 | 242 | 87 | named | observed |
| `0x16` | `U17F4` | type + BE16 index + count + up to 64 bytes, paired by type/index | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x17` | `U18A8` | type + BE16 index + count + up to 64 bytes, paired by type/index | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x18` | `U128C` | ignored | none | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x19` | `U19AC` | phone-name buffer, max 30 | ioctl 11 | 2 | 0 | 1 | 0 | 0 | 0 | named | observed |
| `0x1A` | `U1294` | ignored | none | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x1B` | `U15B8` | KEY_IC ioctl 19, first two bytes as decimal V%02d.%02d | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software, synthetic display test |
| `0x1C` | `U1A08` | ID plus 11 payload bytes to KEY_IC | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x1D` | `U1A3C` | 6 bytes at state +0x26, separate from ioctl 14 | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x1E` | `U1A70` | copy up to 20 bytes | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x1F` | `U12CC` | 6-byte Bluetooth MAC | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x30` | `U1AE4` | text-like bytes from offset zero, driver copy capped at 200 | none established | 0 | 0 | 1 | 0 | 1 | 4 | named | observed |
| `0x31` | `U1B28` | text-like bytes from offset zero, driver copy capped at 200 | none established | 0 | 0 | 1 | 0 | 1 | 4 | named | observed |
| `0x32` | `U12E4` | text-like bytes from offset zero, driver copy capped at 200 | none established | 0 | 0 | 0 | 0 | 0 | 13 | named | observed |
| `0x33` | `U1B6C` | raw BE16 / candidate duration MM:SS | none established | 894 | 0 | 387 | 0 | 172 | 1713 | named | observed; media-timing hypothesis |
| `0x34` | `U1B98` | raw BE16 / candidate position MM:SS | none established | 895 | 0 | 387 | 0 | 171 | 1705 | named | observed; media-timing hypothesis |
| `0x40` | `U1344` | four words and event | KEY_IC ignores the event | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x41` | `U1BC4` | four `kadc_max` words | calls `0xA9` builder | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x42` | `U1C2C` | prefix and 30 triples (tag / mod 24 / mod 60) | compare host `0xAA` | 0 | 0 | 0 | 0 | 0 | 0 | named | software |
| `0x50` | `U13A0` | word and flag shared with host `0xD0` | none established | 0 | 0 | 0 | 0 | 0 | 0 | named | software |

26 receive entries. 63 distinct command numbers because `0x0F` is both directions. Observed receive commands across the six boots: `0x12`, `0x13`, `0x14`, `0x15`, `0x19`, `0x30`, `0x31`, `0x32`, `0x33`, `0x34`.

| Revision | Valid frames | Skipped bytes | RX SHA-256 |
|---|---:|---:|---|
| 0096 | 4955 | 0 | `98F5E398F4986385A6753B210E113C641B8E777F395CFF98833F99729CF4ED94` |
| 0097 | 2339 | 0 | `D72459935D7C9CBB9660FBCC623D47BFCB0190FC80421C506433E0158D20E0E1` |
| 0098 | 2446 | 0 | `E00245C6061EF2CC8341C9F6FD95F547A2300C82307CDD1D79DBD43AC63D4823` |
| 0099 | 972 | 0 | `25BE86CF17215D60BC835A755837A3602525EAF0A4071F6049FD9B505FEA0FFA` |
| 0100 | 2798 | 0 | `38A9BAB94A202090C2D01C92FD6A03D0D56D05C5A4A10959F6461D5F95E084D2` |
| 0102 | 9755 | 0 | `08E280367B900F7BB1AE814BF57728B3B6DB302334ECCE481CDABF0FF89F8951` |

Total 23265 valid frames, 0 skipped bytes.

## Linux baseline

0102 remains the working audio baseline: Bluetooth factory restore plus MCU `0x84` was heard. Linux AUDIO produced only a blip. Continue offline comparison of that Bluetooth path with the Linux DAC path. Do not raise gain. PE2 and A5 stay undriven.

Linux `zcd_mcu_tx_name()` names the recovered host commands, including `0x9C` and `0x9E`. The receive parser names all 26 dispatch commands. Naming is not transmission.

Run the offline audit from `linux-zcd`:

```text
python3 tools/audio/audit_uart_inventory.py /path/to/spi-original.bin /path/to/extract-0102-return
```
