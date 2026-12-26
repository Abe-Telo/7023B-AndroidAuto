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

Repaired offline 0096 hashes: initramfs `5CDC0E3447ED671A39DEE1B44823D87448FBD7F19C06B20A6256516C32DE6535` (4664408 bytes), boot script `BDCBA7694F6C5EA0DBC12E23A3A5D79986B587E261B4C366482706D2640248C4` (19434 bytes). `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.
