# ZCD7106 0105R2 offline package: CAMERA & STEERING

| Item | Value |
|---|---|
| Build | `ZCD7106-20261228-0105R2` |
| Location | `f1c200s-linux-zcd/output/0105r2` |
| Initramfs `zcd-0103.cpio.gz` | `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes) |
| Boot script `f1c-boot-0103.scr` | `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes) |
| Boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes) |
| Local splash asset `zcd-splash.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes) |

0105R2 adds a CAMERA & STEERING diagnostic menu for the 2007 Toyota Highlander to the 0105R1 package described in `zcd7106-0105r1-offline.md`. The audio, telephone, Bluetooth, FM and front-panel work from `zcd7106-0105-offline.md` is carried over. The 0104, 0105 and 0105R1 outputs are unchanged. The SD card was not accessed. No hardware transmission, SPI write or MCU change was made. The Highlander production UI is separate and is not packaged.

Factory offsets are file offsets within each decoded module unless marked SPI.

## 1. Codex commits

| Commit | Verdict | Evidence |
|---|---|---|
| `8ba1116` | Confirmed | `apps/bg_default6.bgd` at SPI `0x1EF91C` (28802 bytes) is the Toyota artwork. `init.axf` `0x9DC` builds `d:\apps\bg_default%d.bgd` from the index read at `0x9A4` and falls back to 0 at `0xA04`. `app_root` reads `logo_cnt` at `0x83AA0`, checks the selection at `0x83B5C` and stores it at `+0x7C` with flag `+0x80`. No vehicle link was found. |
| `7569f6f` | Confirmed | A logo menu password check exists at `app_root` `0x82F70`-`0x82F7C`. Success posts message 12 at `0x82F88`. `0x847C0` calls `0x83A40`. `logo_cnt` plus one bounds the layout at `0x846C4` and the hit test at `0x83A24`, and the last slot is confirmation at `0x83ED4`. The expected screen has the MP5 entry and ENT. |
| `df9f37c` | Confirmed | EPOS maps ROOTFS to D, SYSBOOTFS to Y and SYSDATAFS to Z. SDMMC and SCSI disks take a separate branch at `0x14E3C`-`0x14E80`. `startup.esh` runs `update` before `startx`. `update` is `shell.zgj` `0x7A40`, which reads `y:\config\config.bin` and copies files with `rb` and `w+b`. This is an updater. |
| `ba94e08` | Confirmed | `tools/audio/audit_sd_logo.py`, run from a copy against the SPI backup and `output/0104/steer-re/mods`, printed `SD_LOGO_STATIC_OK`. The insertion, updater and wallpaper paths below were rechecked independently. |

Codex's notes are summarized here. They were not copied into this branch. `0x2106` is posted from desktop `0xA96C` to init, and desktop `0xAA78` names `d:\mod\update.mod`. Saved settings copies show logo selection 0 with flag 1.

## 2. Factory configuration, wallpaper and media insertion

| Area | Finding |
|---|---|
| Configuration loader | `app_root`, `init`, `desktop.mod`, `display.drv`, `key_ic.drv`, `sdmmc.drv` and the capacitive touch driver all name `d:\app_config.bin`, on internal ROOTFS. It is opened with service `0x1805`, read with `0x1807` and closed with `0x1806`. `fw_para` is read at `0x9D98`, called from `0xC394`, with compiled fallbacks. |
| Background artwork | `init` loads `d:\apps\bg_default%d.bgd`. A second branch formats a path from settings group 1 at `+0x304`. Neither branch supplies vehicle behavior. |
| Wallpaper | `setting_wallpaper.c` at `app_root` `0x91DC0` adds 26 to the chosen index (`0x91DE4`) and stores it at group 0 `+0x14`. Choices 0 to 3 are offered. Choice 0 resolves to background 0. Saved copies hold 26 or 0. Language strings `0x1B59` and `0x1B5A` mention setting a background. No reachable boot-logo import was found. |
| Hot insertion | Dispatch at `0xB48C` sends `0x2125` to `0x9EAC` and `0x2126` to `0xAAE0`, after state gates at `+0x38`, `+0x3C` and `+0x40`. `0x3B8C` checks `ExternalDisk1` and `ExternalDisk0`. The probes at `0x9F9C` and `0x9FE0` look for `C500_7/ePDKv100.img`. A found image leads through desktop `0xA96C` to `update.mod`, which references SPINOR and FULLIMG. This is a potential flash path. |
| Other named files | `e:\setting.bin`, `e:\db_option.bin`, `e:\test.bin`, `e:\funny00.bin`, `E:\tpcfg.ini` and `D:\drv\tpcfg.ini`, `d:\apps\theme.bin`, `d:\apps\lang.bin`, `cedar.ini`, `nor_reading_test.bin` and `f:\ePDKv100.img`. None is a vehicle profile. |
| Supplied manufacturer file | `factory-reference/bg_default6.bgd` is byte-identical to this radio's SPI content. It is one compressed image and contains no configuration. |

## 3. Manufacturer-specific settings

No manufacturer-specific vehicle settings were found beyond the artwork.

- The alternatives in `app_config.fex` are radio product options: logo counts, 26 front-panel key profiles, infrared remote types, product strings, language, FM frequency area and a 7106 board revision (`ZCDParking`).
- No `app_config.bin` key refers to Toyota, a vehicle, steering angle or guidelines.
- No executable module contains the string Toyota. The only steering term in `app_root` and `lang.bin` belongs to the steering-wheel key setup.
- The single system configuration for reverse is `back_io`: PE11, active level 0, input, pull-up. `cvbs_para` channel 1 is the video input. Neither depends on the logo.
- `REVERSE_0104_OK` reports 291 files and 707 theme resources with no guideline terms.

Selecting the Toyota logo therefore selects a picture. MCU-internal behavior could not be inspected because no MCU firmware backup exists.

## 4. Kit validation

| Kit file | Result |
|---|---|
| `custom/toyota-highlander.json` | Schema `highlander-preview-v1`, 2007 Toyota Highlander, platform `ZCD7106-6925C-V2.0`. No asset or password. Committed as `tools/diag/toyota-highlander.json`. |
| `factory-reference/bg_default6.bgd` | Identical to the SPI slice |
| `custom/Toyota.png` | 800x480 grayscale, identical to the decoded luma plane. Stays local. |
| `factory-reference/README.txt` | Evidence notes. They agree with the static review. |
| `observations.csv` | Empty Factory and Linux rows for park and reverse. 0105R2 writes the same columns to `camsteer-observations.csv`. |
| Nested `Toyota-camera-kit` | All six files are byte-identical |

`tools/audio/camsteer_preset.py` validates the preset at build time and refuses any enabled overlay, image saving or MCU transmission, any angle source, and any splash delay. With `ZCD_TOYOTA_KIT` set, it also checks the kit against SPI.

## 5. Preset and splash

The preset is packaged as `/etc/zcd-vehicle-preset.json`. At startup the guide accepts it only when every safety value is present and records `preset=loaded`, `rejected` or `missing`. A rejected or missing preset leaves the generic name and the built-in prompts. The splash path from 0105R1 is unchanged and adds no delay. `zcd-ram-init` passes its result in `ZCD_SPLASH_RESULT`, and `startup-preset.txt` records `splash_rendered=1` or `0`. The artwork is display only.

## 6. CAMERA & STEERING menu

A large rear-camera icon labelled CAMERA & STEERING sits below the 16 existing main-menu entries. It opens:

| Entry | Behavior |
|---|---|
| LIVE CAMERA | Opens the TVD camera in any gear for up to 120 s and shows video whenever frames arrive with lock. Shows NO VIDEO SIGNAL otherwise and counts losses. |
| AUTO REVERSE | Reads PE11 as an input. After three matching low reads the camera is shown, and it is hidden when PE11 returns high. Reports NO REVERSE EVENT if PE11 never goes low. Up to 180 s. |
| REVERSE INPUT | The existing `r_pe11` test |
| STEERING PARK | Baseline and two center, left, center, right, center cycles in Park |
| STEERING REVERSE | Shift to Reverse, baseline, two cycles, return to Park |
| COMBINED TEST | Park block, shift to Reverse, Reverse block, return to Park. About four minutes. |
| SIGNAL MONITOR | Live PE11 level, mux and pull, passive GPIO and LRADC, video status, frame rate, frame change and MCU receive counts. Shows NO ANGLE DATA for a decoded angle. Up to 300 s. |
| RESULTS AND REVIEW | Paged summary of the sessions and the Factory and Linux comparison, saved as `camsteer-review.txt` |
| FACTORY ENTRY | Manual answers for what was seen on the original radio software |
| CHECKLIST | Six-step original-radio comparison using an ordinary boot without the card |
| REMOTE BUTTONS | The existing steering remote section |

Each guided window opens with a prompt and a countdown, followed by a 4 s hold. Windows advance on their own. SKIP drops a window, DONE moves on early and STOP ends the test. REPEAT reruns it and keeps the earlier recording in `.prev`. After the Reverse windows the driver returns to Park and confirms Park before any question. The questions ask whether the camera appeared automatically, whether video and lines were visible, whether the lines curved, and whether they changed left, right and back to center.

### PE11

The 12 MHz device tree uses PE7 to PE10 and PF4 and PF5 and does not claim PE11. Setup is shared with `r_pe11` in `z_pe11_input` and refuses a pin whose mux is not 0 or 7. `zcd-reg pe11 input` sets the input mux and pull-up, and the new tests read back mux 0 and pull 1. `t_end` and `z_cleanup` restore the saved mux and pull on completion, skip, STOP, failure and cleanup. A failed restore locks the session. PE11 is never driven. If PE11 is unavailable, the guided tests continue and report that PE11 was not in input mode.

### Video comparison

Every third frame, `zcd-cam-preview` samples an 80x48 luma grid in memory. It reports the mean absolute difference from the previous sample and from up to three held references: the fixed baseline, the first left hold and the first right hold. It also reports the horizontal center of the change and the frame rate. Only numbers leave the process, and the new tests open the camera with snapshots disabled.

### Comparison report

`zcd-input-watch --camsteer-report ROOT park|reverse|combined` reads that session's directory and writes `report.txt` and `summary.txt`. The report keeps prompted windows, measured signals and driver observations in separate sections.

- A signal candidate needs, in both cycles of one gear, matching center values and distinct left and right values in the same order. Otherwise direction stays unknown.
- PE11, the existing excluded MCU traffic and button reports `0x10`, `0x11`, `0x13` and `0x1C` are not candidates. The logo and prompt timing are not used as evidence.
- A video change needs every turn in both cycles to differ from the fixed image by at least twice the center floor plus 1.0, and the second left and right holds to resemble their own first holds more than the opposite side.
- COMBINED compares the Park and Reverse candidates.
- NO VIDEO SIGNAL, NO REVERSE EVENT and NO ANGLE DATA are reported distinctly. DECODED STEERING ANGLE is always NONE.

### Logs and privacy

Each session directory `camsteer-<name>/` holds `angle-signals.log`, `angle-mcu.log`, `camera-last.txt` and the answers. `camsteer-events.log` records timestamped events. Private MCU payloads stay redacted by the existing MCU service (`ZCD_MCU_REDACT=1`). The monitor shows only receive command counts. The earlier `angle-mcu.log` is set aside during a session and put back afterward. These tests disarm MCU transmission and send no MCU command. The host stand-ins used by the tests are not packaged.

## 7. Validation

`tools/run-0103-offline.sh` with `ZCD_SPLASH_EMBED=1` and `ZCD_TOYOTA_KIT` ended with `RUN_0103_OFFLINE_OK` and `PREDEPLOY_0103_OK`.

| Suite | Result |
|---|---|
| `test_0105r2_camsteer.py` | 14 passed: repeated direction, reverse-only, single cycle, button exclusion, skipped window, separate video change, no signal, video loss, report refusal, menu and frame difference, no transmission, preset, unsafe preset, factory checks |
| `camsteer_preset.py` | `PRESET_OK`, `KIT_NESTED_IDENTICAL files=6`, `KIT_OK` |
| `test_0105r1_splash.py` | 7 passed |
| `audit_factory_config.py` | `FACTORY_CONFIG_OK` |
| Existing 0102 to 0105 suites | `test_0102_mcu_tx.py` 4, `test_0103_offline.py` 6, `test_zcd_play.py` 11, `test_play_kernel.py` 7, `test_suniv_mix.py` 6, `test_0105_offline.py` 21, `test_0104_angle.py` 12 passed; `ARM_SYNC_PTR_REPLAY_OK`, `STEER_MUSIC_OK`, `REVERSE_0104_OK`, `EQ_0104_OK` |
| `test_0103_package.py` | 415 passed, 0 failed. The 64 new checks cover live video loss and recovery, automatic reverse, the signal monitor, no signal, STOP, skip and retry, missing preset and camera helper, cleanup, PE11 restoration, combined and separate sessions, factory comparison and log privacy. |

An independent audit (`AUDIT_0105R2_OK`) extracted the package again. Compared with 0105R1 the changed files are the build identity, manifest, preset, `init`, both guide scripts, `zcd-cam-preview`, `zcd-fb-menu` and `zcd-input-watch`. The audio, FM, MCU, speaker, PE11 and camera-script files are byte-identical. No mock switch, update image or factory configuration file is packaged. A chroot run of the host-built `init` confirmed the splash result handed to the menu and the fallback paths. The boot command is byte-identical to 0105R1.

| Memory | Result |
|---|---|
| Unpacked | 9975945 bytes, against 9937708 for 0105R1 |
| cpio | 9992704 bytes |
| gzip | 4189713 bytes |
| Limits | 20 MB unpacked budget, 6 MB load slot from `0x81000000`, 26696 kB available RAM |
| Long session | 740 kB VmRSS for the MCU service check |

Both SPI backups kept SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

## 8. Limits

- All behavior was validated on the host with stand-in devices. The radio has not booted 0105R2.
- In 0104, PE11 was observed at mux 7 and the embedded guidelines stayed fixed. Whether PE11 changes in Reverse under Linux remains to be seen.
- AUTO REVERSE depends on PE11 and on video being present in Reverse.
- A coarse luma difference can be caused by anything moving in the scene or by exposure changes, and can miss thin guidelines. The driver's observations are recorded beside it.
- A repeated candidate field is a correlation. No decoded steering angle is available on this radio.
- The main-menu buttons are shorter than in 0105R1 to make room for the new entry.
