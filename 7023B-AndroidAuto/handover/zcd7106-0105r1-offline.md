# ZCD7106 0105R1 offline package: Toyota splash and factory configuration

| Item | Value |
|---|---|
| Build | `ZCD7106-20261228-0105R1` |
| Location | `f1c200s-linux-zcd/output/0105r1` |
| Initramfs `zcd-0103.cpio.gz` | `475BFF41F963717BA9CF971F69D04A62479940CECF6036C8C0E0F10B29D597E8` (4171632 bytes) |
| Boot script `f1c-boot-0103.scr` | `24E0BAF0EF5D8F1832751B5A9E974B70CE00858DEAABAE9C26C86463E1CEA3D9` (19295 bytes) |
| Boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes) |
| Local splash asset `zcd-splash.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes) |

0105R1 adds a Toyota startup splash to the 0105 diagnostic described in `zcd7106-0105-offline.md`. The audio, isolation, gain, front-panel, camera and reverse stages are carried over unchanged. The 0105 output in `f1c200s-linux-zcd/output/0105` is preserved. The SD card was not accessed. No hardware transmission, SPI write or MCU change was made.

Offsets below are file offsets within each decoded factory module unless marked SPI.

## Verdicts

| Area | Verdict |
|---|---|
| Toyota logo resource | Confirmed. `apps/bg_default6.bgd` is the Toyota emblem and wordmark at 800x480. |
| Factory logo menu | `logo_cnt=1` allows only the MP5 entry and ENTER. No supported external configuration or user menu exposes the other logos. |
| Startup splash | Integrated and validated offline on host framebuffer models. |
| Configuration audit | 59 application keys match their text source. Two have no consumer. Several system sections are disabled, unmatched or unreferenced. |
| Toyota and steering | No connection found. Logo selection only chooses background artwork. |
| 0105 work | Preserved. Apart from the splash and build identity, the 0105 package content is unchanged. |

## 1. Factory Toyota logo

Codex `8ba1116` on `codex/gain-panel-home` was reviewed. Firmware facts were rechecked against the immutable SPI backup.

| Property | Finding |
|---|---|
| File | `apps/bg_default6.bgd` in the root MINFS |
| SPI range | `0x1EF91C`, 28802 bytes |
| SHA-256 | `F10326AD96110D7D325B32B832C9CE7767FBD0938884B703530532FD3955C0D0` |
| Compression | AZ10. `"AZ10"`, decoded length 1152084 at +4, LZMA properties `0x5D` at +8 (lc 3, lp 0, pb 2), dictionary size 64 KiB at +9, raw LZMA1 stream at +13 |
| Image header | 84 bytes: height 480 at +8, width 800 at +12, YUV flag 1 at +16, planar flag 1 at +32 |
| Planes | Three 384000-byte planes at 84, 384084 and 768084. Planar YCbCr 4:4:4, 8 bits |
| Sample range | Y 16 to 235, Cb 127 to 131, Cr 127 to 129. Y=16 covers 351466 pixels |
| Factory renderer | `init.axf` `0x1944` decompresses through `0xD7D4`, reads the header and points at the planes after +84. `0x115C` builds a scaler layer for `b:\DISP\DISPLAY`. Unsupported RGB input is rejected at `0x1660` |
| Linux conversion | ITU-R BT.601 limited range to full-range RGB. The same conversion renders the colored sibling logos correctly |
| Result | Black background, 924 colors, artwork bounds x 224 to 575 and y 112 to 367 |

The Codex preview `Factory-Toyota-800x480.png` holds exactly the raw Y plane. The Linux conversion differs from it by at most 23 levels because it expands limited-range luma to full range.

## 2. Factory logo menu

### Resources

Twenty-eight background files exist: 0 to 2, 4 to 24 and 26 to 29. Indices 3 and 25 are absent.

| Index | Content | Index | Content | Index | Content |
|---|---|---|---|---|---|
| 0 | wallpaper | 11 | Honda | 20 | Kia |
| 1 | HD MP5 | 12 | Hyundai | 21 | Fiat |
| 2 | Land Rover and VW | 13 | Mercedes-Benz | 22 | Peugeot |
| 4 | VW | 14 | Cadillac | 23 | Renault |
| 5 | Buick | 15 | Dodge | 24 | Mazda |
| 6 | Toyota | 16 | Mitsubishi | 26 | JAC |
| 7 | Chevrolet | 17 | BMW | 27 | solid blue |
| 8 | Citroen | 18 | Audi | 28 | copy of 0 |
| 9 | Ford | 19 | Jeep | 29 | solid cyan |
| 10 | Nissan | | | | |

### Menu behavior

`app_config.bin` is at SPI `0x27800`. `logo_cnt=1` is at SPI `0x283C8` and `logo_type=0` at `0x283CC`. The text configuration comment lists other vendor counts of 7, 15, 17, 18, 10, 21, 22 and 11.

- Entry: `setting_keyboard.c` assembles up to four digits at `0x82A20`. A password exists; its check is at `app_root` `0x82F70` to `0x82F7C` and its value is not recorded here. On success message 12 at `0x82F88` reaches the only caller of the logo window creator, `0x7F1F4`. No other password comparison was found. This corrects the earlier 0104 statement that no factory password existed.
- `setting_logo.c` `0x83A40` reads `logo_cnt`. `0x846C4` builds `logo_cnt + 1` entries. Hit testing at `0x839BC` and acceptance at `0x83EB0` use the same bound.
- Entry index `logo_cnt` is ENTER (`0x83ED4` calls `0x83B00`). With `logo_cnt=1` the page therefore has one logo and ENTER.
- `0x83B5C` stores the selection at settings block 0 `+0x7C` only when the selection is below `logo_cnt` and `logo_cnt` is nonzero, sets the flag at `+0x80` and saves `e:\setting.bin` through desktop slot 8.
- `app_start.c` reads `logo_type` at `0x94244`. With 0, an unset flag or selection 0 shows `bg_default1`. Any other selection shows `bg_default(selection + 3)` at `0x94698`. Closing waits 200 ticks at `0x94844` and restores the wallpaper at `+0x14`.
- A nonzero `logo_type` shows `bg_default(selection + 3)` when the flag is set and otherwise plays `d:\res\boot_ui\logo.avi` after requesting source `0x49` and an audio enable.
- `init.axf` `0x9A4` reads the background index from block 1. `0x9DC` calls it and builds `d:\apps\bg_default%d.bgd` (`0xC1C`), falling back to index 0 at `0xA04`. The setter at `0x1050` accepts 0 to 30.
- All six saved `REG1` settings copies hold selection 0 with the flag set.

Toyota artwork is selection 3, so the factory menu would need `logo_cnt` of at least 4. The earlier boot logo `logo.bmp` is skipped by `shell.zgj` `0x7AC` because system `logo_para.pic=1`.

### Can the other logos be exposed without changing internal SPI?

No supported path was found.

- Every `app_config.bin` path uses `d:`, the internal ROOTFS mapped at kernel `0x14DA4`.
- The wallpaper setting uses choices starting at index 26. A custom background is kept separately at block 1 `+0x304`. Neither selects a manufacturer logo.
- Removable-media inputs are firmware updates (`f:\ePDKv100.img`, `f:\hsn_6905.bfu`, `C500_7\ePDKv100.img` on `f:` and `g:`, and the `uart_com` `hsn_*` files), the `FactoryTest` program on `f:`, and an `audio.drv` identification file on `f:`.
- Codex `ba94e08` adds that media insertion probes those update names at `0x9F9C` and `0x9FE0`, which can lead to the flash updater. No logo setting is imported there.
- `y:\config\config.bin` belongs to the internal SYSBOOTFS and drives the `shell.zgj` `0x7A40` update routine that copies files. It is a destructive maintenance path.
- The saved selection itself lives in internal SPI.

These artwork indices are background images. Nothing ties an index to a vehicle profile.

## 3. Linux startup splash

### Integration

- `tools/audio/extract_toyota_splash.py` checks the SPI and resource hashes, decodes the AZ10 and BGD data, converts to RGB and writes a `ZSP1` asset. The 16-byte header holds the magic, width, height, payload length and CRC-32. The payload is run-length RGB, capped at 256 KiB.
- `zcd-fb-menu --splash PATH` validates the whole asset before touching the framebuffer, then writes every pixel once. Failure returns 2 and leaves the screen alone.
- `zcd-ram-init` draws `/usr/share/zcd/splash.zsp` in place of the first stage banner. After the read-only p1 mount it tries `/mnt/zcd-boot/zcd-splash.zsp` when no splash is up.
- Init continues immediately with the mounts and then the diagnostic script. There is no hold time. While the splash is up, init log lines go only to the RAM and SD logs.
- The next diagnostic screen replaces the splash. On a normal boot that is TOUCH CALIBRATION, followed by the existing menu. Because init's work after the splash is short, the logo may be visible only briefly on the radio.
- A recorded failure replaces the splash with the stage banner. Menu errors already draw a full screen, and an exited menu reaches the existing SAFE DETACH text.
- A helper that does not finish within 1000 ms is killed and init falls back to the stage banner.

### Supplying the artwork

No artwork or pixel data is in git. Deployment supplies it one of two ways.

1. Embedded, as in this local build. `ZCD_SPLASH_ASSET=<file>` makes `tools/build-0103-initramfs.sh` validate the asset, copy it to `/usr/share/zcd/splash.zsp` and add a `splash` line to the manifest. `ZCD_SPLASH_EMBED=1` does the same through `tools/run-0103-offline.sh`. The extractor refuses any output or staging path inside a git checkout.
2. Separate file. A build without `ZCD_SPLASH_ASSET` contains no splash. `run-0103-offline.sh` still writes `zcd-splash.zsp` beside the package, and that file can be placed at the root of the FAT partition p1. The first stage banner then shows briefly before the logo.

With neither asset, init costs one failed `stat` per location and shows the original stage banners. A corrupt asset is rejected, logged as `SPLASH rejected` and also falls back to the banner.

The local 0105R1 initramfs contains the artwork, so it stays on this PC.

### Framebuffer and memory

Kernel 6.18.42 `sun4i_drv.c` calls `drm_client_setup(drm, NULL)`, and `drm_fbdev_client.c` then uses `DRM_FORMAT_XRGB8888`. The expected `fb0` is 800x480, 32 bpp XRGB8888, stride 3200, 1536000 bytes. This comes from the kernel source; no saved log records the live format. The splash accepts XRGB8888 and RGB565 and records the live format in `ram-init.log`. It reuses the existing framebuffer mapping and allocates only a file-sized buffer while drawing.

## 4. Factory configuration audit

`tools/audio/audit_factory_config.py` reproduces the checks. All 59 compiled application keys equal the uncommented values in `app_config.fex`. The compiler also stored four commented `pro_info` alternatives as literal keys. System configuration has 83 sections.

### Front panel and keys

`panel_key=0` selects profile 0 of 26 in KEY_IC `0x1238`. An unknown value falls back to profile 0. Each table has 32 entries and ends with shutdown `0x22A`. Profiles 15 and 18 are identical.

| Profile | Name | Profile | Name | Profile | Name |
|---|---|---|---|---|---|
| 0 | 701 | 9 | 7031WT | 18 | HLF9239 |
| 1 | 7032 | 10 | 70xkey | 19 | 701KB |
| 2 | 7033 | 11 | HLF9311 | 20 | 7205TH |
| 3 | 7011 | 12 | HJ050 (7049) | 21 | TH_MP5key |
| 4 | 7012 | 13 | 7040 | 22 | 701THkey |
| 5 | 7013 | 14 | 9316 | 23 | HC_LCDKEY |
| 6 | 70311 | 15 | 9223 | 24 | WJ9701 |
| 7 | 7018 | 16 | ZCD7053 | 25 | TH7101C |
| 8 | 7021 | 17 | BYH_YD648 | | |

Profile 0 assigns index 0 MODE, 1 HOME, 2 FM, 3 PREVIOUS and 4 NEXT. Desktop `0xDD44` translates key codes:

| Function | Key code | GUI key | Profile 0 indices |
|---|---|---|---|
| MODE | `0x223` | `0x2C` | 0, `0xC`, `0x19` |
| HOME | `0x22F` | `0x2D` | 1, `0x11` |
| PREVIOUS | `0x215` | `0x27` | 3, `0x13` |
| NEXT | `0x216` | `0x28` | 4, `0x14` |
| FM | `0x212` | `0x24` | 2 |
| Volume up / down | `0x20C` / `0x20D` | 6 / 7 | 7 / 8 |
| MUTE | `0x224` | `0x2E` | `0xB` |
| POWER | `0x26D` | `0x5D` | none |

- `app_root` `0x96E4` handles the keys. MODE cycles sources through `0x8328`. HOME posts message `0x2001` at `0x9D10`, the same message the HOME touch zone posts at `init.axf` `0x9FBC`.
- Steering index 8 uses `0x223`, which the key handler treats as MODE.
- `SelMuteflag=1` opens the combined menu; 0 would mute directly.
- Knobs: PF4 and PF5 post `0x36` and `0x10036`; PE10 and PE9 post `0x37` and `0x10037`. No GPIO is configured for a knob push.
- KEY_IC initialization at `0x18D0` loads the profile and GPIO settings and sends no MCU command.
- The touch-strip zones for power, MODE, NEXT, PREVIOUS, HOME, menu, GPS, BT and FM are all zero. Only power mix (50 to 90), volume up (100 to 145) and volume down (150 to 290) are enabled. GPS limits are loaded and never used.

Physical button positions are still unknown, so the observe-only panel stages remain the way to learn them.

### Steering, vehicle and camera

- Steering learning in `setting_steer.c` has no configuration section. It uses MCU requests `0x9C`, `0x9D` and `0x9E` and MCU receive `0x1C` values.
- No vehicle manufacturer profile, steering-angle input, guideline renderer or CAN section exists.
- Reverse is PE11 through desktop `0x2C70` and kernel `back_io`. Camera input is `cvbs_para`. `tvd_para` options are requested and absent.

### Audio and MCU

System `audio_para.method=1`. `hp_driver_need` is absent and defaults to 1. `aux_para.AUX_I2C_*` is requested and absent. `mute_para` is empty and `audio_type` is unused. `iis_para` names PD7 to PD11, which are LCD pins on this radio. Default UI volume is 20 and Bluetooth volume 25. Factory startup raises PE2, loads the audio driver and requests MCU `0x82`, with `0x83` during resource setup. The link is UART2 at 460800. The electrical role of PE2 and the MCU commands remains unproven.

### Bluetooth and USB

Bluetooth runs through `functions/bluetooth/dsk_bluetooth.c` over `UART_COM`. `bt_name=CAR-KIT` is sent with MCU request `0x95`. A `bt_pw` entry exists and is read by `setting_tips` at `app_root` `0x8FD80` for display. Labels cover calls, music, phone book and call log.

The factory phone link is screen mirroring: ADB, `AMirroring`, `com.mirror.hsn`, `hi-link.apk` at 1000x600, and iOS imirror licensing. No Android Auto, CarPlay or accessory string or AOAP identifier was found.

### Hidden, disabled and unused settings

Classes: **Used** is consumed by this radio's firmware. **Disabled** is consumed but switched off or limited. **Unused** has no consumer or belongs to hardware this radio does not use. **Absent** is requested by code but missing from the configuration.

| Setting | Value | Class | Consumer or note |
|---|---|---|---|
| `logo_para.logo_cnt` | 1 | Used, limiting | `app_root` `0x83AA0`; hides the manufacturer logos |
| `logo_para.logo_type` | 0 | Used | `app_root` `0x942A4`; animated `logo.avi` disabled |
| Logo password | present | Hidden entry | `app_root` `0x82F70` |
| System `logo_para.pic` | 1 | Used | skips `logo.bmp` |
| System `logo_para.time` | 20 | Unused | no consumer; `time1`, `time2` used by kernel |
| `key_para.panel_key` | 0 | Used | profiles 1 to 25 are vendor alternatives |
| `ir_para.ir_type` | 1 | Used | types 0 and 2 to 7 are alternatives |
| Commented `pro_info` strings | four alternatives | Unused | compiled as comment keys |
| `bt_pw` | present | Display only | `app_root` `0x8FD80` |
| `fw_para` update names | `C500_7\ePDKv100.img` | Used | firmware update paths |
| `language` | 0 English | Used | desktop `0xBD90` |
| `led_style` | 0 auto | Used | desktop `0xBDC8` |
| `output_format` | 1 PAL | Unused | no consumer |
| `volume`, `bt_volume` | 20, 25 | Used | desktop defaults |
| `contrast`, `bright`, `saturation`, `hue`, `vcom` | 12, 12, 16, 16, 30 | Used | desktop defaults |
| `parking` | 1 brake lock off | Disabled lock | desktop `0xBEE0` |
| `SaveScreen` | 1 | Used | desktop `0xBF18` |
| `PowerOffLogo` | 0 | Unused | no consumer |
| `ResetFactoryFlag` | 0 | Disabled | no factory reset on battery loss |
| `fmfreq_area` | 1 Europe | Used | desktop `0xC030` |
| `time_format` | 0 24-hour | Used | desktop `0xC068` |
| `ZCDParking` | 0 (7106 V2.0) | Used | `app_root` `0xBBA0`; `0x32FC` reads PE10 `Parking_det`, where nonzero instead thresholds a stored sensor value |
| `SelMuteflag` | 1 | Used | combined menu |
| `start_id` | 0 default | Used | 1 FM, 2 HOME not selected |
| `audio_id` | 0 | Disabled | `0x63C8` selects `control_frame`; `audio_control_frame` remains reachable by message `0x200B` |
| `touchpanel_type` | 0 resistive | Used | capacitive driver options unused |
| `revert_x`, `revert_y` | 1, 0 | Unused | capacitive driver only |
| Touch-strip zones | mostly 0 | Disabled | only power mix and volume enabled |
| `gps_min`, `gps_max` | 0 | Unused | loaded, never read |
| `twi1_para`, `twi2_para` | off | Disabled | `twi.drv` |
| `power_para` | off | Disabled | kernel |
| `jtag_para`, `dsa_para`, `auto_test_para` | off | Disabled, unused | no consumer found |
| `lcd0_para.lcd_power_used` | 0 | Disabled | `display.drv` |
| `kernel_cvbs_para`, `kernel_logo_para`, `nosignal_pic` | on | Unused | no consumer |
| `csi0_para`, `tvout_para` | pins | Unused | no consumer; conflicts with board pins |
| `audio_type` | 1 | Unused | no consumer |
| `mute_para`, `mic_para`, `linein_para`, `fm_reset` | empty | Unused | no keys |
| `iis_para` | PD7 to PD11 | Referenced | `audio.drv`; do not use while the LCD is on |
| `aux_para`, `hp_driver_need`, `tvd_para` | missing | Absent | drivers fall back |
| `monitor_para`, `bt_para`, `usb_ios_charge`, `clientid` | missing | Absent | vendor options |
| `lcdclk` | PD18 | Mismatched | desktop asks for `lcddlk` |
| `matrixkey_para.pw_off_time` | 2000 | Mismatched | `init.axf` asks for `pw_off` |
| USB detection GPIOs | missing | Absent | `monitor.drv`, `usb_host0.drv` |
| `boot_extend`, `update_key` | boot values | Unused at runtime | no runtime consumer found |
| AUX2 application | code present | Unused | creator `0xEC78` uncalled |
| `app_test` | code present | Unused | `0xDFC8` uncalled |
| Alternative BT name loader | code present | Unused | `0xBDB4` uncalled |
| Calendar | code present | Used outside home | opened by headbar message `0x2004` |
| DVR, Navigation, EBOOK, CMLPLAY or Mirror Link, TV, SWC, AV IN, recorder | labels | Unused | absent from the home list and no reference found |
| Remote control settings, VCOM setting | labels | Unused | no reference found to language strings `0x17F0`, `0x17F3` |
| `tcon.drv`, `bookengine.mod`, `font.ttf`, `nor_reading_test.bin`, HDMI | missing | Absent | referenced paths not present |

The home list is FM, Music, Movie, Photo, Explorer, BT, AUX, Setting, Wheel and P-Link. Consumer matching follows configuration names, so a section accessed through an indirect computed name could be missed.

## 5. Toyota artwork and vehicle functions

Selecting the Toyota artwork has no recovered effect on steering, MCU, vehicle, reverse or camera configuration. The selection fields are read only by the logo menu (`0x846A8`), the settings screens (`0x80A28`, `0x80A98`, `0x85AC8`) and `app_start`. The steering page does not touch them. Desktop `0xC27C` uses base `+0x7C`, which is a different field. Indirect or MCU-only behavior cannot be excluded by static inspection. No Toyota-specific MCU command or CAN setting was added.

## 6. Validation

`tools/run-0103-offline.sh` with `ZCD_SPLASH_EMBED=1` ended with `RUN_0103_OFFLINE_OK` and `PREDEPLOY_0103_OK`. No test failed.

| Suite | Result |
|---|---|
| `audit_factory_config.py` | `FACTORY_CONFIG_OK app_keys=59 unused=2 backgrounds=28 panel_profiles=26 sys_sections=83` |
| `test_0105r1_splash.py` | 7 passed: extraction, exact 32 bpp and RGB565 rendering, missing asset, 11 malformed assets, init success, fallback, timeout and the failure guard |
| Existing 0102 to 0105 suites | `test_0102_mcu_tx.py` 4, `test_0103_offline.py` 6, `test_zcd_play.py` 11, `test_play_kernel.py` 7, `test_suniv_mix.py` 6, `test_0105_offline.py` 21, `test_0104_angle.py` 12 passed; `ARM_SYNC_PTR_REPLAY_OK`, `STEER_MUSIC_OK`, `REVERSE_0104_OK`, `EQ_0104_OK` |
| `test_0103_package.py` | 351 passed, 0 failed |

An independent audit (`AUDIT_0105R1_OK`) extracted the package again. Compared with 0105, only the build identity, manifest, `init`, `zcd-fb-menu`, the renamed identity lines in the two guide scripts and the new splash file differ. All binaries are ARM, scripts match their sources, hardware paths are real device operations and no mock switch is packaged.

A chroot run of the host-built `init` on the package contents showed the embedded splash staying on screen until the menu started, the FAT asset working, corrupt and missing assets falling back to the banner, and a p3 mount failure replacing the splash. A second package built without an embedded splash reported `splash not packaged` and passed the missing-splash checks.

Timing and memory:

| Measurement | Result |
|---|---|
| Host splash render, median | 7.0 ms, against 6.5 ms for a menu redraw |
| Host init to menu start, median of 12 | 13.7 ms with the splash and 3.5 ms without, including a shell-wrapped helper |
| Added hold time | none |
| Worst case | a hung helper is stopped after 1000 ms |
| With embedded splash | 9937708 bytes unpacked, 9954304 cpio, 4171632 gzip |
| Without embedded splash | 9838179 bytes unpacked, 9854464 cpio, 4123325 gzip |
| Limits | 20 MB unpacked budget, 6 MB load slot from `0x81000000`, 26696 kB available RAM |

These timings come from the host. The radio's F1C200s is slower, and its actual cost will appear as `ms=` in `ram-init.log`. The boot command is byte-identical to 0105.

Both SPI backups kept SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. The 0104 and 0105 outputs are unchanged.
