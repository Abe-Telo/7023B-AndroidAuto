# Remaining MCU and audio research after PR 20

Offline work against this radio's SPI backup, extracted factory modules and the saved 0102 return. No card write, MCU transmit, GPIO drive or gain change. Inventory coverage stays 64 direction-specific entries. Sustained Linux AUDIO tone FAIL stands. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card.

PR 20 holds the independent review of Codex `95ff11e` and `d7356b4`. Merge of that pull request was refused on this machine because the host holds the owner's git credentials rather than Cursor's. GitHub main was still `f3b9736` after that refusal.

## Factory UART send sites that are now closed

`app_root` slot `0x620` has 19 recovered sends: `0x82`, `0x92`, `0x96`, `0x97`, `0x99`, `0x9A`, `0x9B`, `0x9C`, `0x9E` and `0xA4`. None of those sites request `0xD0`, `0xD2`, `0xAA` or `0xB9`.

Desktop `D00C` has 19 recovered callers. Eighteen are the Bluetooth UI wrappers `0x85`–`0x93` and `0x95`. The last is the mute helper `0x84` at `D978`. Desktop still has the matching `0x83` immediate at `D914`. Init slot `0x620` sends `0x82`, `0x9A`, `0x98` and the excluded update selector `0x9F`.

Leftover immediates that look like `0xD0`, `0xD2`, `0xAA`, `0xA9`, `0xA4`, `0x9B`, `0x9C` or `0xB9` in `app_root`, desktop and init were retraced. Sites such as app `4C138` (`0xAA`), `3B66C` (`0xA9`), `64878` (`0xD0`) and desktop `03020` (`0xB9`) are printf line numbers, structure stores or other non-UART constants. UART_COM V7.33 still owns the builders. Application callers of ioctl 2 specials `0xD0`, `0xD2` and `0xAA` remain unrecovered. Missing callers do not prove the MCU rejects those opcodes.

## EQ, loudness and tone stay on AuxDevice

`app_root` has no `setting_eq.c`. The recovered setting files are display, keyboard, logo, menu, radio, steer, time, tips, wallpaper and `app_setting.c`. Language tables still name EQ modes and `Loud On` / `Loud Off`.

Factory EQ restore at `A3DF8` and the later path at `A93D84` read saved tone getters, then write desktop slots `0x608`, `0x60C`, `0x610`, `0x614` and `0x618`. Those slots issue AuxDevice ioctls 6, 7, 8, 14 and 15: input, bass, treble and the two fade fields. That is the recovered factory EQ apply path. It is not MCU `0xB9`.

Loudness uses desktop slot `0x61C`, which is AuxDevice ioctl 9. `A4684` reads getter `0x5FC` and applies that modifier. `A6E424` and `A6E438` select modifier 1 or 0 before the same slot. AuxDevice `E04` ORs `0x44` when the saved flag is 0 and `0x40` otherwise. Both live settings copies store flag 0 at record 10 byte 4. Factory media `0x49` therefore becomes `0x4D`, and Bluetooth `0x50` becomes `0x54`. UART_COM ioctl 17 still builds `0xB9`, and no UART_COM ioctl 17 caller was recovered.

## Metadata, steering and RX 13

Local `Title` / `Artist` / `Album` strings sit in file ID3 walkers at app `AEBB4` and desktop `1C288`. They do not assign RX `0x30` / `0x31` / `0x32` order. UART_COM stores those three receive commands at state `+0x50`, `+0x118` and `+0x1E0`, then posts an event. Recovered UART_COM ioctls 2 through 17 do not return those buffers. Keep personal text out of Git. A known-track capture is still required before assigning order.

Steering settings still send `0x9C` with stack payload 0 or 1, and the reset handler requests `0x9E` with payload 00 before saving the cleared nine-entry table. Saved 0102 RX `0x13` has 2931 frames. Payload byte 0 stayed 0, byte 1 was 0 or 1, and paired bytes 3–4 stayed 0. That is not a physical key map.

## Bluetooth versus Linux AUDIO

[Music message 0](MCU_STEERING_MUSIC.md) at `A65A10` selects source `0x49`, then requests slot `0x628` ON. The conditional call path at `A12380` requests ON first. `A1A4DC` selects `0x50` before testing local status for ON/OFF. Desktop source setter `D8408` writes AuxDevice ioctl 4, then attempts ioctl 9 if the initial handle opened. First-open helper `D8330` uses ioctl 1. AuxDevice `MIoctrl` at `0x104` compares ioctl through 15 and jumps with `ADDLS PC, PC, R1 LSL 2` at `0x124`. ARM reads PC as the instruction address plus 8, so ioctl 0 lands on table word `0x12C`, not `0x128`. With that offset, ioctl 1 goes `0x16C` → body `0x00` → `0xF20`, ioctl 4 goes `0x17C` → body `0x10` → `0xA00`, and ioctl 9 goes `0x22C` → body `0x60` → `0xE04`. Ioctl 0 and 3 return `-1`. That recount matches the existing mute-enable map. Counting the jump table from `0x128` without the ARM PC pipeline offset is what made desktop ioctl 1 and ioctl 4 look unmatched.

Saved 0102 logs:

| Path | AuxDevice source bytes | MCU | Result |
|---|---|---|---|
| Factory Bluetooth restore plus `0x84` | `0x50` then `0x54` | `0x84` completed | HEARD |
| Restore-only Bluetooth stages | same restore, no `0x84` | none | NOT HEARD |
| Linux AUDIO | raw `0x49` twice, no `0x4D` | `0x84` completed | blip only |

0100 already wrote `0x4D` without `0x84` and stayed silent. The missing factory modifier is a real software difference and is not by itself the silence cause.

Public PT2313 and TM2313 datasheets use the same audio-switch map: `0x49` is stereo 2, +7.5 dB, loudness on; `0x4D` is the same input with loudness off; `0x50` is stereo 1, +3.75 dB, loudness on; `0x54` is stereo 1 with loudness off. Nearby ZCD7106-C200S dump pages list TM2313 with YD7388 or TDA7388. Those pages are candidate inventories only. This radio's AuxDevice chip mark is unread.

The remaining Linux silence is still most consistent with the Allwinner headphone analog path not sustaining into the media stereo input, while Bluetooth analog on the other stereo input can reach the cabin after Aux restore and MCU `0x84`. Electrical levels were not measured.

## Public sources that do not assign this protocol

No public V129.49 UART dictionary was found. Nearby 4PDA and remont-aud dumps stay unmatched until platform, MCU, panel and flash match this radio. 4PDA post #5080 repeats the platform string `ZCD7106-6925C-V2.0` on a 7010B / V2.2 unit and reports failed boots from other dumps. Elektroda owner reports repeat CAR-KIT / V129.49 strings. ElektrodaBot claims of S32K144, Android, `dmcu.img`, ADB MCU dumps and a universal V129.49 package contradict this F1C200S Melis unit and stay unverified. JieLi HSC025A uses `7E … EF` at 9600. FYT / Canbox uses `2E` or `AA 55` frames. Function analogies such as play, next or title do not assign this radio's bytes.

## Still missing

1. MCU V129.49 firmware. No backup exists.
2. Live effects of Bluetooth `0x85`–`0x93`, `0x9C` and `0x9E`.
3. Whether `0x8F` redials, what `0x92` deletes, and which way `0x93` switches call audio.
4. Application callers of `0xD0`, `0xD2` and `0xAA`.
5. `0xB9` caller and band map. Do not guess gains.
6. RX `0x30`–`0x32` order, RX `0x16` / `0x17` live contents, and a live RX `0x1B` report.
7. Physical RX `0x13` / steering map.
8. PE2, A5 and amplifier wiring.
9. AuxDevice and amplifier chip marks.
10. Combined factory media `0x49` then `0x4D` together with qualified `0x84`. That combination is untested.

A later approved diagnostic, if one is built, should keep volume 20, keep PE2 observe-only, and change one factory media difference at a time, starting with factory media source `0x49` then ioctl 9 `0x4D` together with the already qualified MCU `0x84`. Do not send Abe to the car until a later write is approved.

Run from linux-zcd:

```sh
python3 tools/audio/audit_mcu_remaining.py "$SPI" "$SAVED"
python3 tools/audio/test_mcu_remaining.py
```
