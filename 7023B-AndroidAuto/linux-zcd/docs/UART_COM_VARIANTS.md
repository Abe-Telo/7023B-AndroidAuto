# Factory UART_COM variants and startup

Static offline evidence from the immutable SPI backup. Neither host driver is MCU V129.49 firmware. No MCU firmware backup exists. Offsets below are section-relative to `0xE2800000` unless noted.

## Two host UART drivers in this backup

| Evidence | Direct MINFS driver | RAR member |
|---|---|---|
| Filename under `drv` | `uart_com.drv` | `uart_com.rar` containing `uart_com.drv` |
| Size | 8,468 bytes packed, 18,068 bytes decoded executable section | 18,408-byte ELF |
| Identification | `V7.33` at `0x208C`, `ePDK.mod`, plugin entry `0x1F2C` | `V5.17` ELF matches archive size and CRC32 `1EF6E1EE` |
| SHA-256 | decoded section `95586AFB4AF026E52C415D940B086B3B096E873F3080E809EFDAC7F8708F787E` | ELF `41130DFD8A4CB8B485D21608C72C8F3EC4175B392564C47366C11994988FA79B` |
| Clock handler / retry comparison | `0x1484` / 20 | `0x658` / 5 |
| Bluetooth state handler | `0x1608` | historical `0x82C` analysis |

V7.33 is the direct factory file requested by recovered `shell.zgj`. Use V7.33 as the primary static reference. Keep V5.17 addresses as historical and comparative evidence. A live factory boot trace of the loaded module is not available.

## V7.33 receive fields

- Dispatch at `0x1244` indexes commands `0x0F`–`0x1B`. Additional branches exist for `0x30`–`0x34`, `0x40`–`0x42` and `0x50`. Those are code paths, not observed packets.
- Receive `0x12` still handles clock fields. The conditional host `0x0F` path checks helper `0xFE4`, elapsed ticks greater than 100, and a count below 20. Helper `0xFE4` is nonzero when the tick value is at least 3000 and the state flag is zero. Do not convert ticks to seconds without the factory timebase. Do not send `0x0F`. The clock stream alone does not establish an amplifier handshake.
- Receive `0x13` updates status even when the key byte is zero. A zero key skips key-event construction. Key 1 maps to event value `0x80`. Payload byte 2 is stored at system-state offset 6. Payload bytes 3 and 4, zero-indexed, form the big-endian `paired_key_map` stored at system-state offset 46. `app_root` `0x8A81C` reads that field in steering settings. Unknown status bits are not amplifier controls. On saved 0096, every testable `payload[2]` equals the preceding raw `frame[6]`. Do not treat that captured field as independent mute, key, amplifier or power telemetry.
- Receive `0x14` payload byte 0 is logged as `bt state` and byte 1 as `call state` from strings at `0x1984` and `0x1970`. Ioctls 8 and 9 return those bytes. The call-state change is tested first. The `0x94` branch requires a previous BT state below 3 and a new state of at least 3. Numeric Bluetooth state names are not assigned.
- Receive `0x1B` copies the command and six bytes. Registered KEY_IC callback `0xE0A01238` is stored by UART_COM ioctl 1 at offset `0x818`. KEY_IC `0x1320` stores event bytes 1 and 2. KEY_IC ioctl 19 returns the big-endian pair. `app_root` opens `b:\INPUT\KEY_IC` and uses ioctl 19 at `0xBA80`. Log the raw word. Do not assume the display encoding of V129.49. Do not request a version response.

## Extra receive branches

Offline inspection only. No interpretation beyond the recovered stores.

- `0x30`, `0x31` and `0x32` skip the copy when the frame length byte is zero. Otherwise they copy payload byte 0 and the following bytes, capped at 200, into separate driver buffers.
- `0x33` and `0x34` also require a nonzero length. Each stores one big-endian halfword from payload bytes 0 and 1 at system-state offsets 76 and 78.
- `0x40` stores four big-endian halfwords from successive payload pairs.
- `0x41` stores four big-endian halfwords and clears bit 15 of each stored value.
- `0x42` stores payload byte 0, then walks a 30-entry table and writes table-derived bytes. That loop is not a Bluetooth-state decode.
- `0x50` stores a big-endian pair and updates bit 0 of the paired-key status byte.

None of these branches is classified as amplifier, A5, or AuxDevice control.

## Startup path

- `shell.zgj` entry `0xABC` requests `\drv\uart.drv` at `0xAD0`, `\drv\uart_com.drv` at `0xAEC`, and `\drv\key_ic.drv` at `0xB08`.
- UART_COM arguments are R1=2, R2=460800 from literal `0xC08`, R3=1.
- AuxDevice and FM requests follow before `C:\startup.esh`, which contains `startx`.
- EPOS SVC `0xE00` reaches `0x159AC`, then `0x15964`, `0x15644`, `0x11B64`, and V7.33 plugin entry `0x1F2C`.
- Port 2 selects `b:\BUS\UART2`. A nonzero baud survives at `+0x81C`. Zero selects 115200. The receive thread entry is `0xE280100C`.

This is static factory evidence. It agrees with the 0095 physical observation of UART2 at 460800. It does not measure the executed factory boot.

## Mute, standby, and the amplifier

Desktop slot `0x64C` reaches `0xB5F8`, which stores a software inhibit flag. `app_root` `0x5D6C` sets that flag before requesting mute. `0x5DCC` clears it before requesting enable. Those paths do not directly manipulate PE2.

V7.33 ioctl 2 enters `0xBC` and the generic path at `0x194`. Helper `0x27EC` calls `0x214C`, which checks the UART handle. The ioctl path can set success at `0x15C`. A successful ioctl return does not establish UART delivery or a physical amplifier action.

Independent mechanisms remain: SoC PE2 output, MCU `0x83`/`0x84` requests, and AuxDevice master plus speaker attenuation. PE2, A5, and MCU amplifier ownership remain unresolved. Do not drive PE2 or A5. Do not transmit.

## Linux diagnostic changes

After a full speaker mute, a retained `audio.auxinit` flag selected a master-only update. Mute writes master `0x3F` and speaker bytes `0x9F`/`0xBF`/`0xDF`/`0xFF`. Master volume alone does not restore those channels. 0096 now invalidates the flag before protective mute and live mute. The first positive unmuted request uses the full factory plan. Later ordinary volume changes stay master-only. This can explain silence after mute or volume zero. It does not explain the original first-play cabin silence.

Factory AuxDevice `0xD4C` combines balance and fade. `0xBC8` doubles each raw step below 15 and saturates at 31 from 15 upward. The repaired helper matches all 961 valid combinations. Centered 15/15 still writes `0x80`/`0xC0`/`0xA0`/`0xE0`. Physical speaker assignments remain unverified.

The passive parser logs raw MCU version, BT state, call state, key-event presence, raw flags, paired steering bitmap, unknown valid receive-command counts, frame length and timestamps. Invalid checksums do not update decoded state. No acknowledgment is generated.

0095 captured clock frames only. Saved 0096 adds physical 0x13, 0x14, 0x19, 0x33 and 0x34 reports. Neither capture establishes a 0x1B version response.

Run `python3 tools/mcu/review_rx_history.py PATH_TO_COPIED_BIN` on a local copy of mcu-svc-rx.bin. On 0096 (SHA-256 98f5e398f4986385a6753b210e113c641b8e777f395cff98833f99729cf4ed94), every testable 0x13 payload[2] equals the preceding raw frame[6], indexing the first 55 as zero. The first report has no captured predecessor. All 1540 remaining comparisons match, including 889 clock month bytes, 591 0x34 checksums, 59 0x14 checksums and one 0x19 payload byte. This is consistent with a reused transmit buffer. It does not prove the MCU implementation. Avoid treating this field as independent mute or key telemetry. Keep raw logs private.

All 895 0x34 pairs fit binary minutes and seconds. In that interpretation 449 steps repeat, 443 advance one second, one steps back one second and one resets by 370 seconds. At log 00:05:33 the sequence goes 6:11 to 6:10 to 0:00 while 0x33 switches from 6:11 to 6:10. At 00:04:44 the last 0x34 is 5:42 and the first 0x14 appears. 0x34 resumes at 5:43 at 00:04:55, continues through 00:04:57, then gaps again until 00:05:05 still 5:43. This supports a duration/position hypothesis. Neither the media source nor an electrical amplifier state is established. These reports already progressed before the Linux tone. Factory stores the two halfwords at system-state offsets 76 and 78. A confirmed application consumer of those stored fields is still missing. See `linux-zcd/docs/zcd7106-0097-mcu-history-independent.md`.
