# Factory Bluetooth command table

**Correction** — [Factory button traces](MCU_BT_UI_TRACE.md) supersede earlier Bluetooth action guesses here. Music previous/next use 8B/8A. Incoming answer/reject use 87/86.

Read-only decode, 2026-12-22 evening ET. No UART bytes were transmitted. Factory Bluetooth is the CAR-KIT module on `UART_COM`. It is not an ESP32 and not a Linux HCI controller.

Sources:

- `wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/mod/desktop.mod.sec0.dec`
- `wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/app_root.axf.sec0.dec`
- `wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/lang.bin`
- `wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/apps/theme.bin`
- `f1c200s-linux-zcd/output/mcu-re/uart_com/uart_com.drv`
- `app_config.fex`

Desktop Bluetooth wrappers are exported at `desktop.mod` slots `0x67c` through `0x70c`. `app_root` `app_bt.c` and `app_root_scene.c` call those slots.

## Link

| Item | Value | Confidence |
|---|---|---|
| Userspace device | `b:\USER\UART_COM` | VERIFIED. `desktop.mod` `0x88f8` |
| Open failure string | `open bt file handle failed!` | VERIFIED. `0x8940` |
| Frame | `55 AA \| length \| command \| payload \| checksum` | VERIFIED from `uart_com.drv` |
| Checksum | two's complement of the sum from `length` through payload | VERIFIED from `uart_com.drv` |
| Plugin `MIoctrl` | `0xE2800F24`. Plugin `r2` port: 0=`b:\BUS\UART0`, 1=`b:\BUS\UART1`, 2=`b:\BUS\UART2`. Plugin `r3` baud. Module `MOpen` is `0xE2800ECC`. | VERIFIED |
| Default baud when `r3` is 0 | 115200 | VERIFIED. literal `0xE2800E20` |
| UART index used at factory open | unrecovered | Userspace opens pass name and mode only. |
| Pins | UART0 PE0/PE1; UART2 PE7/PE8 | VERIFIED as SoC pinmux. Which UART `UART_COM` opens is unrecovered. |
| Linux HCI | none | VERIFIED. 0081 observe saw no HCI device. |
| Name / PIN | `bt_name=CAR-KIT`, `bt_pw=0000` | VERIFIED. `app_config.fex`, Product Info strings, and `app_root` fallbacks. |

## Initialization sequence recovered so far

1. `init` `0x540` calls desktop slot `0x670`, `bt_open` at `0x8680`. That helper sets an opened flag. It does not open `UART_COM`.
2. `app_root_scene.c` reads `product_para` / `bt_name`. On failure it uses the literal `CAR-KIT`.
3. It sends host `0x95` with that name string. Desktop slot `0x6d0`, wrapper `0x8bfc`.
4. It reads the source byte with ioctl 8, desktop slot `0x67c` at `0xbd84`. The returned value is discarded on this path.
5. A second path reads `bt_para` / `bt_name` and sends host `0x95` again.
6. A later config path at `0x8fd64` reads `bt_pw` and falls back to `0000`. That window stores the PIN locally. The UART command that applies the PIN is unrecovered.

Confidence: STRONG for the name send. PIN apply remains UNKNOWN. `bt_open` is VERIFIED as the init caller of slot `0x670`.

## Generic send format

Most Bluetooth host commands use desktop helper `0xD00C`, which opens `UART_COM` with mode `r+` and calls ioctl 2. Desktop also opens the same device for ioctl 13 and ioctl 15. Ioctl 15 reprints and reapplies the stored baud.

Ioctl 2, `uart_com` `0xE28019B8`:

- `r2` is the command byte.
- `r3` is a pointer. If `r3` is 0, the payload byte is 0. Otherwise the driver uses the first payload byte, except for the counted builders below.
- Commands other than `0x81`, `0x8D`, `0x95`, `0x9B`, `0x9D`, and `0x9F` use the generic builder `0xE2801564`.
- That builder writes `55 AA 01 | cmd | payload | checksum`.

Special builders:

| Command | Builder | Payload | Confidence |
|---|---|---|---|
| `0x8D` | `0xE2801314` | up to 30 bytes from the caller pointer | VERIFIED as counted send |
| `0x95` | `0xE28013B8` | string length from the caller pointer, max 20 | VERIFIED as counted send |
| `0x81` | archived V5.17 `0xE2801310` | Archived V5.17 ioctl 2 returns without a send. Direct V7.33 dispatch reaches `0x2318`, reduces the value modulo 9, and calls the writer at `0x2394`. A writer call is not proof of delivery or hardware safety. Do not send `0x81`. | VERIFIED as driver-specific |

## Host commands

Computed frames below were not transmitted. Payload-0 frames use length 1 and payload byte `00`.

| Direction | Command | Payload | Frame | Source | Meaning | Confidence |
|---|---|---|---|---|---|---|
| host to MCU | `0x85` | `00` | `55 AA 01 85 00 7A` | desktop `0x8994`, slot `0x688` | UNKNOWN. UI sends it when a local state is 5 or 6. | STRONG that the bytes are used |
| host to MCU | `0x86` | `00` | `55 AA 01 86 00 79` | desktop `0x89b4`, slot `0x68c` | UNKNOWN. UI sends it when a local state is 4 or 7. | STRONG |
| host to MCU | `0x87` | `00` | `55 AA 01 87 00 78` | desktop `0x8974`, slot `0x684` | UNKNOWN. UI sends it when a local state is 4 or 7. | STRONG |
| host to MCU | `0x88` | `00` | `55 AA 01 88 00 77` | desktop `0x8b28` if ioctl 8 source != 5; `0x8b68` if source == 5. UI `0x17b08` reads slot `0x67c`. | UNKNOWN. Source-gated pair. Theme has play/pause art. That mapping is not proven. | STRONG that the bytes are used |
| host to MCU | `0x8A` | `00` | `55 AA 01 8A 00 75` | desktop `0x8bc8`, slot `0x6c8` | UNKNOWN. UI handler `0x17a44` requires local state 4. Theme has hangup art. That mapping is not proven. | STRONG |
| host to MCU | `0x8B` | `00` | `55 AA 01 8B 00 74` | desktop `0x8ba8`, slot `0x6c4` | UNKNOWN. UI handler `0x17a44` requires local state 4. Theme has answer art. That mapping is not proven. | STRONG |
| host to MCU | `0x8C` | one keypad byte | `55 AA 01 8C 31 42` for ASCII `1` | desktop `0x8a14`, slot `0x694`; keypad handlers `0x164f4` through `0x17108` | Send one keypad character. Handlers store `0`-`9`, `+`, `#`, `*` into buffer `0xd3250`, send `0x8C`, then clear that buffer with helper `0x12720`. Mode 7 is required. | STRONG as keypad send. Hands-free DTMF use is PARTIAL. |
| host to MCU | `0x8D` | caller buffer, max 30 | not a fixed frame | desktop `0x89f4`, slot `0x690`; helper `0x127c0`; list handlers `0x17e18` / `0x17fa4` | Counted string send. List handlers copy a selected item, then send `0x8D`. | STRONG as counted send. Dial-from-list use is PARTIAL. |
| host to MCU | `0x8F` | `00` | `55 AA 01 8F 00 70` | desktop `0x89d4`, slot `0x698`; helper `0x127c0` | UNKNOWN. Sent when two local flags are 0. | STRONG |
| host to MCU | `0x90` | `00` | `55 AA 01 90 00 6F` | desktop `0x8a74`, slot `0x6a4` | UNKNOWN. Sent when mode is at least 2. | STRONG |
| host to MCU | `0x91` | `00` | `55 AA 01 91 00 6E` | desktop `0x8ab4` / `0x8ad4` / `0x8af4` | UNKNOWN. Three wrappers selected by a local byte 0, 1, or 2. Theme has previous/next art. That mapping is not proven. | STRONG |
| host to MCU | `0x92` | `00` | `55 AA 01 92 00 6D` | desktop `0x8a94`, slot `0x6a8` | UNKNOWN. `app_bt` sends it near a `%02d` timer display. | STRONG |
| host to MCU | `0x93` | `00` | `55 AA 01 93 00 6C` | desktop `0x8a34` / `0x8a54` | UNKNOWN. Two wrappers. | STRONG |
| host to MCU | `0x94` | `00` | `55 AA 01 94 00 6B` | `uart_com` receive `0x14` | UNKNOWN. Driver sends this when the stored source becomes 3. Mode is not the trigger. | STRONG |
| host to MCU | `0x95` | name string | `55 AA 07 95 43 41 52 2D 4B 49 54 79` for `CAR-KIT` | desktop `0x8bfc`, `app_root` `0xbc2c` / `0xbd74` / `0xbdf0` / `0xbe04` | Set Bluetooth name | VERIFIED as the name send |
| host to MCU | `0x83` | `00` | `55 AA 01 83 00 7C` | `dsk_volume.c` `0xD8FC` | mute or zero candidate | STRONG indication. Behavior not established. Do not transmit. |
| host to MCU | `0x84` | `00` | `55 AA 01 84 00 7B` | `dsk_volume.c` `0xD8FC` | unmute candidate | STRONG indication. Behavior not established. Do not transmit. |
| host to MCU | `0x0F` | payload 0 | `55 AA 01 0F 00 F0` | `uart_com` receive `0x12` handler `0xE280069C` | UNKNOWN. Sent only after receive `0x12` and a timing check. Not an `MOpen` handshake. | STRONG that the bytes are used |
| host to MCU | `0xA8` | 5-byte ioctl 16 payload | not a fixed frame | ioctl 16 builder `0xE28015D8`; `app_root` `0x9F4` | UNKNOWN. Length 5, command `0xA8`. | VERIFIED as the ioctl 16 send |

Sample `0x8C` frames, not transmitted:

| Key | Frame |
|---|---|
| `0` | `55 AA 01 8C 30 43` |
| `1` | `55 AA 01 8C 31 42` |
| `#` | `55 AA 01 8C 23 50` |
| `*` | `55 AA 01 8C 2A 49` |
| `+` | `55 AA 01 8C 2B 48` |

## Receive path

Receive buffer layout after `55 AA`: `[0]=length`, `[1]=command`, `[2]=payload[0]`. Confidence VERIFIED from the `uart_com` parser.

| Receive | Handler | What the code does | Confidence |
|---|---|---|---|
| `0x14` | V7.33 `0xE2801608`. Historical V5.17 analysis used `0xE280082C`. | V7.33 stores payload byte 0 and byte 1, exposes them through ioctl 8 and ioctl 9, and sends host `0x94` when the stored state becomes at least 3 from a previous state below 3. Numeric state names stay unassigned. | VERIFIED on V7.33 |
| `0x15` | V7.33 `0x16C4`. Historical V5.17 analysis used `0xE280089C`. | length must equal `payload[0]+2`; copies up to 30 counted bytes into the first status buffer, ioctl 10 | VERIFIED on V7.33 |
| `0x19` | `0xE2800AD8` | copy up to 30 payload bytes into the second status buffer, ioctl 11 | VERIFIED |
| `0x1D` | `0xE2800B68` | copy 6 payload bytes. ioctl 14 later returns 6 bytes. | VERIFIED as a 6-byte report |
| `0x1F` | `0xE2800BEC` | print six payload bytes. Driver string `CMD_BT_MAC_ADDR`. Store the same six bytes. | VERIFIED as MAC report |

`app_bt` compares the ioctl 9 mode byte with 1, 2, 3, 4, 5, 6, and 7. Factory English strings include `No Connection`, `Connection`, `Play`, `Call In`, `Call Out`, and `Speaking`. Those numeric modes are not yet named.

## Volume, mute, and pairing UI

`lang.bin` has `bt name:`, `bt password:`, `Bluetooth volume`, and `BT volume`. Factory `app_config` has `bt_volume=25`. `init` reads `bt_min` and `bt_max`. Those are stored settings and UI labels. The UART command that applies Bluetooth volume is unrecovered. The UART command that applies the PIN is unrecovered.

Host `0x83` and `0x84` remain unsent.

## Still UNKNOWN

- Factory UART index
- PIN apply command
- Named meanings for connect, disconnect, A2DP play/pause, AVRCP next/previous, and hands-free answer/hangup
- Bluetooth volume command
- Numeric mode names

Do not transmit any command from this table until Abe names the exact bytes and those bytes are technically verified.

## 2026-12-26 V7.33 0x9B and 0xA4 note

Direct V7.33 ioctl 2 compares `0x9B` at `0xFC` and uses builder `0x2640`, which copies two payload bytes. The recovered factory caller sends little-endian `0x010B`. `0xA4` has no special compare and uses generic builder `0x27EC` with payload 0. Both stay unsent. See `FACTORY_D0_9B_A4.md`.
