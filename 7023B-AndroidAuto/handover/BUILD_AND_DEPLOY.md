# Build and deployment

Checked 2026-12-26 after the repaired 0096 rebuild. The SD card still holds diagnostic revision `ZCD7106-20261225-0095` and is in the PC reader. Repaired 0096 is prepared offline and is not installed.

## Tracks

- Diagnostic track: RAM-first graphical menu, listen-only UART, recovered I2C operations, camera preview, knob watch, result save, factory reboot.
- Production track: Linux head-unit software and genuine Android Auto / LEHU. Keep this separate from the standalone diagnostics.

Validate a hardware driver on the diagnostic track before putting it in the production image.

## Current card

| Item | Value |
|---|---|
| Kernel | `ZCD7106-20261221-0081`, `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508` |
| Diagnostic revision | `ZCD7106-20261225-0095` |
| Installed p2 | `1157C1028BAD61D6B6F98604BD7EB827285BF98ED4D7F7EA79805DD9256E9C01` |
| p3 | `D816128F8575232893F90C1376E64020DE41F4CCDCAD6B9EFA80AA662827F6C6` |
| Initramfs | `F602C18A2ECDF8A4202AA542CE144D193843FE501837BC585CA724322C6C2F6C` |
| FAT boot script | `73CDAB37FEC575E4C60DC4212E0DE6AC739349594B00AF79279BEF136C7236AE` |
| Live DTB | 12 MHz / 1-bit `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC` |
| Production SD limit | 4 MHz until Abe approves a production clock change |
| Recovery DTBs on FAT | 4 MHz, 1 MHz, 400 kHz |

## Build

The Linux tree is `f1c200s-linux-zcd`. Diagnostic RAM images are built by the revision host scripts, currently `tools/host-0096-ram.sh`. Host checks used for 0096:

- `PASS host_0096_ram`
- `MEMORY_0096_OK`
- `PACKAGED_LIBS_OK`
- `PACKAGED_CAMERA_PATH_OK`
- `IMAGE_CHECK_OK`
- `PREDEPLOY_0096_OK`

Repaired offline 0096 hashes:

- Initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes)
- Boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes)
- Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`
- Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`

The original 0096 package hashes are superseded. Do not install them.

Installed 0095 hashes:

- Initramfs `F602C18A2ECDF8A4202AA542CE144D193843FE501837BC585CA724322C6C2F6C`
- Boot script `73CDAB37FEC575E4C60DC4212E0DE6AC739349594B00AF79279BEF136C7236AE`
- Init `5D2251FC09A83DE2A90057F7DC15DB0D41647C17FD2219B08CAA689B38AB7F90`
- Live verify `VERIFY_0095_LIVE_OK`

0094 remains an earlier offline build and was not installed.

The 612 MB SD images stay out of git.

## Write rules

1. Disk 0 is the laptop NVMe boot drive. Never write it.
2. Disk 1 is the Realtek card reader. Write it only after Abe approves that specific write.
3. Confirm boot magic `eGON.BT0` at card offset 8192 before and after a write.
4. Prefer a p2 plus FAT boot-script update over rewriting the whole image. Commit the ext4 journal.
5. Read back hashes. Eject only after a successful verify.
6. Do not write SPI or MCU. Do not flash donor firmware.

## 0093 software defects and the 0095 install

These 0093 defects are recorded. 0095 booted after Abe approved the final corrections. 0094 remains an earlier offline build and was not installed. UART capture is 10 seconds per port and baud. UART2 at 460800 captured factory `55 AA` frames. Camera preview captured frames. Abe has not marked SEEN or NOT SEEN. Cabin audio stays UNKNOWN because 0095 played no sound.

- Camera preview failed because the RAM image has no `basename` applet. 0095 uses `${n##*/}`.
- Already-loaded `insmod sun4i_tvd` was treated as fatal. 0095 treats that as success.
- 0095 preview stops if `VIDIOC_S_INPUT` fails, times out by elapsed monotonic time, and uses the negotiated row stride.
- CONTROLS summed knob events from 0 and clamped negatives. 0095 tests clockwise and counterclockwise separately, and reports touch and panel-key events separately.
- Installed 0093 boot still pulses PE4 as an inherited ESP32 reset. Factory `led_b` is PE4. 0095 diagnostic boot skips that pulse and the inherited DRAM header rewrite.
- UART listen compares UART0 and UART2 at 115200 and 460800, with termios readback and receive-error deltas.
- Predeployment fails if a packaged executable, library, or applet is missing.

## GitHub

- `main` now holds the diagnostic sources, 0095 findings, Codex repairs, and current handover documents.
- `cursor/linux-diag-images-da59` remains the diagnostic development branch.
- `cursor/docs-0095-main` remains the documentation branch.
- Do not force-push. Preserve history and other contributors' work.

## 2026-12-25 independent 0096 review

The separate 302fdc8 validation was a temporary ARM build. The integrated rebuild is now in `f1c200s-linux-zcd/output/0096` with the hashes above. Full predeploy, MCU replay, and menu tests passed. Card not written.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.
