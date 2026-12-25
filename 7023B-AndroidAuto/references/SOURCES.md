# Sources

## Chip and boot

- Allwinner F1C200S User Manual V1.0 (April 2017). USB 2.0 OTG is a single dual-role controller. Boot ROM lists SPI NOR/NAND, SD/TF, and USB download.
- [U-Boot, Allwinner sunxi boards](https://docs.u-boot.org/en/latest/board/allwinner/sunxi.html). FEL USB ID `1f3a:efe8`. SD boot image at sector 16. The A-to-A note on that page is for boards that already expose USB0 on a USB-A socket and is not a procedure for this head unit.
- [linux-sunxi/sunxi-tools](https://github.com/linux-sunxi/sunxi-tools). `fel-sdboot` forces FEL from an SD card. `sunxi-fel` commands `version`, `sid`, `spiflash-info`, `spiflash-read`, `spiflash-write`.
- [sunxi-tools README.FEL.md](https://github.com/linux-sunxi/sunxi-tools/blob/master/README.FEL.md). FEL primitives are version, read, write, and execute. SPI helpers upload code.
- [WhyCan, F1C100s boot order](https://whycan.com/t_1746.html). SDC0, then SPI0 NOR, then SPI0 NAND, then USB FEL.
- [F1C100S BootROM and SPL](https://www.cnblogs.com/yanye0xcc/p/16341719.html). SDC0 is PF0–PF5. SPI0 boot is PC0–PC3. FEL is full speed.
- [WhyCan, fel-sdboot on F1C100S](https://whycan.com/t_6768.html). Points at `bin/fel-sdboot.sunxi` and reports a successful FEL entry.
- [WhyCan, SD card has higher priority than FEL button](https://whycan.com/t_6089.html).

## This head-unit family

- [4PDA, 70xxB thread](https://4pda.to/forum/index.php?showtopic=896283). P-Link described in the header as mirror screen via hi-link. Dump list for several ZCD7106 board revisions. Page `st=5060` did not load in this session.
- [remont-aud, 7012B ZCD7106-C200S, software ZCD7106-6925-V2.0, 2021.10.16](https://remont-aud.net/dump/car_audio/2din_no_name/noname_2din_7012b_shassi_main_board_zcd7106_c200s/352-1-0-139244). Login required. Not downloaded.
- [Elektroda, CAR-KIT / ZCD7106 firmware question](https://www.elektroda.com/rtvforum/topic3911444.html).
- [Elektroda, bricked 7023B after a 7010B SD update](https://www.elektroda.com/rtvforum/topic4169346.html). Board `ZCD7106-C200S-MAIN V2.2G`, flash 25QH64DHIQ.
- [forum-monitor, 7023B firmware and Mirror Link](https://forum-monitor.net.ru/threads/641318/). Melis, minicap, and the warning that model-adjacent dumps are not interchangeable.
- HiEHA 7023B seller manual (device.report, March 2022). Different menu: Auto Play and A-Link, factory password 8800. Not this unit's software.
- [CML-PLAY 7012B, ZCD7106-C200S-MAIN-V2.2](https://remont-aud.net/dump/car_audio/2din_no_name/cml_play_7012b_shassi_main_board_zcd7106_c200s_main_v2_2/352-1-0-141081). Listing names F1C200s, 25QH64CH, TM2313, YD7388. Comparison only. Not downloaded.
- [XA-M628B FCC ID 2BE7DM628B internal photos](https://fccid.io/2BE7DM628B/Internal-Photos/Internal-photos-7242679). Comparison only. Chip marks unread.
- [TDA7388 datasheet](https://www.st.com/resource/en/datasheet/tda7388.pdf).
- [nminaylov/F1C100s_info](https://github.com/nminaylov/F1C100s_info).
- Current comparison notes: [handover/HARDWARE_COMPATIBILITY.md](../handover/HARDWARE_COMPATIBILITY.md) and [handover/REFERENCES.md](../handover/REFERENCES.md).

## Android Auto on F1C200S

- [mbt28/lehu](https://github.com/mbt28/lehu). Current Rust head unit. Wired and wireless Android Auto on Linux, hardware H.264, aimed at the F1C200S.
- [mbt28/FastCarPlay](https://github.com/mbt28/FastCarPlay). Retired C++ receiver. README documents wired AOAP working on the F1C200S without a dongle.
- [mbt28/f1c200s-linux](https://github.com/mbt28/f1c200s-linux). Buildroot image for the Lctech Pi F1C200S (480×272). Not a ZCD7106 image.

## Local artifact

- `sdcard/fel-sdboot.sunxi`, 8192 bytes, SHA-256 `2ccec08a026840571f3804671ba72afae840db27112a43f2b1f122075bc808bc`. GPLv2+ via sunxi-tools. Not written to a card.
