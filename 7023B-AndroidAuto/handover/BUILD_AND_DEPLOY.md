## 2026-12-28 0106 Bugbot follow-up

`ZCD7106-20261228-0106` was rebuilt offline after Bugbot review of PR 38 at `55b7c3f`. Initramfs `EB98D9D2ABF19352C0AC2469F92ECFF8572A20C7AE739BA3A120970F3842C912` (5218745 bytes). Boot script `3DEF37BD46B715068ABFE1F3B3A4EE24FAA004E05AD5904AE10FB45BF398B79F` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). Six Bugbot findings were already repaired in `55b7c3f`. This rebuild applies call volume on call pages, adopts tuner frequency after seek and scan, requires a one-shot Bluetooth confirm when MCU evidence is stale, and caches home artwork. Previous 0106 hashes are superseded: initramfs `0AF7057D2623F25481526A2677F0E07961065E2E245DE1D7F37CC890C5CDDFFB` (5217812 bytes), boot script `35E3EC4915F23C92605F4A45299F3A5238059C29529EE1FC11DCA662FE985F09`. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. SPI hashes unchanged. The SD card was not accessed. Offline validation: `UI_TESTS passed=74 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 0106 Codex review repairs

`ZCD7106-20261228-0106` was rebuilt offline after Codex review of PR 38. Initramfs `0AF7057D2623F25481526A2677F0E07961065E2E245DE1D7F37CC890C5CDDFFB` (5217812 bytes). Boot script `35E3EC4915F23C92605F4A45299F3A5238059C29529EE1FC11DCA662FE985F09` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). The rebuild opens FM and Bluetooth routes, restores speaker attenuation on unmute, transfers MCU ownership around diagnostics, restarts production input helpers, opens the telephone route on answer, keeps the knob watcher alive, follows call-state screens, and loads the camera wrapper before preview. Previous 0106 hashes are superseded: initramfs `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes), boot script `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB`. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. SPI hashes unchanged. The SD card was not accessed. Offline validation: `UI_TESTS passed=70 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 0106 Highlander production interface

`ZCD7106-20261228-0106` is prepared offline in `f1c200s-linux-zcd/output/0106`. Initramfs `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes). Boot script `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). Startup draws the factory Toyota splash, then the native 800x480 Highlander home screen. Settings, Diagnostics opens the packaged 0105R2 diagnostic and RETURN TO HOME. Missing UI or `/etc/zcd-ui-diag` falls back to diagnostics. The MCU service remains the exclusive UART2 owner. Latest physical return remains 0104. 0105R2 was installed and ejected at 8:17 PM ET; no newer radio return was present. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. The SD card was not accessed. Offline validation: `UI_TESTS passed=56 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 authorized 0105R2 install

Abe authorized installation of the exact reviewed `ZCD7106-20261228-0105R2` build from commit `2b471b3`, merged as `d0e4402`. Codex review passed. The artifacts in `output/0105r2` were unchanged. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). Boot script `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`. Precheck p3 `4A7ACE9E3DED3E10FEEB141D297F6FF164F94597048823A4012084369FFD6151` holds a later 0104 key-off boot and was preserved. Backups are in `output/0105r2-deploy`. The write completed at 8:12 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `EB33534F2AA797C99596B136294FE85F461C3F6959AE40515F05E3E2EE12EFF6`. p3 unchanged. Boot magic `eGON.BT0`. Live flag and build ID `ZCD7106-20261228-0105R2`. All 22 packaged hashes matched, and the splash, Highlander preset, CAMERA & STEERING menu, repaired audio player, live configuration, consent and STOP protections were verified. 0104 is kept on p2 as `zcd-0104.cpio.gz` and `zcd-0104.flag`. Earlier packages, p3 logs, kernel and recovery DTBs were preserved. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected. The radio has not booted 0105R2. Do not repeat 0104. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0105r2-live.md`.

## 2026-12-28 0105R2 CAMERA & STEERING diagnostic

`ZCD7106-20261228-0105R2` is prepared offline in `f1c200s-linux-zcd/output/0105r2`. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). Boot script `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It adds a CAMERA & STEERING menu to 0105R1 and keeps the existing 0105 work. The 0104, 0105 and 0105R1 outputs are unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R2. Offline validation passed: `PACKAGE_TESTS passed=415 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `AUDIT_0105R2_OK`.

`tools/audio/camsteer_preset.py` validates `tools/diag/toyota-highlander.json`, packaged as `/etc/zcd-vehicle-preset.json`. Set `ZCD_TOYOTA_KIT` to check the local kit and `ZCD_SPLASH_EMBED=1` to embed the local splash. Unpacked size 9975945 bytes.

Do not stage update images, `config.bin`, `app_config.bin` or `setting.bin`. Do not write the card until a later write is approved. The Highlander production UI stays separate. See `linux-zcd/docs/zcd7106-0105r2-offline.md`.

## 2026-12-28 0105R1 Toyota splash and factory configuration audit

`ZCD7106-20261228-0105R1` is prepared offline in `f1c200s-linux-zcd/output/0105r1`. Initramfs `475BFF41F963717BA9CF971F69D04A62479940CECF6036C8C0E0F10B29D597E8` (4171632 bytes). Boot script `24E0BAF0EF5D8F1832751B5A9E974B70CE00858DEAABAE9C26C86463E1CEA3D9` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It keeps all 0105 diagnostic work and adds the Toyota startup splash; the 0105 output is unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R1. Offline validation passed: `PACKAGE_TESTS passed=351 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Toyota splash: factory `apps/bg_default6.bgd` is AZ10-compressed 800x480 planar YCbCr 4:4:4 artwork. `tools/audio/extract_toyota_splash.py` converts it to a local `zcd-splash.zsp`. `zcd-ram-init` shows `/usr/share/zcd/splash.zsp` when a local build embedded it, otherwise `zcd-splash.zsp` from the FAT root, and falls back to the stage banner when neither is valid. There is no added delay, and the next diagnostic screen replaces it. The artwork stays out of git and GitHub; the local 0105R1 initramfs contains it.

Supply the splash with `ZCD_SPLASH_ASSET` or `ZCD_SPLASH_EMBED=1` when building, or copy `zcd-splash.zsp` to the FAT root when a deployment is approved.

0105R1 adds no MCU command and no hardware write. Do not write the card until a later write is approved. The unchanged 0104 tests should not be repeated. See `linux-zcd/docs/zcd7106-0105r1-offline.md`.

## 2026-12-28 0105 offline package

`ZCD7106-20261228-0105` is prepared offline in `f1c200s-linux-zcd/output/0105`. Initramfs `09D11BF7DEE116C8B02C1BFCDF496E264104E3120780B5824E6FAE3C1FFA26AF` (4119035 bytes). Boot script `053E083B683994117033F89EE369EF4D7AD2749DDD79DA331DA43C2E82DFF627` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). The inner filenames keep their 0103 names. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105. Offline validation passed: `PACKAGE_TESTS passed=348 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Real hardware requirement: 0105 executes the actual supported hardware operations on the radio. Offline simulation and mocked tests are for development validation only. The diagnostic image must not substitute simulated results, artificial playback, fake device states or hardcoded PASS results. Verified hardware functions should become reusable drivers and services that Codex's Highlander production interface can call. The Highlander UI stays separate for now. The final objective is a fully functional replacement head-unit operating system on this physical 7023B, including genuine Android Auto, Waze, Bluetooth, telephone, FM, camera, audio and vehicle controls.

The gain comparison, PE11 and new FM tuner writes need review and approval before installation. No new MCU command is added. Do not write the card until a later write is approved. Do not repeat the unchanged 0103R2 or 0104 tests. See `linux-zcd/docs/zcd7106-0105-offline.md`.

## 2026-12-28 authorized 0104 install

Abe authorized installation of the reviewed `ZCD7106-20261228-0104` build from commit `863b612`. The reviewed artifacts were unchanged. Initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes). Boot script `0CA110137932C811071ED8AEA8E8420BDBB5FD83F194EF0EFA8DD85706A45F13` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6`. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `CFD62501621261AFC88E36840B45447D4621AA91F9F70DE6E48D4E5959A92BE0`, p3 `46B48BB7CE2FC8EA882D53F321DA58DA9A6A8D1F6B6535B70CFDCC69BDDD2B41`. The write completed at 3:31 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`. p3 unchanged. Boot magic `eGON.BT0`. Live flag `ZCD7106-20261228-0104`. All 18 packaged hashes matched and all 77 full stages are present. 0103R2 is kept on p2 as `zcd-0103R2.cpio.gz` and `zcd-0103R2.flag`. Earlier packages, p3 logs, kernel and recovery DTBs were preserved. Approved MCU commands remain `0x83` `0x84` `0x85` `0x86` `0x87` `0x88` `0x8A` `0x8B` `0x8C` `0x90` `0x91` `0x93` with the existing stage, call-state, consent and STOP checks. The known RESUME history issue is present in the installed package. The revised package in `output/0104-resume-fix` was not installed. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected. The radio has not booted 0104. Do not repeat 0103R2. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-live.md`.

## 2026-12-28 0104 Codex approval and RESUME correction

Vehicle: 2007 Toyota Highlander.

Codex independently approved 0104 source commit `863b612` for installation after 285/285 package tests including saved capture replay, 12/12 steering and camera tests and 11/11 audio player tests. Abe authorized that exact package. Approved `ZCD7106-20261228-0104` in `output/0104`: initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes), boot script `0CA110137932C811071ED8AEA8E8420BDBB5FD83F194EF0EFA8DD85706A45F13` (19295 bytes), boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6`.

Known issue in the approved package: RESUME after a reboot skips earlier completed tests but does not carry their records into the new boot's history, so a later boot offers those completed tests again. Earlier results remain in the `-prev-N` directories. A fresh single session is unaffected.

A correction was built before the installation request arrived. It is kept separately in `output/0104-resume-fix` for Codex review: initramfs `5160D6DE16F236433B16A19D7F8156DD88BF8137362F458B7D346A9A172274CB` (4098458 bytes), boot script `B8ADD4DF69A98FED3B98BFA97DE24CEAA5A2D00A208F55D71CF689F50AF287C3` (19295 bytes), `PACKAGE_TESTS passed=280 failed=0`. Installation is on hold until Abe chooses which package to install. Card not accessed and boot magic unread. No live hardware transmission.

## 2026-12-28 0104 telephone switching, speakers and resume

The silent 0103R2 call followed a STOP of `a_long`: cleanup `0x83` at 25:38, audio shutdown at 25:40, outgoing call at 25:42, conversation at 25:43 and call end at 26:26. No route or unmute followed. Factory `app_root` handles calls automatically: it clears mute, closes the current application, opens `app_bt` on source `0x50` and restores the previous application after the call. No host microphone route was found for calls.

0104 adds call scenarios during Bluetooth, FM, Linux audio, no audio and user mute, an outgoing call from the phone, two-way audio transfer and optional automatic call handling on the main menu and between tests. The previous source, volume and mute state are restored. Cleanup mute is lifted for a call. Intentional user mute is kept and STOP disables automatic handling. Both audio directions, music pause and resume, and caller number and name are asked separately.

Bluetooth: all ten non-play 0103R2 stages ended PASS and music was HEARD. Automatic connection is owner-reported, with the first MCU state already connected at 24.3 seconds. `b_auto` checks reconnection without manual selection. Candidate fields are `0x30` title, `0x31` artist, `0x32` album, `0x33` duration and `0x34` position, each confirmed separately in `b_meta`. `b_nav` records six navigation answers.

Speakers: Bluetooth music keeps playing through ten speaker settings. Expected locations come from the factory balance pad and are unverified. `speaker-channels.conf` saves the confirmed mapping. AuxDevice volume now spans the factory 0 to 39, starts at 20 and returns to 20. Codec gain stays at 20. Bass, treble, balance, fade, loudness and the four factory EQ presets are compared. Loudness is derived from base `0x50`, `0x42` or `0x49`.

`evidence.tsv` separates software commands, hardware responses and user answers. Progress is saved after every test and RESUME skips completed tests.

`ZCD7106-20261228-0104` in `output/0104`: initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes), boot script `0CA110137932C811071ED8AEA8E8420BDBB5FD83F194EF0EFA8DD85706A45F13` (19295 bytes), boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes), init `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F`. These supersede the 0104 hashes below. `PACKAGE_TESTS passed=279 failed=0`. `EQ_0104_OK`. SPI hashes unchanged. Card not accessed and boot magic unread. No live hardware transmission. Abe has not seen this build. Do not repeat 0103R2. Codex should review this package before the next deployment. Do not write the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-offline.md`.

## 2026-12-28 0104 Bluetooth speakers, EQ and call route

Codex PR #25 and PR #26 findings from `linux-zcd/docs/0103R2-verified-status.md` are integrated into 0104. Loudness is derived from the unmodified Bluetooth source `0x50`, giving `0x50` on and `0x54` off. `zcd-aux plan-mod` refuses modified sources. Codec gain is held at 20 and only AuxDevice volume follows the request. The factory range is 0 to 39 and the diagnostic ceiling stays 20.

The new SPEAKERS AND EQ section uses Bluetooth music for four corner channels, balance and fade pairs, volume, bass, treble, loudness and the factory EQ presets Classic (+3, +1), Rock (+4, +6) and Pop (0, +4). Settings return to neutral after each test. The Linux-tone speaker steps were removed.

Factory `app_bt` uses source `0x50` and unmutes during calls. `p_audio` opens that route explicitly, logs route, volume and mute, and asks separately about the phone output, hearing the caller and being heard. Bluetooth controls that passed on 0103R2 and optional phone tests stay in their menus. A navigation voice test was added. Remote buttons remain optional and separate from the steering-angle test.

`ZCD7106-20261228-0104` in `output/0104`: initramfs `E3C7F357E628E914FAF6A5BF789EECEC1BF9D71BE7310872A1D01DD6242C62A8` (4086120 bytes), boot script `904BDEF2C2B4A7B418C09B3A77D65D769A1D56A9B19ECC2812333777E350EFC7` (19295 bytes), boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes), init `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F`. These supersede the 0104 hashes below. `PACKAGE_TESTS passed=232 failed=0`. `EQ_0104_OK`. SPI hashes unchanged. Card not accessed and boot magic unread. No live hardware transmission. Abe has not seen this build. Do not repeat 0103R2. Do not write the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-offline.md`.

## 2026-12-28 0104 steering angle and parking guidelines

Abe's vehicle has no steering-wheel buttons. Codex `c3fe4ab` was confirmed against the SPI backup and the 0103R2 logs. Factory `app_videoin` shows the TVD camera with a "Reversing" label, opened from desktop `reverse_det` on PE11. No guideline renderer, guideline graphic, steering-angle calculation or CAN support was found in the factory host firmware. Guidelines are most likely embedded in the incoming video. That remains a hypothesis.

0104 now shows full-color NV12 video with a grayscale fallback and replaces the wheel-button prompts in the full sequence with a 12-stage stationary STEERING ANGLE AND PARKING GUIDELINES test in park and reverse. Signals are recorded read-only with monotonic timestamps and summarized in `angle-report.txt`. Wheel buttons remain an optional menu. Camera snapshots need explicit permission and stay off git.

`ZCD7106-20261228-0104` in `output/0104`: initramfs `2DDFC4E19CC4BE8DFB3DC987645272660F2082ED9E0AFF259EF1AFEBDAFAC397` (4084086 bytes), boot script `19D59C920266E7E0BF80E56C4BC253FA518C34D914CDE8CB13C7DAFE7EBDC788` (19295 bytes), boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes), init `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F`. These supersede the pre-steering 0104 hashes below. `PACKAGE_TESTS passed=196 failed=0`. `REVERSE_0104_OK`. SPI hashes unchanged. Card not accessed and boot magic unread. Abe has not seen this build. Codex review is pending before installation. Do not write the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-offline.md`.
## 2026-12-28 0104 offline media path

Independent check of Codex `7057d0b` confirmed the saved 0103R2 play logs. Eleven player logs completed with `drain=OK`. Four repeats XRUNed at a 96000-frame WAV boundary: `a_pre`, `a_mute` and `a_knob` accepted 96000 frames, and `a_vol` accepted 192000. `a_long` became active, accepted 41990 frames, and STOP ended it with `xruns=0`. The earlier sentence that the sustained tone never started is wrong. Bluetooth music and FM 106.7 were HEARD. Completed Linux tones stayed NOT HEARD after factory media `0x49`/`0x4D`, MCU `0x84`, volume 20 and a clean drain. ALSA completion is not electrical proof.

0104 is prepared offline as `ZCD7106-20261228-0104` in `output/0104`. Initramfs `E3F55C5E202A9F244E29D166958C36A5E76BB2821BD5AB622F35F8A7FCC16C65` (4022659 bytes). Boot script `49E83DE070ED905E966BFA0819090A5E5323A4139AB4FD24735F2647AD6D83BF` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Init `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F`. The player now streams period chunks and wraps the WAV without a boundary gap. STOP after ACTIVE is classified as STOP. `f_daconfm` keeps the heard FM path and adds the Linux DAC. Front panel and telephone remain unfinished. `PACKAGE_TESTS passed=170 failed=0`. SPI hashes unchanged. Card not accessed. Volume 20. PE2 observe-only. Do not repeat 0103R2. Do not write the card until a later write is approved. Do not send Abe to the car. Linux cabin tone FAIL stands. See `linux-zcd/docs/zcd7106-0104-offline.md`.
## 2026-12-28 0103R2 return

Read-only return after the 0103R2 radio boot. The card was not written. p2 unchanged `CFD62501621261AFC88E36840B45447D4621AA91F9F70DE6E48D4E5959A92BE0`. p3 `46B48BB7CE2FC8EA882D53F321DA58DA9A6A8D1F6B6535B70CFDCC69BDDD2B41`. Boot magic unread. FAT script `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF`. SPI hashes unchanged. Earlier result directories remain. Bluetooth music HEARD with factory restore plus `0x84`. FM 106.7 HEARD rssi=101 stereo=1. Linux tones that completed were NOT HEARD with `drain=OK`. Camera preview PASS. USB detected `22d9:2765`. Front panel and telephone were not run. Steering was skipped with 0 events. MCU TX `0x83` 65, `0x84` 32, `0x88` 4, `0x8A` 1, `0x8B` 2. No telephone command. Volume 20. PE2 stayed data 0. Sensitive capture was allowed; those private files stay off git. FINISH save OK. Linux cabin tone FAIL stands. Do not repeat this session. Do not rewrite the card. See `linux-zcd/docs/zcd7106-0103-return.md`.
## 2026-12-28 authorized 0103R2 install

Abe authorized installation of the reviewed ZCD7106-20261228-0103R2 build. The reviewed artifacts were unchanged. Initramfs `4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436` (4022452 bytes). Boot script `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF` (19295 bytes). Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`, p3 `20F7CB9A830048C1154B28D515887CDCFD1DA630FF6BEB0B78B35E33F7A81507`. A first elevated attempt wrote nothing because the install log was locked. The completed write was at 12:08 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `CFD62501621261AFC88E36840B45447D4621AA91F9F70DE6E48D4E5959A92BE0`. p3 unchanged. Boot magic `eGON.BT0`. Live flag `ZCD7106-20261228-0103R2`. All 18 packaged hashes matched. START FULL TEST includes MCU, Bluetooth, audio, FM, front panel, steering, camera, vehicle inputs, USB, telephone, review and optional key-off. Approved MCU commands remain `0x83` `0x84` `0x85` `0x86` `0x87` `0x88` `0x8A` `0x8B` `0x8C` `0x90` `0x91` `0x93` with the existing stage, call-state, consent and STOP checks. Earlier 0089 through 0102 packages and p3 logs were preserved. Kernel, 12 MHz DTB and recovery DTBs unchanged. Gain stayed at volume 20. PE2 stayed observe-only. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected. Radio test not run. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO blip FAIL stands. Do not repeat 0102. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0103-live.md`.
## 2026-12-28 0103R2 offline repair

Codex `1302a57` accepted the main 0103R1 repairs and found four more issues. 0103R2 honors STOP during camera preview and other helpers, validates the `0x15` call heartbeat, separates Bluetooth confidence from UART liveness, and blanks sensitive raw UART payloads unless `m_raw` is allowed. Saved 0100 has 20 incoming-call `04 02` reports and 52 `0x15` reports under that state. Build `ZCD7106-20261228-0103R2` in `output/0103R2`. Initramfs `4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436` (4022452 bytes). Boot script `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Init `129278BAB9A44C4A6CAFEB7A969B7060ED293FE170021DDB5F6CACD5CF821976`. `PACKAGE_TESTS passed=174 failed=0`. SPI hashes unchanged. Card not accessed, so boot magic was not read. Abe has not seen this build. Do not write the card until Codex reviews 0103R2 and Abe approves that write. Do not send Abe to the car. Do not repeat 0102. See `linux-zcd/docs/zcd7106-0103-offline.md`.

## 2026-12-28 0103R1 repair after Codex review

Codex `4b7a2c8` rejected 0103. Every finding was reproduced and accepted. Repaired build `ZCD7106-20261228-0103R1` in `output/0103R1`. Initramfs `B6973B2991256F3E990DEC978D20FBC6C7CA6545127EDE8BF885D6B275EC1D85` (4020944 bytes). Boot script `19A465E2702792CD51D2639FFD6250C9871EC6E398EE3FDF4641B5108518401A` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Init `ECF81B0BE59011E8DB405370DBA0FBD84A8AA44715B86B421795CEE19137BD01`. The live marker is exact, media and FM keep their factory routes while unmuted, STOP and SKIP stop hardware actions, and TX needs an active stage. Runtime TX: `0x83` `0x84` `0x85` `0x86` `0x87` `0x88` `0x8A` `0x8B` `0x8C` `0x90` `0x91` `0x93`. Call, keypad, phonebook and history commands need one-shot consent. `0x8D` and `0x8F` are closed. `PACKAGE_TESTS passed=145 failed=0`. `RUN_0103_OFFLINE_OK`. SPI hashes unchanged. Card not accessed, so boot magic was not read. Abe has not seen this build. Do not write the card until Codex reviews 0103R1 and Abe approves that write. Do not send Abe to the car. Do not repeat 0102. See `linux-zcd/docs/zcd7106-0103-offline.md`.

## 2026-12-28 0103 offline comprehensive diagnostic

0103 is prepared offline as a comprehensive factory hardware integration and validation diagnostic. Build `ZCD7106-20261228-0103`. Initramfs `B26FCB0B186A152064276A081900945DD66109889C3DE440058312B9087C7405` (5070902 bytes). Boot script `18B2C0F20E5B499282676CC95082B3515B9AB04761B52058A8081596A5D6E2EC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Init `5360FA8AAC4126A13FD3A698E54ED1196A5B0B856EE0A408425F07A4949D289A`. All 64 MCU entries are classified. Proposed later live TX: `0x83` `0x84` `0x85` `0x86` `0x87` `0x88` `0x8A` `0x8B` `0x93`. Optional only if Abe selects: `0x8C` `0x8D` `0x8F` `0x90` `0x91`. `0x9F` stays closed. SPI hashes unchanged. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO blip FAIL stands. Android Auto projection is not in the diagnostic initramfs. `RUN_0103_OFFLINE_OK`. `PREDEPLOY_0103_OK`. Card not written. Do not send Abe to the car. Do not repeat 0102. Codex reviews this package before any card write. See `linux-zcd/docs/zcd7106-0103-offline.md`.

## 2026-12-28 remaining MCU research

Remaining research against this radio's SPI backup, extracted factory firmware, saved 0102 logs and public sources closed the recovered slot-`0x620` and desktop `D00C` caller lists. Factory EQ and Loud stay on AuxDevice, not MCU `0xB9`. AuxDevice jump recount with ARM PC+8 matches desktop ioctl 1 and ioctl 4. No public V129.49 UART dictionary was found. Nearby dumps, JieLi HSC025A, FYT/Canbox and ElektrodaBot MCU claims stay unmatched. PR 20 merge was refused on this machine. Inventory coverage stays 64. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO still only blipped. Offline only. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card. See `linux-zcd/docs/zcd7106-remaining-mcu-research.md`.

## 2026-12-27 independent MCU progress review

Independent review of Codex `95ff11e` and `d7356b4` confirmed factory Bluetooth `0x85`–`0x93`, including `0x8A` next and `0x8B` previous. `0x8C` is the keypad character send while panel ID is 7. Panel ID and local display status remain separate. RX `0x14` mapping and RX `0x16`/`0x17` Dialed/Received/Missed lists match the factory code. Steering settings send previously omitted `0x9C` and `0x9E`. Inventory coverage is now 64 direction-specific entries. See `linux-zcd/docs/MCU_PROGRESS.md` and `linux-zcd/docs/zcd7106-bt-linux-audio-compare.md`. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO still only blipped. Offline only. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card.

## 2026-12-27 independent MCU UART inventory

No new image. Card not written. Do not rewrite the card. Offline documentation only.

## 2026-12-27 0102 return

Read-only return after the 0102 radio boot. Disk 0 and Disk 1 confirmed. Card not written. p2 unchanged `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. p3 `20F7CB9A830048C1154B28D515887CDCFD1DA630FF6BEB0B78B35E33F7A81507`. Boot magic unread. FAT script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. SPI hashes unchanged.

Abe reported hearing music, and a small AUDIO blip with no real tone. Bluetooth: factory restore without `0x84` NOT HEARD; raw restore without `0x84` NOT HEARD; factory restore plus MCU `0x84` HEARD; winner `factory-mcu`. First confirmed Linux-boot cabin music. AUDIO tap HEARD is preserved separately from Abe’s later blip report. Player accepted 96000 frames and recorded `drain=OK`. Source `0x49` acknowledged. Volume 20. Sustained Linux AUDIO tone FAIL stands. FM reception PASS rssi=98 stereo=1. Abe tapped FM SKIP. Cabin UNKNOWN. MCU TX 14 complete allowlisted `0x83`/`0x84` writes. PE2 stayed mux 7 data 0. Gain stayed 20. FINISH and SD SAVE OK. Do not repeat 0102. Do not rewrite the card. Do not raise gain. See `linux-zcd/docs/zcd7106-0102-return.md`.

## 2026-12-27 authorized 0102 install

Abe authorized installation of the verified 0102 diagnostic. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`, p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35` (5045945 bytes). Live menu `E4D0C60120A0956FCBC25BBD93BF5D5DDAE6239042881B0FB0A4D2C44010E843`. Live MCU service `F9DE94D7BFDC3A2A0CD41600585B057E118984B0F32CAE5D885983A2EDF42581`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Live init `C1BCBB091F89F373E13BCE64EC1DC035367FEEA1D15262D21F049F517D2CE00F`. Flag `ZCD7106-20261227-0102`. FAT script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. Hardware-test `/etc/zcd-live.conf` is live-capable. Kernel, 12 MHz DTB and recovery DTBs unchanged. Gain stayed at volume 20. PE2 and A5 stayed undriven. SPI hashes unchanged. Card safely ejected. Radio test not run. Cabin FAIL stands. Do not rewrite the card until a later write is approved. Do not repeat 0100. See `linux-zcd/docs/zcd7106-0102-live.md`.

## 2026-12-27 0102 live MCU and speaker diagnostic

Abe named authorization for the next controlled car test: live Bluetooth AuxDevice routing, four-channel speaker restoration, factory and raw Bluetooth source plans, factory MCU mute `0x83` `55 AA 01 83 00 7C` and unmute `0x84` `55 AA 01 84 00 7B`, Linux digital playback with MCU communication, and FM listening with MCU communication. Those frames match UART_COM V7.33 ioctl 2 generic builder serialization. Electrical amplifier enable is unproven and is the purpose of the experiment.

Hardware-test package `ZCD7106-20261227-0102` is live-capable. `/etc/zcd-live.conf` sets `ZCD_LIVE_PACKAGE=1`. Live execute flags are scoped to manually selected AUDIO, FM and Bluetooth speaker stages. Simulation config `/etc/zcd-live-sim.conf` keeps `ZCD_LIVE_PACKAGE=0`. Volume stays 20. UART2 TX is exclusive and allowlisted to `0x83`/`0x84` only. PE2 and A5 stay undriven. Do not send `0x0F`, `0x82`, `0x98`, `0x99` or `0x9A`. Do not modify MCU firmware, enter update mode, write SPI flash, raise gain, or transmit from the development computer.

Offline initramfs `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35` (5045945 bytes), boot script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE` (19434 bytes), boot command `D908574A4C2D04B7D17C0C8F162AAF2237607C85CCBD04066C7182546C5D601F`, init `C1BCBB091F89F373E13BCE64EC1DC035367FEEA1D15262D21F049F517D2CE00F`, menu `E4D0C60120A0956FCBC25BBD93BF5D5DDAE6239042881B0FB0A4D2C44010E843`. `PREDEPLOY_0102_OK`. `PACKAGED_RUNTIME_OK`. `RUN_0102_OFFLINE_OK`. Preserved 0101 initramfs `C3F0B912B7BEFF61ED3C5AFACC1C6075E4CEC98F8CEB937D2D63D54A916C0597`. Card not written. Cabin FAIL stands. Installation waits for a separate write approval. See `linux-zcd/docs/zcd7106-0102-live.md`.

## 2026-12-27 0101 speaker-routing offline build

Observer package preserved: initramfs `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` (5038628 bytes), boot script `990CBED76BE9E6BD96977BAED9DFED7AC36EAB5089DDBD8BA7A72F1CEE31F05B`. Revised initramfs `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2` (5042966 bytes), boot script `884B3AE426EE63EC243355E239C51DCAAF46AB6A9DC777A76C619401AE954AC9` (19434 bytes), menu `49358E9DF8499CB455AD0025096F4C5533AEA1EAEC4ACF40143C9C27F0D73DC5`. `PREDEPLOY_0101_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0101 not installed.

## 2026-12-27 0101 offline build

`run-0101-offline.sh` passed. Initramfs `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` (5038628 bytes). Boot script `990CBED76BE9E6BD96977BAED9DFED7AC36EAB5089DDBD8BA7A72F1CEE31F05B` (19434 bytes). Boot command `E65E0B8B1FA482C1694F6BB4328DBFE94CC220A84594A17757891127236173EF`. `PREDEPLOY_0101_OK`. Card not accessed. 0101 not installed.
**0100 return 2026-12-27** Read-only return. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader. p2 unchanged `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. Live initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72`. FAT script unchanged. p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Boot magic unread. Card not written. Card not ejected.

**0100 install 2026-12-27** Abe authorized the verified 0100 diagnostic write. Disk 0 stayed the NVMe boot drive. Disk 1 was the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. p3 stayed `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Boot magic `eGON.BT0`. Live package contains initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` and player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Card safely ejected. Radio test not run.

**0100 offline speaker investigation 2026-12-27** Codex `8b8460c` removed three `tail` uses. Independent replay accepted 9/9 saved 0099 verdicts. Codex 5/5 routing claim failed without host `zcd-aux`. Packaged BusyBox qemu replay accepted the nine 0099 logs through HEARD/NOT HEARD/SKIP. Offline 0100 initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes), boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0100 not installed. Cabin FAIL stands. Do not write the card. Do not send Abe until a later write is approved. See `linux-zcd/docs/zcd7106-0100-offline.md`.
**0099 return 2026-12-27** Read-only return. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader. p2 unchanged `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. Live initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6`. FAT script unchanged. p3 `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Boot magic unread. Card not written. Card not ejected.

**0099 install 2026-12-27** Abe authorized the verified 0099 diagnostic write. Disk 0 stayed the NVMe boot drive. Disk 1 was the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback p2 `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. p3 stayed `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F`. Boot magic `eGON.BT0`. Live package contains initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` and player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Card safely ejected. Radio test not run.

**0099 offline audio routing 2026-12-27** Codex `7afce10` and `46b29aa` were independently checked against the installed 0098 package and copied 0098 logs. Capture repair was incomplete until PID, drain, two-run isolation and hearing checks were added. Window audit now requires 0098 registers, pointers 48020/48026 and first non-clock RX at 00:01:59. Offline 0099 initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes), boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). `PREDEPLOY_0099_OK`. Card not accessed. 0099 not installed. Cabin FAIL stands. Do not repeat 0098. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0099-offline.md`.
# Build and deployment

**0098 return 2026-12-27** Read-only return. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader. p2 unchanged `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`. Live initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A`. FAT script unchanged. p3 `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F`. Boot magic unread. Card not written. Card not ejected.

**0098 install 2026-12-27** Abe authorized the verified repaired 0098 diagnostic write. Disk 0 stayed the NVMe boot drive. Disk 1 was the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback p2 `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`. p3 stayed `A86A03FFD2E8E7C28C46B49401152D4826A71C0801EE35DB30282ABB8940FD46`. Boot magic `eGON.BT0`. Live package contains initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` and player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Card safely ejected. Radio test not run.

**0098 boot logo review 2026-12-27** No rebuild. Repaired initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes). Boot script `CD47AE8EBF8B1ACC931769E68BDCBE0C054EABE6A9A3C0FA41B7E605566CF32D` (19434 bytes). Boot command `475AA8B6044971F9FBABD379E9DC57FB4098FF79C401C4EE369FC22A1CED604E`. Player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Packaged FM test `B98E4DE6C079FAA47ECACFD4C4C048DFB76078AB61046A2F354D22376E65C793`. Packaged `zcd-fm.bin` remains `708B8759DBF61347CD78DD824B8590DAE22519851A6E7063678F8DC59DFA487A`. Kernel `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. `PREDEPLOY_0098_OK`. Delay-poll `23509674...88F8` and relaxed `A02AFE4C...7209` stay uninstalled. Abe authorized this exact repaired package. Card write follows the established p2 plus FAT boot-script procedure.

**0098 offline playback and FM repair 2026-12-27** Built offline into `output/0098`. Initramfs `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` (5014676 bytes). Boot script `935AB26BFA02782EA959665F796E844261A78D5763C6047ED774AFF5837974CC` (19434 bytes). Boot command `475AA8B6044971F9FBABD379E9DC57FB4098FF79C401C4EE369FC22A1CED604E`. Init `D2E68287D574E9E770F2DB52504611D3238277FD5313FAD6FC093181AF6129C9`. `zcd-play` `1C0A54053D5F42136EC1E11F5C9D767297D755403890AF45979E40EE3AF61916`. Packaged FM helper `B98E4DE6C079FAA47ECACFD4C4C048DFB76078AB61046A2F354D22376E65C793`. Unpacked 10852808, cpio 10868736. RAM-first flag `/boot/zcd-0098.flag`. Kernel load `0x80008000`, initramfs `0x81000000`, DTB `0x80C00000`, `initrd_high ffffffff`, `rdinit=/init`. `PREDEPLOY_0098_OK`. Installed 0097 and earlier offline candidates were preserved. The card was not accessed.


**0097 return 2026-12-27** Read-only return. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader. p2 unchanged `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. Live initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B`. FAT script unchanged. p3 `A86A03FFD2E8E7C28C46B49401152D4826A71C0801EE35DB30282ABB8940FD46`. Boot magic unread. Card not written. Card not ejected.

**0097 independent MCU history verification 2026-12-27** Separate offline save-repair candidate `4D3F6B04BC9FD4DBCCBF4CCF601AD3C710DF332D51E7319B7C6521BF9730A3E7` (5005835 bytes), init `18B3642D61586368E08789162E72170560FB0C533747A5212C1448FE24B1E304`, boot script `44F5195D228C6AA0B1DC2AD727489DED9BA9E9AFD861F9B7332AB8E9177636BB`. `PREDEPLOY_0097_OK`. Installed `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` and previous repair `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711` were preserved. The card was not accessed.

**0097 independent Cursor verification 2026-12-27** No rebuild. Installed staging `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes), repair `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711` (5006073 bytes) and original `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` hashes were rechecked and preserved. Repair `PREDEPLOY_0097_OK`. The card was not accessed. Do not write Disk 0 or Disk 1 until Abe approves that exact write.

**0097 independent offline rebuild 2026-12-27** Rebuilt the repaired observer package into `output/0097-offline-repair`. Installed staging archive `C61A6789…7884B` and original archive `FD12F0ED…F989` were preserved. Candidate initramfs `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711` (5006073 bytes). Boot script `3C3670118E6B618056D715E327D1EA90C99D31A38DD65ED0611EFFF57A05A782` (19434 bytes). Boot command unchanged `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719`. Helper `1747BA0398046301631F7A9DAC3390D4BA7EADF387ACFFC0B747B9C904A1DE73`. `PREDEPLOY_0097_OK`. The card was not accessed. Do not write Disk 0 or Disk 1 until Abe approves that exact write.

**0097 install 2026-12-27** Abe authorized the verified 0097 diagnostic write. Disk 0 stayed the NVMe boot drive. Disk 1 was the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. p3 stayed `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Boot magic `eGON.BT0`. Live package contains helper `4DF00E6328B4E7C36C796025038504359B5915529B51488B8994731627D311F5` and PCM watcher `75D352C0A3AE4CE82C5C76FDF87D68CA05F441DE6C46AFD8E4EA4DD669E3CAD6`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Card safely ejected after that install. 0097 completed; do not repeat it.

**0097 predeploy recheck 2026-12-27** Rechecked the rebuilt staging package. No rebuild. Initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes). Boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). Boot command `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719`. Init `7203D5C0966D7911887C9A2D417D308B51359A9C6203A30E4BF5262375BC1FFA`. `PREDEPLOY_0097_OK`. Original 0097 archive `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` stays in `output/0097`. The card was not accessed. Last recorded boot magic from the 0096 return read is `eGON.BT0`. Do not write Disk 0 or Disk 1 until Abe approves that exact write.

**Factory versus Linux enable checklist 2026-12-27** No image was rebuilt. Offline 0097 hashes are unchanged. The card was not accessed.

**Audio finish review 2026-12-27** No image was rebuilt. Offline 0097 hashes are unchanged. The card was not accessed.

**0097 drain review 2026-12-26** Rebuilt offline into separate staging. Current initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes). Boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). Boot command unchanged `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719` (19362 bytes). Init unchanged `7203D5C0966D7911887C9A2D417D308B51359A9C6203A30E4BF5262375BC1FFA`. PCM watcher `75D352C0A3AE4CE82C5C76FDF87D68CA05F441DE6C46AFD8E4EA4DD669E3CAD6` (599744 bytes). Packaged `tinyplay` and TinyALSA unchanged. Unpacked initramfs 10820199 bytes. `PREDEPLOY_0097_OK`. Original 0097 archive `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` and boot script `9D9292E3A672F3C68C17FB771DCD6DC3ABE5DD3A2AFC7704234CFAB6D7F5581C` stay preserved. The card was not accessed. Last recorded boot magic from the 0096 return read is `eGON.BT0`.

**0097 offline 2026-12-26** Built and validated offline. Initramfs `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` (5005539 bytes). Boot script `9D9292E3A672F3C68C17FB771DCD6DC3ABE5DD3A2AFC7704234CFAB6D7F5581C` (19434 bytes). Boot command `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719` (19362 bytes). Init `7203D5C0966D7911887C9A2D417D308B51359A9C6203A30E4BF5262375BC1FFA`. `PREDEPLOY_0097_OK`. Proposed layout, not written: FAT boot script, p2 flag and initramfs `zcd-0097`, unchanged kernel and 12 MHz DTB, p3 directory `ZCD7106-20261226-0097`. The card was not accessed. Last recorded boot magic from the 0096 return read is `eGON.BT0`.


**0096 return 2026-12-26** Read-only return. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader. Boot magic `eGON.BT0`. p2 unchanged `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`. p3 `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. FAT script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B`. Kernel and 12 MHz DTB unchanged. Card not written. Card not ejected.

**0096 install 2026-12-26** Abe authorized the verified 0096 diagnostic write. Disk 0 stayed the NVMe boot drive. Disk 1 was the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback p2 `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`. p3 stayed `73051DB3FD608741C72AE43A6BD252EEFB371805C594AAE247488DE0CE53C36F`. Boot magic `eGON.BT0`. Live package contains helper `0190F86B1126C07F0AA2248A39DB2E094869375C99B80A6C3D5986D11D2C25BA` with `pcm_interval`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Card safely ejected after that install. The later 0096 radio boot is recorded in the return note above.

**0096 playback and gain review 2026-12-26** Rebuilt offline 0096. Initramfs `AE00B17917CA6AEFB5F681AC78F78D477E9142961B1AA73BA00B56512081B795` (4728997 bytes). Boot script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B` (19434 bytes). Boot command unchanged `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. Packaged audio helper `0190F86B1126C07F0AA2248A39DB2E094869375C99B80A6C3D5986D11D2C25BA`. `PREDEPLOY_0096_OK`. Previous hashes `3FBADF48` and `AD16746B` are superseded. Gain was not raised.

Checked 2026-12-27 after the 0102 install. Last known installed revision is `ZCD7106-20261227-0102`. Live p2 `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. Preserved p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Card safely ejected. Radio test not run.

## Tracks

- Diagnostic track: RAM-first graphical menu, listen-only UART, recovered I2C operations, camera preview, knob watch, result save, factory reboot.
- Production track: Linux head-unit software and genuine Android Auto / LEHU. Keep this separate from the standalone diagnostics.

Validate a hardware driver on the diagnostic track before putting it in the production image.

## Current card

| Item | Value |
|---|---|
| Kernel | `ZCD7106-20261221-0081`, `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508` |
| Diagnostic revision | `ZCD7106-20261227-0102` |
| Installed p2 | `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083` |
| p3 | `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7` |
| Initramfs | `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35` |
| FAT boot script | `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE` |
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

- Initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes)
- Boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes)
- Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`
- Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`

The original 0096 package hashes are superseded. Do not install them. Superseded observe-only PE2 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded. Earlier repaired hashes `5CDC0E34…` / `BDCBA769…` and `CCE67766…` / `1D115B67…` are also superseded.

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

## 2026-12-26 independent Codex 9579c6f review

Codex commits `47c3244` and `9579c6f` were reviewed against the extracted factory firmware, SPI backup, Linux source and saved hardware logs. Factory `display.drv` direct GPIO calls use PE12 and PD1–PD11 / PD13–PD19. No recovered direct call uses PE2. Factory config names PA4 as `lcd_bl`, PE12 as `lcd_pwm`, PE4 as `led_b` and PE11 as reverse detection. PE2 remains a factory GPIO output in the startup, standby, restore and shutdown sequences. Calling it a power-state output overstates the evidence. Desktop slots `0x40`, `0x50` and `0x54` open `b:\DISP\DISPLAY`. PE2 transitions occur before the conditional LCD branches. Cached source `0x43` is software state, not electrical routing. Selected logs still show 12 `PE_CFG0` mux-7 records and 229 `PE_DAT` bit-2-clear records. Those records are not voltage measurements. PE2 load, amplifier enable and A5 ownership remain hypotheses. MCU control of A5 remains unresolved.

The previous 0096 during-playback snapshot raced asynchronous player startup. The current offline package waits for a bounded ALSA PCM readiness check, requires `RUNNING` and an advancing hardware pointer before classifying playback as active, and takes a later sustained snapshot. Requested software state, actual PCM playback, electrical output and human-confirmed cabin sound stay separately classified. Gain was not raised. PE2 stays observe-only.

Current offline 0096 hashes: initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes), boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes); interim initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes), boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes). Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md` and `linux-zcd/docs/PE2_DISPLAY_EVIDENCE.md`.

## 2026-12-26 independent Codex 1817df3, b5c0438, 9f27352 and 54c9cc3 review

Codex commits `1817df3`, `b5c0438`, `9f27352` and `54c9cc3` were reviewed against the immutable SPI backup, extracted factory firmware, saved captures and the current Linux 0096 sources. Codex stated that those commits applied cleanly against local main `73a7941`. The merge-base is `9ff656a`. Main later added the 0096 snapshot-timing repairs, so the Codex audio script was merged by hand onto that timing-repaired file.

Mute restoration: `plan-mute` writes master `0x3F` and speaker bytes `0x9F`/`0xBF`/`0xDF`/`0xFF`. The previous live path left `audio.auxinit` set, so unmute selected `plan-vol-only` and restored only the master byte. 0096 now invalidates that flag before protective mute and live mute. The first positive unmuted request uses the full factory plan. Later ordinary volume changes stay master-only. Software unmute remains separate from cabin sound. This can explain silence after mute or volume zero. It does not explain the original first-play cabin silence.

Balance and fade: factory AuxDevice `0xD4C` combines the two settings and `0xBC8` doubles raw steps below 15, saturating at 31 from 15 upward. The old Linux helper mismatched 960 of 961 valid combinations. The repaired helper matches all 961. Centered 15/15 still writes `0x80`/`0xC0`/`0xA0`/`0xE0`. Physical speaker assignments remain unverified.

UART: direct MINFS `uart_com.drv` is V7.33, packed 8468 bytes, decoded 18068 bytes, SHA-256 `95586AFB4AF026E52C415D940B086B3B096E873F3080E809EFDAC7F8708F787E`. Archived `uart_com.rar` holds V5.17, ELF 18408 bytes, CRC32 `1EF6E1EE`, SHA-256 `41130DFD8A4CB8B485D21608C72C8F3EC4175B392564C47366C11994988FA79B`. V7.33 is the primary static reference. Neither host driver is MCU V129.49 firmware. No MCU firmware backup exists.

Startup: `shell.zgj` entry `0xABC` requests UART_COM with port 2 and 460800 before `startx`. The EPOS path reaches V7.33 plugin entry `0x1F2C`, selects `b:\BUS\UART2`, keeps a nonzero baud, and falls back to 115200 only when the baud argument is zero. This is static factory evidence. It agrees with the 0095 UART2 460800 observation. It does not measure the executed factory boot.

MCU receive: V7.33 clock retry comparison is 20; archived V5.17 comparison is 5. Do not convert ticks to seconds. Do not send `0x0F`. Receive `0x13` stores `paired_key_map` from payload bytes 3 and 4. Receive `0x14` payload bytes are BT state and call state. The `0x94` branch requires previous BT state below 3 and new state at least 3. Receive `0x1B` reaches `app_root` `mcu_ver` through KEY_IC ioctl 19. Log the raw word. Extra receive branches `0x30`–`0x34`, `0x40`–`0x42` and `0x50` were inspected and not assigned amplifier meanings.

Amplifier: desktop inhibit and app_root mute/enable paths do not drive PE2. Ioctl success is not UART delivery or a physical amplifier action. PE2, A5 and MCU amplifier ownership remain unresolved.

Passive parser logs raw version, BT state, call state, key-event presence, flags, paired steering bitmap, unknown valid receive-command counts, frame length and timestamps. Invalid checksums do not update decoded state. An independent scan of 44 unique saved binary inputs found 33 valid `0x12` frames and no physical `0x13`, `0x14` or `0x1B` report. Codex reported 12 inputs from a narrower log set. New fields have synthetic validation only.

Current offline 0096 hashes: initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes), boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded timestamp-bug hashes: initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0` (4723407 bytes), boot script `40BE3A3D9C6AE50D1DC58D33AED44D8C65CDB948C1127CDEEFA9701775A36886` (19434 bytes). Earlier hashes remain historical. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex b9c700e, 7be7950 and 4eeadb7 review

Codex commits `b9c700e`, `7be7950` and `4eeadb7` on `codex/v733-status` were reviewed against the immutable SPI backup, direct UART_COM V7.33, saved 0095 captures and the packaged 0096 files. The merge-base with main is `959188d`. The Codex changes were merged by hand onto the current 0096 sources. Existing mute restoration, balance/fade, snapshot timing, PE2 observe-only logging and MCU transmit gates were kept.

Timestamp bug, verified against the previous packaged initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0`: the MCU service logs `MCU RX time=2026-12-26 ... cmd=0x12`, while `rx_mark()` and `rx_check()` counted only lines beginning `MCU RX cmd=`. Replay of the 429-byte 0095 capture produced 33 timestamped clock reports. The old matcher counted 0 of those 33. The repaired menu counts timestamped, unknown-time and legacy valid reports, ignores bad-checksum lines, and still requires a live service PID and increased raw-byte count.

V7.33 handlers, independently disassembled from direct UART_COM code SHA-256 `95586AFB4AF026E52C415D940B086B3B096E873F3080E809EFDAC7F8708F787E`: RX `0x30`/`0x31`/`0x32` copy counted buffers at `+0x50`/`+0x118`/`+0x1E0`; `0x33`/`0x34` store big-endian words at `+0x4C`/`+0x4E`; `0x40` stores four words and posts event `0x40`, which KEY_IC ignores; `0x41` stores four words labeled `kadc_max` and prepares host `0xA9`; `0x42` stores a prefix plus 30 triples and matches host `0xAA` length 91; `0x50` shares status with host `0xD0`. Host `0x81` has a V7.33 writer path. A writer call is not proof of delivery. No new command is authorized for transmission.

Parser repairs: file records, the MCU service and the listen-only helper skip an entire checksum-valid frame so nested `55 AA` bytes inside a payload are not counted as extra frames. Invalid frames still advance one byte. The nine additional receive commands are decoded only when the payload is long enough. Unknown commands remain recorded. Invalid checksums are not accepted. Linux does not send automatic replies.

Codex `b9c700e` left `rx_count()` calling grep on a missing log. The integrated menu returns 0 when the log is absent. Codex `7be7950` repaired the file parser and did not add the nested-frame test named in the Codex handover stub. Codex `4eeadb7` added the audit and short notes; the ARM offsets were rechecked by independent disassembly. The listen-only helper still advanced one byte after a valid frame; that remaining nested-header defect is repaired.

No direct amplifier, PE2, mute or A5 control was found in the nine additional receive handlers. PE2, MCU `0x83`/`0x84`, MCU `0x82`/`0x98`/`0x99`/`0x9A`, AuxDevice `0x44`, SoC codec playback and harness A5 remain separate. PE2 stays a plausible enable candidate. The MCU stays a plausible A5 controller. Neither electrical connection is proven. Do not assume A5 and the internal amplifier share one enable circuit.

Offline tests: 8 menu tests, 11 playback tests, 10 aux-restore tests, 59 MCU frame checks, 7 replay tests, audio/standby/display audits, `AUDIT_V733_EXTENDED_OK`, ARM builds, packaged matcher count 33, nested fixture 2 outer frames, `PREDEPLOY_0096_OK`. Card not written. SPI hashes unchanged. PE2 undriven. No UART, MCU, amplifier, codec or AuxDevice transmit.

Current offline 0096 hashes: initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes), boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded timestamp-bug hashes: initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0` (4723407 bytes), boot script `40BE3A3D9C6AE50D1DC58D33AED44D8C65CDB948C1127CDEEFA9701775A36886` (19434 bytes). Earlier hashes remain historical. Do not write the card until Abe approves that write.

Same-day rebuild superseded initramfs `13FA1D9ABBA2FA27FA025F024F14462D07B751D4D65BEE098F06E45FDFBCB405` (4725445 bytes) and boot script `775B0AF7C62E84702B6BF5646698B74AB622C47346E88C73010F51270096417E` (19434 bytes). Those earlier hashes came from the first timestamp-repair package. The later rebuild kept the same repaired menu and MCU binaries.
