# Factory steering and music review after PRs 20 and 21

SPI-only analysis plus saved logs. Hex offsets A, K, D and U refer to app_root, KEY_IC, desktop and UART_COM. Reproduce with `python3 tools/audio/audit_steer_music.py /path/to/spi-original.bin`. The audit checks selected instructions, two decompressed data sections and the theme. Control flow beyond those assertions was inspected by disassembly.

## TX 9D steering assignments

A8A134 loads 24 theme IDs from D24C0 in the second app_root section. A8AFB4 highlights index + 12, then A8AFE0 dispatches indices 0–8. Each branch calls A8A458 with the same key value independently recovered at E0A04340 in the second KEY_IC section. K170–210 searches those nine words. On match K19C–1A8 packs a big-endian 16-bit value and the matching index. U2704–2720 writes those three bytes. The MCU receives the index, not the application key constant.

| Index | Host key (hex) | Artwork | UI interpretation |
|---|---|---|---|
| 0 | 215 | PREV | Previous |
| 1 | 224 | MUTE | Mute |
| 2 | 216 | NEXT | Next |
| 3 | 20D | VDEC | Volume down |
| 4 | 26D | POWER | Power |
| 5 | 20C | VADD | Volume up |
| 6 | 218 | HUNGUP | Hang up |
| 7 | 217 | ANSWER | Answer |
| 8 | 223 | WHEEL_RESET | Unresolved. Indices 10 and 11 share this artwork. Index 8 calls the ordinary selector at A8BAF0. |

These are factory touch assignments. Physical wheel wiring, RX 13 bitmap order and live learned values are unresolved. K18C–198 selects the halfword at state +2 when below +6 and otherwise uses +4. A8A518–578 clears existing entries within ±5 of an input value on that comparison path. Units are unknown.

## TX 9C and 9E

* Steering window message 0 initializes resources then requests 9C with 1 at A8BDBC. Message 1 requests 9C with 0 at A8BE64. A8BC08 also requests 0. This supports a window lifecycle role. Other 9C sites exist. MCU behavior remains unknown.
* Touch 11 calls A8B29C, identified by the PC-relative reference at A8B2C8 to steer_reset_key() at A8B4B4. A8B324–350 clears fields at offsets 0 and 4 in nine eight-byte entries, calling A8A458 with zero. Zero is absent from the KEY_IC match table. This loop cannot be counted as nine 9D writes.
* A8B368 requests 9E with zero **before** A8B370 calls A8B114. That helper references __save_and_send_kpad_tbl() at A8B140, copies 72 bytes and can issue KEY_IC ioctl 22. KE0–2BC handles that copy and sorts locally. Touch 10 calls the separate OK handler A8B3A4, which can call A8B114 at A8B424 without that immediate 9E. A808AC and A85990 also request 9E in broader settings paths. Treat 9E as potentially state-changing. Its MCU effect remains unknown.

## Audio order

* A945E8 skips A94610 when the logo selector is zero, consistent with the saved config. The independent music handler compares message 0 at A65970, calls A656A4, then requests source 49 at A65A0C and ON at A65A1C. Messages 1 and 3 take OFF paths. The movie code also has the pair at A53658 and A53668.
* D8408 can return early without a handle. After ioctl 4 succeeds it caches the source. D8480–8484 reads the modifier flag and attempts ioctl 9 even on the ioctl 4 failure path, where the cache may be stale. The return alone cannot establish both writes. With successful setup and saved flag zero the expected sequence is 49 → 4D. D8FC still checks volume and inhibit before choosing 84 or 83.
* A12380 is conditional within call handling. A1A728 calls A1A4D4, which selects source 50 first, then tests local status C9F50. Values through 2 request OFF, higher values including Play (3) request ON. There is no universal ON-first order.
* Saved 0102 audio-commands.log shows initial analog readback CC068614, pre-play CC048414 and active CCE48414. The menu records the completed 84 write **before** player start. The DAC was off before playback and on during playback. The register changes do not measure an analog waveform.
* 0100 tested 4D without 84. 0102 tested 49 without the modifier and with 84. Neither establishes the outcome of 49 → 4D plus 84. The modifier changes bit 2, consistent with loudness on related chips. A different input is not established. Preserve volume 20 and the heard Bluetooth baseline. No hardware change or repeat was performed.
