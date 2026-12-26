# External technical references

Comparison material only. This radio's SPI backup remains the primary evidence.

## This project

- GitHub: https://github.com/Abe-Telo/7023B-AndroidAuto
- Development branch: `cursor/linux-diag-images-da59`
- Default branch: `main`

## SoC, boot, and Linux

- F1C200S datasheet: http://whycan.com/files/members/1510/Allwinner_F1C200s_Datasheet_V1_1.pdf
- WhyCan boot order: https://whycan.com/t_1746.html
- linux-sunxi sunxi-tools: https://github.com/linux-sunxi/sunxi-tools
- nminaylov/F1C100s_info: https://github.com/nminaylov/F1C100s_info
- mbt28/f1c200s-linux: https://github.com/mbt28/f1c200s-linux — Lctech board, not this radio

## Android Auto

- mbt28/lehu: https://github.com/mbt28/lehu
- mbt28/FastCarPlay: https://github.com/mbt28/FastCarPlay

## Related head units

- CML-PLAY 7012B / `ZCD7106-C200S-MAIN-V2.2`: https://remont-aud.net/dump/car_audio/2din_no_name/cml_play_7012b_shassi_main_board_zcd7106_c200s_main_v2_2/352-1-0-141081
- AIPLNE MP5-8035 / V2.2: https://remont-aud.net/dump/car_audio/2din_no_name/ok_aiplne_mp5_8035_shassi_main_board_zcd7106_c200s_main_v2_2/352-1-0-154013
- 7018B / `ZCD7106-6925-V2.0` / V2.2A: https://remont-aud.net/dump/car_audio/2din_no_name/7018b_zcd7106_6925_v2_0_shassi_main_board_zcd7106_c200s_main_v2_2a/352-1-0-131497
- XA-M628B FCC ID `2BE7DM628B` internal photos: https://fccid.io/2BE7DM628B/Internal-Photos/Internal-photos-7242679
- XA-M628B user-manual listing supplied for this research: https://manuals.plus/m/074d287da77b058ef01bba15e52aac910c3a761bdf6aa05154d8ccb3ff47967a
- 4PDA 70xxB thread: https://4pda.to/forum/index.php?showtopic=896283

## Audio and MCU candidates

- TDA7388: https://www.st.com/resource/en/datasheet/tda7388.pdf
- TM2313: https://datasheet.lcsc.com/datasheet/pdf/54bc27dec72c3ad92c92d798103fc7ab.pdf?productCode=C5250710
- JieLi BR21: https://kagaimiq.github.io/jielie/chips/br21/
- jl-uboot-tool: https://github.com/kagaimiq/jl-uboot-tool

Do not download or install a related-board firmware dump unless Abe later approves offline analysis of that named file. Never install donor firmware on this radio.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.
