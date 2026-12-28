# 0104 offline media-path diagnostic

0104 is prepared offline after the 0103R2 return and an independent check of Codex `7057d0b`. The card was not accessed. No MCU, amplifier, codec or AuxDevice command was transmitted to hardware during this pass. SPI and MCU firmware were not modified. Abe should not repeat 0103R2.

Build `ZCD7106-20261228-0104` keeps the 0103 filenames, the live marker, the approved MCU command set and the heard Bluetooth and FM routes. Output is in `output/0104`. The installed 0103R2 package stays preserved: initramfs `4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436` (4022452 bytes) and boot script `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF` (19295 bytes).

## Offline hashes

| Artifact | SHA-256 | Size |
|---|---|---|
| initramfs `zcd-0103.cpio.gz` | `E3F55C5E202A9F244E29D166958C36A5E76BB2821BD5AB622F35F8A7FCC16C65` | 4022659 |
| boot script `f1c-boot-0103.scr` | `49E83DE070ED905E966BFA0819090A5E5323A4139AB4FD24735F2647AD6D83BF` | 19295 |
| boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` | 19223 |

Packaged `/etc/zcd-0103-hashes`:

| Name | File | SHA-256 |
|---|---|---|
| init | `/init` | `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F` |
| menu | `/usr/bin/zcd-menu.sh` | `2A6BA0E0D04A3D47A7A98EBFD4976FE493950C581935027AA62B00C3CA8B444E` |
| guide | `/usr/diag/zcd-0103.sh` | `20BF6A6BB8C29DDCEBF80AF5BDEE63B846FD1F70052800CADD762A3D1D965A21` |
| collect | `/usr/diag/zcd-0103-collect.sh` | `59161A3C1401710CE506D1292CC26C7E1C0A6A6A8E728D4BDCCB9FAF627E8097` |
| coverage | `/usr/diag/zcd-0103-coverage.csv` | `CACE1C8CA625AD60A60DA68FEA4A69F769F7E349FD6EF1E74C0CC34952B63069` |
| mcu | `/usr/diag/zcd-mcu-svc` | `57B034BD44BB6699E9EEE75694D96A262CB373C11ACD42DD5CCB131CB485E031` |
| aux | `/usr/diag/zcd-aux.bin` | `B0DAF753BBAA6F97B00E4A971EBB295A2A5AFE9E46ACF156C27F6F155DC35A45` |
| audio | `/usr/diag/zcd-audio-func.sh` | `6B98E2A79EF7FE7A25682BD7B136DC720B763983566B779214D118D286E4788D` |
| fm | `/usr/diag/zcd-fm-test.sh` | `8935E4020C90310519A36E070FE1052F455372AA385817A2D691334E28F3B9D7` |
| fmbin | `/usr/diag/zcd-fm.bin` | `708B8759DBF61347CD78DD824B8590DAE22519851A6E7063678F8DC59DFA487A` |
| play | `/usr/diag/zcd-play` | `5D26B2F167ACDD5947CF5A53F231615B3D071A8B1156200FC68A99F7DB9530C6` |
| fb | `/usr/diag/zcd-fb-menu` | `2209BC3A7256BFD43898FDBF62505C62E38918FE8901951FBC23DBA0595EDB41` |
| touch | `/usr/diag/zcd-touch-choice` | `491811BA5FED8AF193CFCC1B54BDBF3CF394F453BE2236344F5D495E53EAB009` |
| input | `/usr/diag/zcd-input-watch` | `60231B2623C2B71157E204AADAD47A80B6735056DDE1B74A0AD9999F0F5E8D04` |
| reg | `/usr/diag/zcd-reg` | `4630A931482B07E55FBFBA973CB0FF2B0D6BBD99D5A7DCCE0B8362E1EB729D52` |
| camera | `/usr/diag/zcd-camera-preview.sh` | `34234F5132AC335C49222B5E9F8909ECA2C35667D4B03E9EF643C6F888FE37D0` |
| campreview | `/usr/diag/zcd-cam-preview` | `402AECF4800409B490151D90DB8AAA20EB97AD7FE352AA7848B94D518E3243E8` |
| live | `/etc/zcd-live.conf` | `9FC80E29A94558D05645D626F50D4EB3B68129F083117F1CD920BC0BB8669DE8` |

Unpacked initramfs 9598857 bytes. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Card not accessed, so boot magic was not read. Abe has not seen this build. Do not write the card until a later write is approved.

`PACKAGE_TESTS passed=170 failed=0`. Player tests 11. `PREDEPLOY_0103_OK`. `RUN_0103_OFFLINE_OK`. Saved capture replay was skipped because those private captures are not present. Sensitive MCU captures stay off git.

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

0103R2 already applied the factory media modifier `0x4D`, MCU unmute, volume 20 and a clean drain. Those steps did not make the Linux tone audible. `lmute=1` matches Headphone Playback Switch On and is not a muted-path finding. The mixer route was also NOT HEARD, with `OM_DACA=0xFDE28214` and `lhpis=1 rhpis=0`. Copying the FM analog value onto the media route is not justified by this comparison. Gain stays at volume 20. No new MCU command is added.

Factory media startup still uses the SoC codec PLAY path. Factory Bluetooth uses source `0x50` and does not need Linux PCM. Factory FM uses the tuner, mixer FM input and AuxDevice `0x42`/`0x46`. 0104 keeps those heard routes unchanged.

## FM-path DAC isolation

`f_daconfm` keeps the heard FM tuner, FM mixer switches, FM analog `0x3F048414` and AuxDevice `0x46`, then adds the Linux DAC mixer switches and plays one tone at volume 20. The prompt asks whether the Linux tone is heard with FM still selected. FM may still be audible during that prompt. A HEARD or NOT HEARD answer is cabin evidence only. It is not an electrical measurement. Each earlier FM step still stops the tuner in cleanup, so this step brings FM up again before the mix.

## Vehicle and unfinished tests

Reverse discovery stayed PARTIAL. Three windows recorded 0 events, PE11 stayed 0, and LRADC stayed `0x20`. Steering presses that were started recorded 0 events, and the remaining steering tests were skipped. Headlights recorded 9 input events with ADC chatter 32, 35 and 39, while the sampled GPIO values did not change. The other vehicle input recorded 6 events and the same ADC chatter, including one sample of 34. That chatter is not a proven headlight GPIO. Camera preview PASS. USB detected `22d9:2765`. PE2 stayed data 0 and observe-only. Volume stayed 20. MCU link passed twice. Successful transmits were `0x83` 65 and `0x84` 32.

Front panel and telephone have no 0103R2 results. 0104 keeps both sections and logs that they were unfinished. Bluetooth, FM, camera and MCU tests stay in the same session.

## Safety

Do not write the card until Abe approves that write. Do not send Abe to repeat 0103R2. Keep volume 20. PE2 and A5 stay undriven. Do not send `0x0F`, `0x82`, `0x98`, `0x99` or `0x9A`. Do not write SPI or MCU firmware. Linux cabin tone FAIL stands until a later approved session hears a Linux tone.
