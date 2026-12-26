# Recovery instructions

Keep the original SPI firmware and MCU V129.49 recoverable. Custom software boots from the front microSD slot.

## If the radio will not boot custom software

1. Power the radio off.
2. Remove the microSD card.
3. Power the radio on. BootROM then tries SPI. Factory firmware should return.

This is the normal recovery for a diagnostic card. It does not rewrite SPI.

## SPI backup

| Item | Value |
|---|---|
| File | `spi-original.bin` |
| Size | 8388608 bytes |
| SHA-256 | `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` |
| Chip | JEDEC `1C 70 17`, 8 MB |

The published procedure is `7023B-AndroidAuto/SPI_RECOVERY.md` in the GitHub repository. Use that procedure only for a named recovery Abe approves. Do not write SPI for development.

The factory FEX body stays out of ordinary git commits. `main` already contains the backup that was published for recovery.

## MCU

No MCU V129.49 dump exists. FW Update MCU is a UART file server for `hsn_6905.bfu`. It does not read MCU flash back. Do not run FW Update MCU. Do not install a forum MCU file.

## SD recovery DTBs

FAT holds 4 MHz, 1 MHz, and 400 kHz recovery DTBs. The live 0093 boot uses the 12 MHz p2 DTB. Production source keeps the verified 4 MHz limit.

## What not to do

- Do not write Disk 0.
- Do not join the front USB-A port to the PC.
- Do not flash a vendor SD update package.
- Do not restore a nearby 7012B, 7018B, or 7023B dump onto this unit.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.
