# 0104 offline media-path diagnostic

0104 is prepared offline after the 0103R2 return and an independent check of Codex `7057d0b`. The card was not accessed. No MCU, amplifier, codec or AuxDevice command was transmitted to hardware during this pass. SPI and MCU firmware were not modified. Abe should not repeat 0103R2.

Build `ZCD7106-20261228-0104` keeps the 0103 filenames, the live marker, the approved MCU command set and the heard Bluetooth and FM routes. Output is in `output/0104`. The installed 0103R2 package stays preserved: initramfs `4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436` (4022452 bytes) and boot script `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF` (19295 bytes).

## Offline hashes

| Artifact | SHA-256 | Size |
|---|---|---|
| initramfs `zcd-0103.cpio.gz` | `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` | 4097710 |
| boot script `f1c-boot-0103.scr` | `0CA110137932C811071ED8AEA8E8420BDBB5FD83F194EF0EFA8DD85706A45F13` | 19295 |
| boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` | 19223 |

Packaged `/etc/zcd-0103-hashes`:

| Name | File | SHA-256 |
|---|---|---|
| init | `/init` | `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F` |
| menu | `/usr/bin/zcd-menu.sh` | `91D2DF90EE31D18E67B3FB17AD6FA2023E73D2303A01D4EAA6C94F1BD905BCA9` |
| guide | `/usr/diag/zcd-0103.sh` | `53268A01210753F40919511FAF366F887EBF2C8B02908DCFE081ECE3994AE144` |
| collect | `/usr/diag/zcd-0103-collect.sh` | `59161A3C1401710CE506D1292CC26C7E1C0A6A6A8E728D4BDCCB9FAF627E8097` |
| coverage | `/usr/diag/zcd-0103-coverage.csv` | `2C1BF74C3035407C941CF4F083232503EFF80389551F742176DEDF30353D04E7` |
| mcu | `/usr/diag/zcd-mcu-svc` | `0777820936793203CAE1A08889C665D9EE23AEFE2DB8E3F6CAAE6F433FCC16F8` |
| aux | `/usr/diag/zcd-aux.bin` | `4632B75BC0FAEF9E7BCDE8B8109643056078DAF5E5B310A05BBA78DCB3B4CF40` |
| audio | `/usr/diag/zcd-audio-func.sh` | `FD7BB2B26930FD832EC8418091BFD9FBD08FCC2E7027A30A417BF74495CF175F` |
| fm | `/usr/diag/zcd-fm-test.sh` | `C650D38B772266071557B4F9482F8ACCAF2DD04B606BC92C091A0A143C4FA973` |
| fmbin | `/usr/diag/zcd-fm.bin` | `708B8759DBF61347CD78DD824B8590DAE22519851A6E7063678F8DC59DFA487A` |
| play | `/usr/diag/zcd-play` | `5D26B2F167ACDD5947CF5A53F231615B3D071A8B1156200FC68A99F7DB9530C6` |
| fb | `/usr/diag/zcd-fb-menu` | `585DA01878F3640FBD771C08F419377BAE255DEA96CCCE4CE121672CF03759E5` |
| touch | `/usr/diag/zcd-touch-choice` | `491811BA5FED8AF193CFCC1B54BDBF3CF394F453BE2236344F5D495E53EAB009` |
| input | `/usr/diag/zcd-input-watch` | `BDCAE25DD9FF79FC0BBB10822A3CE0D8825B7419486998B82BDBD7C28A5F1996` |
| reg | `/usr/diag/zcd-reg` | `4630A931482B07E55FBFBA973CB0FF2B0D6BBD99D5A7DCCE0B8362E1EB729D52` |
| camera | `/usr/diag/zcd-camera-preview.sh` | `9078ED3A0A6E7E256D3A471E0D3C2CF86FE243637A039F906A1E2970253D0372` |
| campreview | `/usr/diag/zcd-cam-preview` | `25D814104305D865C3E27834CDAADDBC5138FC1153C6A7C77F2F1E3E6B142941` |
| live | `/etc/zcd-live.conf` | `9FC80E29A94558D05645D626F50D4EB3B68129F083117F1CD920BC0BB8669DE8` |

Unpacked initramfs 9767517 bytes. The previous package, initramfs `E3C7F357E628E914FAF6A5BF789EECEC1BF9D71BE7310872A1D01DD6242C62A8` (4086120 bytes) and boot script `904BDEF2C2B4A7B418C09B3A77D65D769A1D56A9B19ECC2812333777E350EFC7`, is superseded and kept in `output/0104-pre-phone`. The package before the speaker section, initramfs `2DDFC4E19CC4BE8DFB3DC987645272660F2082ED9E0AFF259EF1AFEBDAFAC397` (4084086 bytes) and boot script `19D59C920266E7E0BF80E56C4BC253FA518C34D914CDE8CB13C7DAFE7EBDC788`, is superseded and kept in `output/0104-pre-speakers`. The earlier pre-steering package, initramfs `E3F55C5E202A9F244E29D166958C36A5E76BB2821BD5AB622F35F8A7FCC16C65` (4022659 bytes) and boot script `49E83DE070ED905E966BFA0819090A5E5323A4139AB4FD24735F2647AD6D83BF`, is superseded and kept in `output/0104-pre-angle`. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Card not accessed, so boot magic was not read. Abe has not seen this build. Do not write the card until a later write is approved.

`PACKAGE_TESTS passed=279 failed=0`. `EQ_0104_OK`. Player tests 11. Steering-angle and camera tests 12. `REVERSE_0104_OK`. `PREDEPLOY_0103_OK`. `RUN_0103_OFFLINE_OK`. Saved capture replay was skipped because those private captures are not present. Sensitive MCU captures stay off git.

## Independent 0103R2 playback check

Codex `7057d0b` recorded the repeat XRUNs and the sustained STOP. The saved return logs match that distinction.

| Play log | accepted | writes | xruns | drain | result |
|---|---|---|---|---|---|
| `a_media` try 1 and try 3, `a_mixer`, `a_left`, `a_right`, `a_fad0`, `a_fad30`, `a_bal0`, `f_media`, `r_audio` twice | 96000 | 1 | 0 | OK | OK |
| `a_pre` | 96000 of 288000 | 2 | 1 | FAIL | FAIL |
| `a_mute` | 96000 of 768000 | 2 | 1 | FAIL | FAIL |
| `a_vol` | 192000 of 768000 | 3 | 1 | FAIL | FAIL |
| `a_knob` | 96000 of 1152000 | 2 | 1 | FAIL | FAIL |
| `a_long` | 41990 of 576000 | 1, partial 1 | 0 | FAIL | FAIL, `stop=1` |

Every XRUN is `errno=32` with `norestart=1`, and each one landed exactly after a completed 96000-frame WAV. The 0103R2 player wrote the whole WAV in one blocking `pcm_writei`, then started the next WAV. After that first write returned, about one 4096-frame buffer remained. At 48 kHz that is about 85 ms. The next WAV write could miss the remaining queued audio. `stop_threshold` equalled the buffer, and `PCM_NORESTART` made the underrun fatal.

`a_long` did start. Commands show `PLAY start pid=14747 repeat=6` at 00:25:36. Collector sample 00:25:37 shows `pcm=state:RUNNING`, `DAC_DPC=0x8002B000` and `OM_DACA=0xCCE48414`. At 00:25:38 the menu logged `PLAY not ready ACTIVE 23958` and then `playback did not become active`. The wait helper returned 143 because STOP was set, even though playback was already ACTIVE. The player then accepted 41990 frames, discarded 54010, recorded `stop=1` and `xruns=0`.

Eleven player logs completed with `drain=OK`. A completed ALSA drain is not electrical proof and is not cabin proof. Hearing results for those completed Linux tones stayed NOT HEARD, except `f_media`, which was PARTIAL.

## 0104 player repair

`zcd-play` now keeps one PCM stream and feeds period-sized chunks. When a repeated WAV ends, the next chunk starts at the first frame of the same WAV, so the WAV boundary no longer opens a gap. Short writes are retried. A zero or negative write fails. An XRUN is counted, logged with `norestart=1`, and fails the play. STOP still ends the stream and classifies `stop=1`. Drain still requires a requested drain, a witnessed DRAINING interval, terminal pointers and no XRUN. The 96000-frame tone is 93 periods of 1024 plus a last chunk of 768 frames.

Host fixtures cover complete drain, short writes, XRUN refusal, drain timeout, pointer regression, a 96000-frame tone, a three-pass repeat, short writes across a repeat, and an XRUN during a repeat. A host mock counts frames. It does not wrap the WAV samples. The ARM player is the radio path.

`z_play_start` now treats STOP after an ACTIVE PCM snapshot as ready, logs `PLAY ready before STOP`, and leaves STOP classification to the hold. A wait failure without ACTIVE still fails as not ready.

## Heard paths versus silent Linux media

Bluetooth music and FM 106.7 were both HEARD through the vehicle speakers under Linux. The shared amplifier and speaker path can operate under Linux. The remaining silence is on the Linux media signal path.

| Stage | Bluetooth heard | FM heard | Linux media silent |
|---|---|---|---|
| Hearing | `b_play`, `a_btbase` and `f_bt` HEARD | `f_listen` HEARD, rssi 101, stereo 1 | completed DAC and mixer tones NOT HEARD |
| AuxDevice | factory restore `0x50` then `0x54` | `0x42` then `0x46` | factory media `0x49` then `0x4D` |
| MCU | `0x83` then `0x84` | `0x83` then `0x84` | `0x83` then `0x84` |
| SoC PCM | closed | closed | RUNNING, 96000 frames, `drain=OK` |
| `DAC_DPC` | `0x00000000` | `0x0002B000` | `0x8002B000` while RUNNING |
| `OM_DACA` | `0x00000000` | `0x3F048414` | prepare `0xCC068614`, playback `0xCCE48414` |
| Headphone | volume 0 | volume 20 | volume 20, switch On |
| Mixer fields | not used | FM analog | `dvol=43 dac_en=1 hpvol=20 hppa=1 ldac=1 rdac=1 lhpis=0 rhpis=0` |
| Electrical output | unmeasured | unmeasured | `electrical_output=UNMEASURED` |

0103R2 already applied the factory media modifier `0x4D`, MCU unmute, volume 20 and a clean drain. Those steps did not make the Linux tone audible. `lmute=1` matches Headphone Playback Switch On and is not a muted-path finding. The mixer route was also NOT HEARD, with `OM_DACA=0xFDE28214` and `lhpis=1 rhpis=0`. Copying the FM analog value onto the media route is not justified by this comparison. Codec gain stays at 20. No new MCU command is added.

Factory media startup still uses the SoC codec PLAY path. Factory Bluetooth uses source `0x50` and does not need Linux PCM. Factory FM uses the tuner, mixer FM input and AuxDevice `0x42`/`0x46`. 0104 keeps those heard routes unchanged.

## FM-path DAC isolation

`f_daconfm` keeps the heard FM tuner, FM mixer switches, FM analog `0x3F048414` and AuxDevice `0x46`, then adds the Linux DAC mixer switches and plays one tone at volume 20. The prompt asks whether the Linux tone is heard with FM still selected. FM may still be audible during that prompt. A HEARD or NOT HEARD answer is cabin evidence only. It is not an electrical measurement. Each earlier FM step still stops the tuner in cleanup, so this step brings FM up again before the mix.

## Vehicle and unfinished tests

Reverse discovery stayed PARTIAL. Three windows recorded 0 events, PE11 stayed 0, and LRADC stayed `0x20`. Steering presses that were started recorded 0 events, and the remaining steering tests were skipped. Headlights recorded 9 input events with ADC chatter 32, 35 and 39, while the sampled GPIO values did not change. The other vehicle input recorded 6 events and the same ADC chatter, including one sample of 34. That chatter is not a proven headlight GPIO. Camera preview PASS. USB detected `22d9:2765`. PE2 stayed data 0 and observe-only. Volume stayed 20. MCU link passed twice. Successful transmits were `0x83` 65 and `0x84` 32.

Front panel and telephone have no 0103R2 results. 0104 keeps both sections and logs that they were unfinished. Bluetooth, speakers, FM, camera and MCU tests stay in the same session.

## Bluetooth speakers, EQ and telephone route

Codex's [0103R2 verified status](0103R2-verified-status.md), merged in PR #25 and PR #26, was rechecked against the immutable SPI backup and the saved 0103R2 logs. `tools/audio/audit_0104_eq.py` compares the factory tables and switching code with the compiled `zcd-aux` helper.

### Loudness

Desktop `0x8408` accepts only the base sources `0x41`, `0x42`, `0x43`, `0x49` and `0x50` and caches that byte. Loudness setter `0x83AC` always passes the cached base to AuxDevice ioctl 9, which writes `base | 0x44` when off and `base | 0x40` when on. The factory EQ screen labels flag 0 as "Loud Off" and a nonzero flag as "Loud On".

The guide stores each unmodified base separately. `z_loud` accepts only these three bases and always derives the byte from them. `zcd-aux plan-mod` refuses a modified byte such as `0x54`.

| Source | Base | Loudness on | Loudness off | Test |
|---|---|---|---|---|
| Bluetooth | `0x50` | `0x50` | `0x54` | `k_loud`, off, on, off, on, off |
| FM | `0x42` | `0x42` | `0x46` | `f_loud`, off, on, off |
| Linux media | `0x49` | `0x49` | `0x4D` | `a_loud`, off, on, off |

If a loudness test is interrupted while on, cleanup turns loudness off from the same base before the protective mute.

### Volume

The factory AuxDevice range is 0 to 39: 0 is `0x3F`, 20 is `0x13`, 30 is `0x09` and 39 is `0x00`. The 0104 path now accepts the whole range. Every test starts at 20. Values above 20 are reached only by a deliberate user adjustment, and each test returns to 20. Codec DAC and headphone gain stay at 20. `z_auxvol` refuses anything outside 0 to 39. The older `apply_live_volume` used by earlier packages is unchanged.

### Factory EQ presets

AuxDevice ioctl 6 at `0xB84` reads a bass and treble pair from `0x1E48`. The earlier helper treated this table as an input table. Desktop slot `0x608` calls ioctl 6, and the EQ screen at `0x39CE0` and `0x39D34` cycles presets 0 to 3. The label drawn at `0x3AFB8` comes from the same state field.

| Preset | Label | Bass | Treble | Bytes |
|---|---|---|---|---|
| 0 | User | 0 | 0 | `67 77` |
| 1 | Classic | +3 | +1 | `6C 7E` |
| 2 | Rock | +4 | +6 | `6B 79` |
| 3 | Pop | 0 | +4 | `67 7B` |

Factory firmware reapplies the user's own bass and treble when returning to User. AuxDevice has no other presets. The theme contains Jazz, Normal and Off bitmaps, but no recovered code selects them.

### SPEAKERS AND EQ section

Bluetooth music stays open through this section, so familiar music keeps playing between tests. The route is closed if a test fails, is skipped midway or is stopped, and at the end of the section.

The factory balance pad at `0x39278` computes balance as the horizontal position minus 15 and fade as 15 minus the vertical position. AuxDevice ioctl 14 and 15 add 15. The left of the pad is therefore low balance and the top is high fade. The expected locations below come from that pad and match the PT2313 channel names. Physical wiring is still unverified.

| Test | Expected | Balance | Fade | Open channels |
|---|---|---|---|---|
| `k_base` | all speakers | 15 | 15 | all |
| `k_c80` | front left | 0 | 30 | `80` |
| `k_ca0` | front right | 30 | 30 | `A0` |
| `k_cc0` | rear left | 0 | 0 | `C0` |
| `k_ce0` | rear right | 30 | 0 | `E0` |
| `k_bal0` | left speakers | 0 | 15 | `80` and `C0` |
| `k_bal30` | right speakers | 30 | 15 | `A0` and `E0` |
| `k_fad30` | front speakers | 15 | 30 | `80` and `A0` |
| `k_fad0` | rear speakers | 15 | 0 | `C0` and `E0` |
| `k_restore` | all speakers | 15 | 15 | all, after one speaker |

Answers are CORRECT, WRONG SPEAKER, MULTIPLE SPEAKERS, NOT HEARD, REPEAT and SKIP. WRONG SPEAKER opens a second page for the actual location. Each answer goes to `speaker-map.log`, and the speakers return to center. `speaker-channels.conf` records `channel_80`, `channel_A0`, `channel_C0` and `channel_E0` for production. `verified=1` is written only on hardware when the four channels map to four different corners.

| Test | Comparison |
|---|---|
| `k_vol` | 20, 12, 20, then manual 0 to 39, back to 20 |
| `k_bass`, `k_treble` | 0, +7, -7, 0, then manual -7 to +7, back to 0 |
| `k_balance`, `k_fade` | manual 0 to 30, back to 15 |
| `k_loud` | off, on, off, on, off |
| `k_flat` | Rock, then flat |
| `k_user` | user bass and treble, Classic, the same user pair again, then neutral |
| `k_classic`, `k_rock`, `k_pop` | neutral, preset, neutral |

If a tone test is interrupted, cleanup resets bass and treble before the protective mute. RCA and subwoofer outputs are recorded as unavailable.

### Bluetooth

All ten non-play Bluetooth stages on 0103R2 ended PASS and music was HEARD. Automatic startup connection is owner-reported, with early MCU evidence: the first Bluetooth state was already connected at 24.3 seconds. `b_auto` asks the user to leave the phone alone and records the time and state of the first connection report. A PASS needs both the user's confirmation and an MCU connection report.

The saved capture supports these field assignments. They remain candidates until `b_meta` confirms each one on the radio.

| RX | Field | Evidence |
|---|---|---|
| `0x30` | title | 16 distinct values |
| `0x31` | artist | 16 distinct values |
| `0x32` | album | 10 distinct values |
| `0x33` | duration | high byte minutes, low byte seconds |
| `0x34` | position | same encoding; seconds never above 59 and never past the duration in 3067 samples |
| `0x19` | connected phone name | length-prefixed text |
| `0x15` | caller number | length-prefixed number and a 0 or 1 trailer |

Factory UART_COM stores `0x30` to `0x32`, but no getter was recovered. The other Bluetooth control tests stay in the BLUETOOTH menu and are left out of the full sequence.

### Navigation audio

`b_nav` is an optional parked test. Bluetooth music plays while a Waze or Google Maps sample instruction is played from the phone. Six answers are recorded separately: instructions heard, music reduced, music paused, instructions clear, music returned and previous volume restored. Either reduction or pausing counts as making room for the instruction. This covers Bluetooth navigation only.

### Telephone route

On 0103R2 the silent call followed a STOP of `a_long`: `0x84` at 25:35, STOP at 25:36, player stopped and cleanup `0x83` at 25:38, audio shutdown at 25:40, outgoing call at 25:42, speaking at 25:43 and call end at 26:26. No route was reopened and no `0x84` was sent during the call.

Factory `app_root` handles calls automatically:

1. `0xB740` sees a change of call state and calls `0xB4DC`.
2. Entering a call state, `0xB64C` reads the mute flag through desktop slot `0x648`. If set, it clears the flag and unmutes.
3. `0x3684` closes the current application and remembers it, and `0x364C` opens `app_bt`.
4. `app_bt` selects the Bluetooth volume plane at `0x1A614`, and `0x1A4D4` selects source `0x50` and unmutes. The handler at `0x196BC` unmutes for every call state.
5. When the call ends and `app_bt` was opened automatically, a countdown of 20 starts. At `0xC7D8` it closes `app_bt` and restores the previous application through `0x3C10`.
6. Closing `app_bt` mutes and selects `0x49` unless a call is still active, and restores the normal volume plane.

No host microphone route was found for calls. `app_root` opens only the FM, CTRL, USER and PLAY audio devices, and `b:\AUDIO\REC` is opened only by the media recorder. The microphone appears to be handled on the Bluetooth or MCU side. That is an inference, and the guide logs `MICROUTE host=none`.

`z_call_route` opens source `0x50` with the loudness modifier, centers the speakers, sets the call volume and sends `0x84`. `CALLROUTE` lines record source, volume, mute state, mute reason, call state and the MCU flags.

Mute reasons are boot, cleanup, transition and user. A cleanup or transition mute is lifted for a call. An intentional user mute is kept: the guide asks before opening call audio and restores the user mute afterward. STOP disables automatic call handling and leaves audio muted.

| Test | Scenario |
|---|---|
| `p_in`, `p_reject`, `p_answer` | incoming detection, reject `0x86`, answer `0x87` |
| `p_audio` | call output selection and both audio directions |
| `p_xfer` | `0x93` to the phone and `0x93` back to the radio |
| `p_end`, `p_return` | end `0x85` and music return |
| `p_frombt`, `p_fromfm`, `p_fromlinux`, `p_frommenu` | incoming call during Bluetooth, FM, Linux audio or no audio |
| `p_out` | outgoing call placed from the phone |
| `p_muted` | incoming call while the user has muted audio |
| `p_auto` | a call arriving on the main menu or between tests |

Each scenario opens its source at volume 16, so the restored volume can be told apart from the call volume 20. The user may change that volume or mute while waiting. When the call arrives, the guide closes the source under mute and opens the call route. The call page offers ANSWER, END CALL, SWITCH AUDIO, MUTE and volume. Each call command still needs its own confirmation. The call can also be answered or ended on the phone. After the call, the previous source, volume and mute state are restored.

The user then answers separately whether the caller was heard through the car speakers, whether the caller heard the user through the radio microphone, whether music paused, whether music resumed, whether the caller number and name were correct, and whether the previous state was restored. PASS requires both audio directions. A call that never reached conversation cannot pass. The caller number is shown on screen and only its length is saved. No caller-name field was observed in the saved capture.

`p_autoon` enables automatic call handling for the rest of the boot. It is offered after Bluetooth in the full sequence and at the start of the TELEPHONE menu. It acts on the main menu and on prompts between tests. It does not interrupt a running test, the telephone section or key-off.

### Session scope

The full sequence is MCU, Bluetooth, automatic call handling, speakers and EQ, audio, FM, panel, steering angle, camera, vehicle, USB and telephone. Keypad, phonebook and call history remain in the TELEPHONE menu. The optional remote-button tests are labeled REMOTE BUTTONS and stay outside the full sequence.

## Results, progress and resume

`evidence.tsv` records for every attempt the completed software commands, the observed hardware responses and the user's answer. Its class is `software_completed`, `hardware_observed`, `user_confirmed`, `unknown`, `skipped` or `failed`. An I2C acknowledgement or a running PCM stream is a hardware response and says nothing about sound in the cabin. The summary counts each class.

Results are appended and never replaced. After every test, `attempts.tsv`, `evidence.tsv`, `progress.txt`, `speaker-map.log` and `speaker-channels.conf` are copied to the SD card. On a later boot, earlier results move to `ZCD7106-20261228-0104-prev-N` before anything new is saved.

When a section or the full sequence already has completed results, RESUME keeps those results and runs the rest. Stopped, failed, unavailable and skipped tests are offered again. START OVER runs everything and keeps the earlier results in the history.

SKIP on a yes/no question ends that attempt as SKIPPED, keeps the answers already given and runs cleanup.

## Steering angle and parking guidelines

Abe's vehicle has no steering-wheel buttons. The feature to reproduce is the factory dynamic reversing guidelines, which change with the steering wheel while reversing. Codex `c3fe4ab` on `codex/check-r2` was checked against the immutable SPI backup and the saved 0103R2 logs, and its findings hold.

### Factory firmware

`tools/audio/audit_0104_reverse.py` decodes both MINFS images and the kernel from the hash-checked backup.

| Area | Finding |
|---|---|
| Camera start | `app_root` `0x40638`, log `com_video_in_open tvd_channel=%d` at `0x40760`. Installs and opens `c:\mod\video_play.mod`, selects the channel (ioctl 4), starts (ioctl 0), sets the crop rectangle (ioctl 12) and checks the signal. |
| Camera stop | `0x40710`, log `com_video_in_close tvd_channel=%d` at `0x407F0`. Stops (ioctl 1), removes the no-signal layer, closes and uninstalls the module. |
| Callers | `aux_in` (`0xF45C`) and `app_videoin` (`0x97F2C`). |
| TVD input | `video_play.mod` loads `tvd.drv`, `di.drv` and `mp.drv` and opens `b:\USER\TVD`, `b:\DISP\DISPLAY`, `b:\MP\MIXER`, `b:\USER\DI` and `b:\UVC\WEBCAM`. Ioctl 5 reads the standard and ioctl 6 the signal. `cvbs_para` is `mode=0 channel=1 index=1 system=0 enable_3d=1 dir=0 pic=1`. |
| Reverse detection | Desktop slot `0x63C` (`0x2C70`) reads `key_ic_para/reverse_det` (`0x2CC0`), configured as PE11 input with pull-up. A pin read of 0 is reported as reverse. |
| Reverse polling | `app_root` timer `0x37`, period 20, calls `0x94A4`. When reverse is active it waits 90 ticks, rechecks and creates `app_videoin` (`0x98340`). When reverse ends it posts the close message. A boot-time check at `0x3DAC` can also open it. |
| Early boot reverse | The kernel reads `back_io_used=1`, `back_io_data=0` and `back_input_io` PE11, opens `video_play.mod` and leaves when reverse ends. |
| Overlay | `app_videoin` creates one GUI layer and draws language string `0x32CB`, "Reversing". A 500-tick timer clears it once a signal is present. Without a signal `c:\res\nosignal.bmp`, a plain blue screen, is shown. |
| Graphics | None of the 707 theme bitmaps is a parking guideline. The only AUX graphic is `AUX_IN_AUX_LOGO_BMP`. `res/` holds logos, a font, the no-signal picture and a sound. |
| Terminology | No match for reverse trajectory, parking or dynamic guidelines, rear view, steering angle, backcar, carback, track line, CAN bus, radar, 倒车, 倒车轨迹, 动态轨迹, 方向盘转角, 辅助线 or 倒车辅助线 in UTF-8, UTF-16LE or GBK. |
| Steering menu | `setting_steer.c`: `setting_steer_send_kpad` at `0x8A6A0` and `steer_com_key` at `0x8B230` handle keypad learning. |
| Vehicle bus | No CAN configuration section. Only `uart_para0` and `uart_para2` exist. |
| Vehicle flags | `parking=1` is the brake and video-lock switch. `Parking_det` is PE10 input with pull-up. `ZCDParking=0` selects 7106 V2.0. `output_format=1` is PAL. |
| Hidden settings | No factory password, mirror or flip camera setting was found. `nosignal_pic` and `kernel_cvbs_para` have no consumer string in any decoded module. "Camera Model" is a photo EXIF label. |
| MCU receive | `0x10` and `0x11` feed KEY_IC lookup tables. `0x1C` stores 11 bytes used by keypad-learning value selection. `0x1D` stores 6 bytes and posts an event. `0x1E` copies up to 20 bytes. `0x40` is ignored by KEY_IC, `0x41` is `kadc_max`, `0x42` is a table and `0x50` shares status with `0xD0`. None is consumed by `app_videoin`. |

The factory host firmware has no recovered guideline renderer, steering-angle calculation or CAN decoder. The most likely explanation is that the guidelines are already in the incoming composite video, drawn by the camera, an inline overlay box or the vehicle. That is a hypothesis until the color preview is observed.

No public documentation for ZCD7106-6925C-V2.0 or MCU V129.49 was found. The 7023B manual describes automatic rear-camera display from a reverse trigger wire. Aftermarket trajectory cameras include motion-sensor models whose lines move only while the vehicle rolls, and cameras or inline overlay boxes that read steering angle from the vehicle bus. A stationary test would show a motion-sensor camera's lines as fixed.

### 0103R2 camera and reverse

Both previews used `/dev/video3`, `sun4i_tvd`, input 1, 720x576 NV12 and 31 frames in eight seconds, displayed as luma only. Reverse discovery ran separately and recorded PE11 at 0 without mux state. `PE_CFG0=0x37777755` and `PE_DAT=0x00001000` were logged. `PE_CFG1` was not.

### Color camera

`zcd-cam-preview` converts NV12 luma and chroma to RGB with BT.601 limited-range coefficients for 16 and 32 bit framebuffers. Nothing is drawn over the image. `--gray` keeps the luma-only path, and a missing chroma plane or a non-NV12 format falls back to it. The CAMERA menu has an optional grayscale fallback preview.

Before display, every third raw frame is summarized numerically: mean luma, mean chroma and a count and horizontal centroid of saturated red, yellow and green pixels in the lower half. This is a heuristic for embedded guidelines and stores no pixels.

Original frames are saved only after ALLOW ONCE on a separate prompt. They go to `private/camera` on the SD card, at most 12 per run, and are excluded from git.

### Guided sequence

`g_angle`, STEERING ANGLE AND PARKING GUIDELINES, replaces the eight wheel-button prompts in the full sequence. The optional remote-button diagnostic stays on the REMOTE BUTTONS menu.

| Stage | Gear | Wheel |
|---|---|---|
| 1 | Park | centered |
| 2 | Park | left |
| 3 | Park | center |
| 4 | Park | right |
| 5 | Park | center |
| 6 | Reverse | transition into reverse |
| 7 | Reverse | centered |
| 8 | Reverse | left |
| 9 | Reverse | center |
| 10 | Reverse | right |
| 11 | Reverse | center |
| 12 | Park | return to park |

Each stage records before, move, hold and after phases and advances on a timer, so no touch is needed while steering. DONE, SKIP and STOP are available on every stage. The vehicle stays stationary with the brake pressed. While the decoder reports a signal, video fills the top 392 rows and the prompt and buttons sit in a strip below it. Without a signal the stage is shown as a full page.

FM 106.7 plays briefly before the sequence and again after the camera closes, so the audio-return question has a reference that was heard on 0103R2. No MCU, AuxDevice or FM command is sent while signals are recorded.

### Signal discovery and report

`zcd-input-watch --angle-record` writes `angle-signals.log` with monotonic timestamps: stage markers with gear and wheel, PE11 mux, pull and data, PE and PF data, LRADC, Linux input events, any existing CAN interface and camera state. It maps registers read-only and does not bring up or transmit on CAN. The MCU service writes every received frame to `angle-mcu.log` while `mcu-trace` exists. Telephone, Bluetooth and media payloads stay redacted, and unknown payloads that look like text are redacted too.

After the sequence the user answers whether the image was visible and in color, whether guidelines were visible, fixed or moving, followed left and right, returned to center and appeared outside reverse, whether the camera disappeared in park and whether audio returned. Answers are YES, NO, PARTIAL, UNKNOWN, SKIP and REPEAT.

`zcd-input-watch --angle-report` writes `angle-report.txt`. A steering candidate needs matching centers and distinct left and right values within a cycle, and is marked reproduced when park and reverse agree. A reverse candidate is stable in each gear, differs between gears and returns in stage 12. Clock, Bluetooth, telephone and media commands are excluded. Candidates are correlations and receive no steering-angle meaning. The report covers embedded guidelines, MCU steering, vehicle-electronics steering, whether Linux must draw guidelines, automatic reverse, steering outside reverse and what remains unverified.

## Vehicle and RESUME history

The head unit is installed in a 2007 Toyota Highlander.

Accepting RESUME after a reboot copies the earlier boot's attempts, evidence and speaker answers in front of the current history. Attempt numbers continue, and imported notes name the `-prev-N` directory they came from. If the last boot saved no results, RESUME offers the most recent preserved directory.

Revised package in `output/0104-resume-fix`: initramfs `5160D6DE16F236433B16A19D7F8156DD88BF8137362F458B7D346A9A172274CB` (4098458 bytes), boot script `B8ADD4DF69A98FED3B98BFA97DE24CEAA5A2D00A208F55D71CF689F50AF287C3` (19295 bytes), guide `2802D6D967ED991F3B041278E61F767BB0CF5A69377845CD4357E4DDAF614206`. `PACKAGE_TESTS passed=280 failed=0`. The hashes at the top of this document describe the approved package. This revision needs Codex review before installation.

## Safety

Codex should review this package independently before installation. Do not write the card until Abe approves that write. Do not send Abe to repeat 0103R2. Tests start at volume 20 and codec gain stays at 20. PE2 and A5 stay undriven. Do not send `0x0F`, `0x82`, `0x98`, `0x99` or `0x9A`. Do not write SPI or MCU firmware. Linux cabin tone FAIL stands until a later approved session hears a Linux tone.
