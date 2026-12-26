# ZCD7106 0096 functional hardware integration

Prepared offline 2026-12-25 after Abe's 4:09 PM ET 0095 observations. Repaired and rebuilt 2026-12-26 after the Codex review. The card still holds 0095. 0096 is not installed.

## 0095 physical results

- Live reverse-camera picture works. Camera hardware PASS.
- Volume knob works both directions. Direction is reversed.
- Cabin sound is still not working.
- Volume diagnostic displayed MUTE.
- UART2 `ttyS2` at 460800 captured 33 factory `55 AA` frames, all checksum OK, 0 framing errors.

## 0096 changes

- Knob invert: clockwise increases volume, counterclockwise decreases volume.
- Default operational state is unmuted at volume 20.
- Volume changes apply headphone volume and AuxDevice volume. DAC Playback Volume stays held at 20.
- Touch MUTE/UNMUTE while knob-push detection remains unresolved.
- Protective mute remains during audio init, source switching, and shutdown.
- Persistent MCU service on UART2 at 460800, with frame validation, receive dispatch, logging, and gated transmit.
- AUDIO is unmuted playback at volume 20, not a repeat of 0093 factory startup or 0095 no-tone investigation.
- Camera preview is the preserved 0095 TVD path.
- MCU `0x83`/`0x84`/`0x0F` stay unsent.

## Repair integration

- Codex `b4dd0db` and `302fdc8` are integrated.
- MCU replay streams past 4096 bytes and does not append to raw evidence.
- UART capture flushes each read and drains remaining bytes on shutdown.
- Baud and 8N1 are verified. `0x14` BT state and call state are logged, with legacy source/mode labels kept. `0x15`/`0x19` status remain logged.
- MCU and Bluetooth windows require fresh checksum-valid frames.
- Audio init, register readback, playback, mute, and shutdown failures are recorded.
- Volume zero silences output. Only Linux `KEY_MUTE` toggles panel mute.

## Offline hashes

- Initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes)
- Boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes)
- Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`
- Predeploy `PREDEPLOY_0096_OK`

Superseded hashes include initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes) and boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes). Timestamp-bug hashes initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0` (4723407 bytes) and boot script `40BE3A3D9C6AE50D1DC58D33AED44D8C65CDB948C1127CDEEFA9701775A36886` (19434 bytes) are superseded. Earlier 0096 hashes remain historical.

## Gain separation

- DAC Playback Volume is held at 20. UI volume does not drive it.
- Headphone Playback Volume and AuxDevice volume follow the UI volume within the existing ceiling of 30.
- After a successful init, ordinary live AuxDevice volume changes write the factory ioctl 5 volume byte only. Mute or volume zero invalidates that cache so the next positive unmuted request restores all speaker channels.
- Codec register and mixer snapshots are recorded before playback, during playback, and after shutdown.
- PE2 `PE_CFG0`, `PE_PULL0` and `PE_DAT` are logged observe-only before and during audio tests. Those registers are not written.
- Software playback success, codec configuration, electrical output, and cabin audibility stay separate. Electrical output is unmeasured.

## Remaining problems

- Cabin audio remains FAIL. Repaired 0096 has not been booted.
- Bluetooth integration is unverified. Clock-only UART activity proves receipt only.
- MCU `0x83`/`0x84`/`0x0F` are recovered and unsent. Hardware effect is unverified.
- A5 remains undriven. PE2 remains undriven. A3 KEY remains unverified.
- Steady-state factory DAC and headphone settings remain unresolved. Gain was not raised.

SPI and MCU were not written. The card was not written.

## Snapshot timing repair

The previous during-playback snapshot raced asynchronous tinyplay startup. The menu now starts the player, waits up to 600 ms for a live player, ALSA `RUNNING` state and an advancing hardware pointer, then records the during-playback snapshot. A later during-sustained snapshot is taken if the player is still alive. If PCM status or hardware position is unavailable, the log records that limitation. Process existence or a delay alone is not treated as confirmed playback. PE2 reads remain observe-only.

## 2026-12-26 independent Codex 1817df3, b5c0438, 9f27352 and 54c9cc3 review

Codex commits `1817df3`, `b5c0438`, `9f27352` and `54c9cc3` were reviewed against the immutable SPI backup, extracted factory firmware, saved captures and the current Linux 0096 sources. Codex stated that those commits applied cleanly against local main `73a7941`. The merge-base is `9ff656a`. Main later added the 0096 snapshot-timing repairs, so the Codex audio script was merged by hand onto that timing-repaired file.

Mute restoration: `plan-mute` writes master `0x3F` and speaker bytes `0x9F`/`0xBF`/`0xDF`/`0xFF`. The previous live path left `audio.auxinit` set, so unmute selected `plan-vol-only` and restored only the master byte. 0096 now invalidates that flag before protective mute and live mute. The first positive unmuted request uses the full factory plan. Later ordinary volume changes stay master-only. Software unmute remains separate from cabin sound. This can explain silence after mute or volume zero. It does not explain the original first-play cabin silence.

Balance and fade: factory AuxDevice `0xD4C` combines the two settings and `0xBC8` doubles raw steps below 15, saturating at 31 from 15 upward. The old Linux helper mismatched 960 of 961 valid combinations. The repaired helper matches all 961. Centered 15/15 still writes `0x80`/`0xC0`/`0xA0`/`0xE0`. Physical speaker assignments remain unverified.

UART: direct MINFS `uart_com.drv` is V7.33, packed 8468 bytes, decoded 18068 bytes, SHA-256 `95586AFB4AF026E52C415D940B086B3B096E873F3080E809EFDAC7F8708F787E`. Archived `uart_com.rar` holds V5.17, ELF 18408 bytes, CRC32 `1EF6E1EE`, SHA-256 `41130DFD8A4CB8B485D21608C72C8F3EC4175B392564C47366C11994988FA79B`. V7.33 is the primary static reference. Neither host driver is MCU V129.49 firmware. No MCU firmware backup exists.

Startup: `shell.zgj` entry `0xABC` requests UART_COM with port 2 and 460800 before `startx`. The EPOS path reaches V7.33 plugin entry `0x1F2C`, selects `b:\BUS\UART2`, keeps a nonzero baud, and falls back to 115200 only when the baud argument is zero. This is static factory evidence. It agrees with the 0095 UART2 460800 observation. It does not measure the executed factory boot.

MCU receive: V7.33 clock retry comparison is 20; archived V5.17 comparison is 5. Do not convert ticks to seconds. Do not send `0x0F`. Receive `0x13` stores `paired_key_map` from payload bytes 3 and 4. Receive `0x14` payload bytes are BT state and call state. The `0x94` branch requires previous BT state below 3 and new state at least 3. Receive `0x1B` reaches `app_root` `mcu_ver` through KEY_IC ioctl 19. Log the raw word. Extra receive branches `0x30`–`0x34`, `0x40`–`0x42` and `0x50` were inspected and not assigned amplifier meanings.

Amplifier: desktop inhibit and app_root mute/enable paths do not drive PE2. Ioctl success is not UART delivery or a physical amplifier action. PE2, A5 and MCU amplifier ownership remain unresolved.

Passive parser logs raw version, BT state, call state, key-event presence, flags, paired steering bitmap, unknown valid receive-command counts, frame length and timestamps. Invalid checksums do not update decoded state. An independent scan of 44 unique saved binary inputs found 33 valid `0x12` frames and no physical `0x13`, `0x14` or `0x1B` report. Codex reported 12 inputs from a narrower log set. New fields have synthetic validation only.

Current offline 0096 hashes: initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes), boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded timestamp-bug hashes: initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0` (4723407 bytes), boot script `40BE3A3D9C6AE50D1DC58D33AED44D8C65CDB948C1127CDEEFA9701775A36886` (19434 bytes). Earlier hashes remain historical. Do not write the card until Abe approves that write.

## 2026-12-26 timestamp freshness and V7.33 receive review

The previous packaged menu counted only `MCU RX cmd=` lines, while the MCU service logs `MCU RX time=... cmd=...`. Replay of the 429-byte 0095 capture produced 33 timestamped clock reports. The old matcher counted 0. The repaired menu counts timestamped, unknown-time and legacy valid reports, ignores bad checksums, and still requires a live service PID and increased raw-byte count.

Passive decoding now covers V7.33 receive `0x30`–`0x34`, `0x40`–`0x42` and `0x50`. File records, the MCU service and the listen-only helper skip a whole checksum-valid frame. No new transmit path was added. Host `0x81`, `0xA9`, `0xAA`, `0xD0` and `0xD2` stay unsent. PE2 stays observe-only.

Same-day rebuild superseded initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes) and boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes). Those earlier hashes came from the first timestamp-repair package. The later rebuild kept the same repaired menu and MCU binaries.

Same-day rebuild superseded initramfs `13FA1D9ABBA2FA27FA025F024F14462D07B751D4D65BEE098F06E45FDFBCB405` (4725445 bytes) and boot script `775B0AF7C62E84702B6BF5646698B74AB622C47346E88C73010F51270096417E` (19434 bytes). Those earlier hashes came from the first timestamp-repair package. The later rebuild kept the same repaired menu and MCU binaries.

## 2026-12-26 factory D0, 0x9B, 0xA4 and FM ioctl review

Independent review found no new 0096 implementation defect. Factory `0x9B`, `0xA4` and `0xD0` stay unsent. 0096 hashes are unchanged. Do not write the card until Abe approves that write. See `FACTORY_D0_9B_A4.md`.
