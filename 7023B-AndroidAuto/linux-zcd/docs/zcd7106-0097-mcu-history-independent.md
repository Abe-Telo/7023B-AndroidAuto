# Independent MCU history and save-repair verification, 2026-12-27

This offline pass independently checked Codex commits `aa6c423`, `cbb9edc` and `c94ffc8` against the saved 0096 MCU capture, extracted factory firmware, saved logs, and the public sources named in the request. No card write, MCU transmit, GPIO write, gain change or car boot occurred. Last cabin result remains 0096 NOT HEARD. Installed 0097 has not been booted.

## Commit checks

`aa6c423`: `tools/mcu/review_rx_history.py` and `test_rx_history.py` replay a copied `mcu-svc-rx.bin`. Three fixtures passed. The saved 0096 file SHA-256 is `98f5e398f4986385a6753b210e113c641b8e777f395cff98833f99729cf4ed94`, 48604 bytes. An independent parser that does not import the Codex review module reconstructed 4955 frames, 0 bad checksums, 0 skipped bytes and 0 tail bytes. Counts: `0x12` 1548, `0x13` 1541, `0x14` 75, `0x19` 2, `0x33` 894, `0x34` 895.

`cbb9edc`: `zcd-ram-init.c` now fails closed when the RAM results directory or `/var/log` is unavailable, and `save_child_error()` treats fork failure, `waitpid` failure, `EINTR` retry, abnormal termination and nonzero child status as save failure. Host mock `save child checks passed`. Host `--host-test` still reports RAM pid 1, data-only SD mounts, and SAFE TO REMOVE only after detach. Finish host tests still print SAFE TO REMOVE and the two-second factory reboot hold. ARM compile with warnings as errors passed. The previous path could skip the copy or ignore `fork()<0` and still continue toward SAFE TO REMOVE. No evidence shows that rare defect on 0096. Installed 0097 already has its primary menu save.

`c94ffc8`: the receive-correlation notes match the 1540/1540 count and the 0x33/0x34 minute-second counts. Two interpretations need correction, recorded below.

## 0x13 payload[2]

Independent reconstruction confirmed every testable 0x13 `payload[2]` equals raw `frame[6]` of the immediately preceding frame, indexing the first `0x55` as zero:

- previous `0x12` length 8: 889/889
- previous `0x34` length 2: 591/591
- previous `0x14` length 2: 59/59
- previous `0x19` length 11: 1/1
- total 1540/1540, zero mismatches
- first captured 0x13 has no predecessor; its `payload[2]` is `0x01`

Example: previous `55 AA 02 34 01 0B BE`, following `55 AA 05 13 00 01 BE 00 00 29`.

Other 0x13 payload positions do not systematically equal the previous same index. Other commands do not systematically repeat previous `byte[6]`. The pattern is specific to 0x13 `payload[2]`.

Factory V7.33 receive `0x13` at `0x1518` stores `payload[0]` at system-state `+0`, flag bits from `payload[1]`, `payload[2]` at `+6` (`0x1584`), and `payload[3:4]` as `paired_key_map` at `+46`. Saved 0096 logs show `key_raw=0x00`, `flags=0x01` and `paired_key_map=0x0000` on every 0x13 report. Keep `payload[3:5]` as the separately established `paired_key_map`. Do not treat `payload[2]` as amplifier status, a key event, power state or independent telemetry. The factory store at `+6` does not make the captured values independent of the previous frame.

`app_root` loads the shared UART pointer, adds 8, then reads `+6`, which is system-state `+14`. That path compares ASCII `0`-`9`, `#`, `*` and `+`. It is not a consumer of 0x13 `payload[2]`. UART ioctl 11 copies 30 bytes from state `+8`, covering `+14` and excluding `+6`, `+46`, `+76` and `+78`. No UART `ldrh` of `+76` or `+78` was found. KEY_IC `0x1874` reads a receive-event buffer, not UART state `+6`. A factory consumer of the stored `+6` byte remains unidentified.

## 0x33 and 0x34

All 895 `0x34` pairs fit binary minutes and seconds. Zero invalid second fields. Adjacent `minutes*60+seconds` steps: 449 unchanged, 443 advanced one second, 1 decreased one second, 1 reset by 370 seconds. `0x33` values: `06 0B` 605 frames, `06 0A` 289 frames.

Corrected 0096 timeline, log clock:

- `00:00:13` first `0x34` is `01:11` while `0x33` is `06:11`. MCU wall clock at that moment is not this counter.
- Linux tone starts at menu `AUDIO START`; `0x34` is already `01:19` at `00:00:21`.
- `00:04:44` last `0x34` `05:42`, then first `0x14` `02 05`.
- `00:04:55` `0x34` resumes at `05:43`, continues through `00:04:57`, then another gap until `00:05:05` still `05:43`.
- `00:05:33` `0x34` `06:11`, then `0x33` `06:10`, then `0x34` `06:10`, then `0x34` `00:00`.
- `00:07:57` last `0x34` `02:17`.

Codex's statement that 0x34 reports pause from `00:04:44` to `00:05:05` is too coarse. The first resume is `00:04:55`.

V7.33 `0x33` handler `0x1B6C` and `0x34` handler `0x1B98` require a nonzero length and store big-endian halfwords at system-state `+76` and `+78`. `0x30`–`0x32` copy counted buffers. `app_root` `0x33684`/`0x33688` read `+76`/`+78` from `r4` loaded by a callback, not from the shared UART pointer used for `paired_key_map`. That site is not a confirmed 0x33/0x34 consumer. No `%02d:%02d` media formatter tied to these fields was found. `app_root` `%02d:%02d:%02d` hits are clock or debug strings.

The counters are a strong duration/position hypothesis. They do not prove audible playback, an active amplifier, or a specific physical source. The MCU continues to emit these reports while Linux runs from SD. Whether an MCU media source owns the cabin path, and whether factory software sends a source-ownership command when switching Bluetooth and SoC audio, remain unverified. Saved 0096 RX still has no host `0x82`/`0x83`/`0x84`/`0x98`/`0x99`/`0x9A` frames.

## Amplifier, PE2 and A5

No new enable circuit was identified. Factory start still raises PE2, standby and shutdown lower it, restore raises it unless cached source `0x43`. Mute `0x83`/`0x84` stay separate from `0x82`/`0x98`/`0x99`/`0x9A`. `0x9B`, `0xA4` and `0xD0` remain unresolved. AuxDevice source `0x50` is not MCU command `0x50`. Installed 0097 DTB still has no PA GPIO. Nearby inventories name TM2313 and YD7388/TDA7388-class parts. Those marks remain unread on this unit. Keep the internal speaker amplifier distinct from harness A5. Do not configure a guessed PA GPIO, drive PE2 or A5, or transmit MCU bytes.

## Public sources

4PDA post #5080 reports a 7010B, `ZCD7106-C200S-MAIN-V2.2 2022.04.02` or `ZCD7106-6925C-V2.0`, and attachment `ZCD7106-C200S-MAIN-Vx.x.rar` 11.93 MB. Direct attachment fetch returned HTTP 403. No legitimate public mirror of those bytes was obtained. Elektroda topic 3811563 post 7 reports MCU V129.49 on `ZCD-7105-6925`. Topic 4127043 post 1 reports MCU V129.49 on AMOYJETBIT MCX-2715. Post 2 of that thread is ElektrodaBot and is not technical evidence. Nearby V2.0 and V2.2 inventories are not this radio until platform, MCU, panel and flash match. sumotoy PT2313 muted init writes `0x00`; factory UI 0 writes `0x3F`. Do not import that library. No third-party firmware was installed.

## 0097 readiness

Installed 0097 remains sufficient for tomorrow's first observation. It already has the native two-second PCM watcher, first-running register capture, hardware and application pointer evidence, player error logging, HEARD / NOT HEARD preservation, MCU receive capture, PE2 observation, protective mute, diagnostic result saving, safe removal and factory reboot. Do not rewrite the card for the polling-window correction or the secondary save repair alone.

A separate offline candidate with the save repair is `output/0097-offline-savefix`, initramfs `4D3F6B04BC9FD4DBCCBF4CCF601AD3C710DF332D51E7319B7C6521BF9730A3E7` (5005835 bytes), init `18B3642D61586368E08789162E72170560FB0C533747A5212C1448FE24B1E304`, boot script `44F5195D228C6AA0B1DC2AD727489DED9BA9E9AFD861F9B7332AB8E9177636BB` (19434 bytes). `PREDEPLOY_0097_OK`, unpacked 10820805. Preserve installed `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` and previous repair `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711`. After the car test, run `python3 tools/mcu/review_rx_history.py PATH_TO_COPIED_BIN` on a local copy of the returned `mcu-svc-rx.bin`. Keep personal Bluetooth payloads private. Do not write this candidate until Abe approves that write.

SPI backup hash remains `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.
