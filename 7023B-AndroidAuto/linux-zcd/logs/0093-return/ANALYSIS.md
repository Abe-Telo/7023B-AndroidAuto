# 0093 return analysis

Read-only, 2026-12-25 after Abe said the SD card is in the PC and there is still no sound. The card was not written. SPI and MCU were not written.

This boot is 0093. Return p2 `5841C1380C4E6325AC42BD7C2FAFCCA2B269265F96A9A0C6F28DB79350265F60` matches the installed 0093 image. Return p3 `D816128F8575232893F90C1376E64020DE41F4CCDCAD6B9EFA80AA662827F6C6` holds a new `ZCD7106-20261225-0093` directory plus the earlier records. FAT boot script `85ED527370D4BA1B6E785DC769C9B16BF9681A4DACD4AB7C60B4A788C82D9E15`. Kernel `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. SPI backup hash stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

Disk 0 remained the laptop NVMe `SDDPTQD-1T00-1124-WD`. Disk 1 was the Realtek reader, 127865454592 bytes. The return read was read-only. The card was left in the reader.

## What ran

Calibration completed: `swap=0 invert_x=1 invert_y=0`, center `x=404 y=215`. AUDIO, CONTROLS, TOUCH, BLUETOOTH, and CAMERA ran. MCU was not started. FINISH saved results. `SD SAVE OK`. `ram-init.log` records p3 mount, RAM results, menu exit 0, and synchronize before detach.

## Audio

Abe marked factory startup NOT HEARD. `audio.diag` is PASS. `audio.hw` is FAIL. Cabin sound FAIL stands. `audio.vol` after the run is `0`.

The recovered factory path did run:

- AuxDevice mute `0x3F 0x9F 0xBF 0xDF 0xFF` ACKed.
- Factory init at source `0x49` ACKed, including speakers `0x80 0xC0 0xA0 0xE0` and tone `0x67 0x77`.
- UI volume ramped to 30. Chip volume byte `0x09` ACKed.
- Factory analog `OM_DACA=0xCC068614` read back.
- `tinyplay` returned `rc=0` twice.
- After playback `DAC_DPC=0x80021000` and `OM_DACA=0xCCE6861E`.
- MCU `0x83`/`0x84` stayed unsent.
- A5 was not driven.

The 0092 codec-tone mute bug is not present on this boot. Factory AuxDevice startup still did not produce cabin sound.

## Controls

CONTROLS hardware PASS. 109 volume-knob `REL_WHEEL` events on `event2`. Net delta `-41`, so UI volume stayed 0 for the whole watch. The only KEY lines are touch `event1` code 330. No front-panel key appeared. A3 KEY function stays unverified until wiring is confirmed.

## Camera

TVD loaded and appeared as a node named `sun4i-tvd` on `/dev/video3`. Preview failed because the RAM image has no `basename` applet. The script then chose `/dev/` and refused it. REPEAT failed because `insmod sun4i_tvd` returned File exists and the script treated that as fatal. Abe skipped. Hardware UNKNOWN. No preview picture was shown.

## Bluetooth and MCU

Bluetooth listen ran. UART1 captures are empty except search, which is 2 bytes. UART2 captures:

| Window | Bytes | `55 AA` | `e3 24` | `e3 66` |
|---|---|---|---|---|
| connect | 706 | 0 | 47 | 0 |
| play | 253 | 0 | 35 | 0 |
| search | 279 | 0 | 43 | 0 |
| pause | 199 | 0 | 32 | 0 |
| disconnect | 202 | 0 | 36 | 0 |

MCU test was not started. `mcu.diag` and `mcu.hw` are NOT TESTED. MCU `0x83`/`0x84` stayed unsent. A5 was not driven.

## Other recorded results

- Touch hardware PASS.
- FM, USB, SD, and RUN ALL stayed NOT TESTED on this menu path.
- `messages` is the cumulative p3 kernel log and still contains older production-boot lines.

## Files in this record

The `ZCD7106-20261225-0093` files from p3 are published beside this analysis, including result files, UART captures, touch calibration, `helper.err`, and `ram-init.log`. `messages` is the p3 kernel log copied at extract time.
