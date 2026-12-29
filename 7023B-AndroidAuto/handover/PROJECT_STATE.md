## 2026-12-28 0106 Highlander production interface

`ZCD7106-20261228-0106` is prepared offline in `f1c200s-linux-zcd/output/0106`. Initramfs `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes). Boot script `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). Startup draws the factory Toyota splash, then the native 800x480 Highlander home screen. Settings, Diagnostics opens the packaged 0105R2 diagnostic and RETURN TO HOME. Missing UI or `/etc/zcd-ui-diag` falls back to diagnostics. The MCU service remains the exclusive UART2 owner. Latest physical return remains 0104. 0105R2 was installed and ejected at 8:17 PM ET; no newer radio return was present. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. The SD card was not accessed. Offline validation: `UI_TESTS passed=56 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 authorized 0105R2 install

Abe authorized installation of the exact reviewed `ZCD7106-20261228-0105R2` build from commit `2b471b3`, merged as `d0e4402`. Codex review passed. The artifacts in `output/0105r2` were unchanged. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). Boot script `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`. Precheck p3 `4A7ACE9E3DED3E10FEEB141D297F6FF164F94597048823A4012084369FFD6151` holds a later 0104 key-off boot and was preserved. Backups are in `output/0105r2-deploy`. The write completed at 8:12 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `EB33534F2AA797C99596B136294FE85F461C3F6959AE40515F05E3E2EE12EFF6`. p3 unchanged. Boot magic `eGON.BT0`. Live flag and build ID `ZCD7106-20261228-0105R2`. All 22 packaged hashes matched, and the splash, Highlander preset, CAMERA & STEERING menu, repaired audio player, live configuration, consent and STOP protections were verified. 0104 is kept on p2 as `zcd-0104.cpio.gz` and `zcd-0104.flag`. Earlier packages, p3 logs, kernel and recovery DTBs were preserved. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected. The radio has not booted 0105R2. Do not repeat 0104. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0105r2-live.md`.

## 2026-12-28 0105R2 CAMERA & STEERING diagnostic

`ZCD7106-20261228-0105R2` is prepared offline in `f1c200s-linux-zcd/output/0105r2`. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). Boot script `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It adds a CAMERA & STEERING menu to 0105R1 and keeps the existing 0105 work. The 0104, 0105 and 0105R1 outputs are unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R2. Offline validation passed: `PACKAGE_TESTS passed=415 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `AUDIT_0105R2_OK`.

CAMERA & STEERING opens from a camera icon on the main menu. It offers live camera, automatic reverse on PE11, the existing reverse input test, hands-free repeated steering cycles in Park and Reverse, a combined test, a live signal monitor, results and review, manual factory comparison entry, an original-radio checklist and the existing remote button test. Camera movement is a numeric luma difference computed in memory. No images are saved, no MCU command is sent by these tests and no steering angle or guidelines are generated. Direction stays unknown without evidence repeated in both cycles.

PE11 is unclaimed in the 12 MHz device tree. The new tests share the `r_pe11` input-only setup with pull-up and restore the saved mux and pull on every exit. PE11 is never driven.

Codex `8ba1116`, `7569f6f`, `df9f37c` and `ba94e08` were confirmed against the SPI backup, and `audit_sd_logo.py` printed `SD_LOGO_STATIC_OK`. The factory configuration loader reads only internal `d:\app_config.bin`. Wallpaper is a separate setting at group 0 `+0x14`. Hot insertion can start the `ePDKv100.img` updater. No manufacturer-specific vehicle settings were found beyond the artwork. The logo menu password check is at `app_root` `0x82F70`. The local kit's `bg_default6.bgd` matches SPI and only its preset JSON is committed.

Do not stage update images, `config.bin`, `app_config.bin` or `setting.bin`. Do not write the card until a later write is approved. The Highlander production UI stays separate. See `linux-zcd/docs/zcd7106-0105r2-offline.md`.

## 2026-12-28 0105R1 Toyota splash and factory configuration audit

`ZCD7106-20261228-0105R1` is prepared offline in `f1c200s-linux-zcd/output/0105r1`. Initramfs `475BFF41F963717BA9CF971F69D04A62479940CECF6036C8C0E0F10B29D597E8` (4171632 bytes). Boot script `24E0BAF0EF5D8F1832751B5A9E974B70CE00858DEAABAE9C26C86463E1CEA3D9` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It keeps all 0105 diagnostic work and adds the Toyota startup splash; the 0105 output is unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R1. Offline validation passed: `PACKAGE_TESTS passed=351 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Toyota splash: factory `apps/bg_default6.bgd` is AZ10-compressed 800x480 planar YCbCr 4:4:4 artwork. `tools/audio/extract_toyota_splash.py` converts it to a local `zcd-splash.zsp`. `zcd-ram-init` shows `/usr/share/zcd/splash.zsp` when a local build embedded it, otherwise `zcd-splash.zsp` from the FAT root, and falls back to the stage banner when neither is valid. There is no added delay, and the next diagnostic screen replaces it. The artwork stays out of git and GitHub; the local 0105R1 initramfs contains it.

Factory logos: `logo_cnt=1` limits the logo menu to MP5 and ENTER although 28 backgrounds exist. The logo menu password check is at `app_root` `0x82F70`. No supported external configuration or user menu exposes the other logos without changing internal SPI. Logo selection has no recovered link to steering, MCU, vehicle, reverse or camera configuration.

Configuration audit: all 59 application keys match `app_config.fex`; `output_format` and `PowerOffLogo` have no consumer. `panel_key=0` is one of 26 profiles. MODE, HOME, PREVIOUS, NEXT and the knobs have factory handlers, and no GPIO is configured for a knob push. No vehicle profile, steering-angle input, guideline renderer or CAN section exists. The factory USB phone link is mirroring and AUX2 and `app_test` are uncalled. The full table of used, disabled and unused settings is in `linux-zcd/docs/zcd7106-0105r1-offline.md`.

0105R1 adds no MCU command and no hardware write. Do not write the card until a later write is approved. The unchanged 0104 tests should not be repeated. See `linux-zcd/docs/zcd7106-0105r1-offline.md`.

## 2026-12-28 0105 offline package

`ZCD7106-20261228-0105` is prepared offline in `f1c200s-linux-zcd/output/0105`. Initramfs `09D11BF7DEE116C8B02C1BFCDF496E264104E3120780B5824E6FAE3C1FFA26AF` (4119035 bytes). Boot script `053E083B683994117033F89EE369EF4D7AD2749DDD79DA331DA43C2E82DFF627` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). The inner filenames keep their 0103 names. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105. Offline validation passed: `PACKAGE_TESTS passed=348 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Real hardware requirement: 0105 executes the actual supported hardware operations on the radio. Offline simulation and mocked tests are for development validation only. The diagnostic image must not substitute simulated results, artificial playback, fake device states or hardcoded PASS results. Verified hardware functions should become reusable drivers and services that Codex's Highlander production interface can call. The Highlander UI stays separate for now. The final objective is a fully functional replacement head-unit operating system on this physical 7023B, including genuine Android Auto, Waze, Bluetooth, telephone, FM, camera, audio and vehicle controls.

Audio: Codex's PCM repair `402da3b`, BACK repair `c707423` and the mixer repairs are included. The ten 0104 playback attempts never reached active playback and are not hearing tests. Both mixer paths are corrected and every run verifies its running codec registers and PCM pointers. `f_daconfm` is now the AUDIO ISOLATION sequence A to I. Factory `audio.drv` clears DVOL to 0 when PLAY opens and maps saved PLAY volume 57 to HPVOL 59, while UI volume is applied on the AuxDevice. Linux had applied the UI start value 20 to both codec stages. Ordinary 0105 playback stays at DVOL 43 and HPVOL 20. The optional consented comparison raises only the DAC digital gain through DVOL 40, 32, 24, 16, 8 and 0, keeps HPVOL 20 and restores DVOL 43 after every step. Linux cabin audio remains unheard.

Front panel: factory `key_para.panel_key=0` selects profile 0 at KEY_IC `0xE0A03BC0`, indexed by MCU receive `0x10` and `0x11` payload byte 5. 0104 recorded no dedicated panel button events. 0105 records an idle baseline and three guided presses per button on one timeline across MCU, Linux input, GPIO, LRADC and touch. Panel tests are observe-only.

Other: `r_pe11` sets only PE11 as a pulled-up input and restores it. The camera renderer draws rows in cached memory. `v_lights` decodes the factory LRADC headlight state. `f_station` and `f_scan` add consented factory FM tuning and scanning with the new `zcd-fm-tuner`; the verified 106.7 helper is unchanged. The verified speaker mapping `0x80` front left, `0xA0` front right, `0xC0` rear left and `0xE0` rear right is packaged.

Codex review: `625e7a3` integrated; `86b21cd` measurements confirmed, with `0x6D10` reading `DAC_DPC` and `0x6D14` enabling the DAC; `bb8a3f8` UI preview reviewed only and not integrated.

The gain comparison, PE11 and new FM tuner writes need review and approval before installation. No new MCU command is added. Do not write the card until a later write is approved. Do not repeat the unchanged 0103R2 or 0104 tests. See `linux-zcd/docs/zcd7106-0105-offline.md`.

## 2026-12-28 0104 return

The radio booted `ZCD7106-20261228-0104` once in the 2007 Toyota Highlander. Initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes). Read-only return: p2 unchanged `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`, p3 now `4CA64397DB937407AD54998A6364878B043E737B2D222FB74C6A3BB9F5503C2B`, boot magic `eGON.BT0`. FINISH saved the results.

Abe confirmed the speaker channels: `0x80` front left, `0xA0` front right, `0xC0` rear left, `0xE0` rear right. Speaker, volume, tone and EQ checks passed. Bluetooth reconnection, metadata and navigation audio passed. Incoming calls, reject `0x86`, answer `0x87`, two-way call audio on the Bluetooth route with `0x84`, transfer `0x93` and end `0x85` passed. FM was heard. The color camera worked and its embedded guidelines stayed fixed in the stationary steering test. No steering or reverse signal was found; PE11 stays in mux 7. The knob's rotation was recorded. Knob push and the panel buttons recorded no dedicated events. LRADC moved between 39 and 32 during the headlights test, which remains a candidate. All 102 MCU commands were within the approved set.

All ten Linux playback tests failed before reaching active playback. The likely cause is tinyalsa 2.0.0 resetting the ALSA application pointer on each 1024-frame write. This adds no new cabin sound evidence, and the 0103R2 Linux cabin tone FAIL stands. Do not repeat the unchanged 0104 package. Repair the player before another Linux playback test. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-return.md`.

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

**PR 20/21 offline corrections** — See linux-zcd/docs/MCU_STEERING_MUSIC.md. TX 9E precedes the table save on reset. TX 9D is a BE16 value plus a nine-way index with eight clear UI labels. Music A65A0C selects 49 before ON, A94610 is logo-gated. BT A1A4DC selects 50 before a status check. STEER_MUSIC_OK, 64 entries, 23265 saved frames. No new hardware or image. Keep the 0102 BT baseline and do not repeat 0102.

Remaining research against this radio's SPI backup, extracted factory firmware, saved 0102 logs and public sources closed the recovered slot-`0x620` and desktop `D00C` caller lists. Factory EQ and Loud stay on AuxDevice, not MCU `0xB9`. AuxDevice jump recount with ARM PC+8 matches desktop ioctl 1 and ioctl 4. No public V129.49 UART dictionary was found. Nearby dumps, JieLi HSC025A, FYT/Canbox and ElektrodaBot MCU claims stay unmatched. PR 20 merge was refused on this machine. Inventory coverage stays 64. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO still only blipped. Offline only. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card. See `linux-zcd/docs/zcd7106-remaining-mcu-research.md`.

## 2026-12-27 independent MCU progress review

Independent review of Codex `95ff11e` and `d7356b4` confirmed factory Bluetooth `0x85`–`0x93`, including `0x8A` next and `0x8B` previous. `0x8C` is the keypad character send while panel ID is 7. Panel ID and local display status remain separate. RX `0x14` mapping and RX `0x16`/`0x17` Dialed/Received/Missed lists match the factory code. Steering settings send previously omitted `0x9C` and `0x9E`. Inventory coverage is now 64 direction-specific entries. See `linux-zcd/docs/MCU_PROGRESS.md` and `linux-zcd/docs/zcd7106-bt-linux-audio-compare.md`. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO still only blipped. Offline only. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card.

## 2026-12-27 independent MCU UART inventory

Keep linux-zcd/docs/MCU_PROGRESS.md current with each MCU finding. All 62 direction/ID entries matched the CSV. **Offline Bluetooth UI audit** — See linux-zcd/docs/MCU_BT_UI_TRACE.md. Factory previous/play-pause/next use 8B/88/8A, answer/reject/end use 87/86/85. RX 14 status differs from panel ID. BT_UI_OK and 23265 saved frames checked. 0102 restore plus 84 remains the heard baseline. No new build, hardware access or transmissions. Do not repeat 0102.

**MCU source comparison after PR 17.** See linux-zcd/docs/MCU_SOURCE_COMPARISON.md. The four references match individual identifiers or features only. Factory app_root 0x90018 displays the KEY_IC ioctl 19 bytes in decimal. RX 1B prefix 81 31 would show V129.49, synthetic only. Linux C frame checks matched 65536 one-byte arithmetic cases, 23265 RX and 14 TX history records. No new opcode, hardware test, SD access, TX permission or deployment. The 0102 Bluetooth result stands.

**PR 16 review against a349b10, codex/uart-deep.** See linux-zcd/docs/MCU_UART_V733_DEEP.md. V7.33 ioctl 13 returns a pointer, ioctl 14 copies the driver version. RX 1D is separate. TX 80 uses calendar/time caches, A8 carries mirroring UI data. Six saved boots yielded 25 text-like metadata frames, 329 phone-number-shaped records and 6324 candidate duration/position records. Parser labels corrected. No new TX capability, diagnostic image, hardware test, card access or change to the 0102 Bluetooth result.

Independent review of Codex `95b8bb6` confirmed UART_COM V7.33 host `0xB9`: ioctl 17 builder `0x2908`, length 14, each unsigned byte at most 20, string `eq gain err@%d`. No recovered UART_COM ioctl 17 caller was found. Desktop ioctl 17 at `0x2AD0` is `dsk_radio_send.c`. orange.mod ioctl 17 opens `b:\DISP\DISPLAY`. Neutral and default 14-byte values remain unrecovered. Do not guess gains. Do not send `0xB9`. Six saved captures: 23265 valid frames, 0 skipped. Authoritative table: `linux-zcd/docs/MCU_UART_V733.md`. 0102 Bluetooth baseline stands. AUDIO blip FAIL stands. Offline only. Do not repeat 0102.

## 2026-12-27 0102 return

Read-only return after the 0102 radio boot. Disk 0 and Disk 1 confirmed. Card not written. p2 unchanged `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. p3 `20F7CB9A830048C1154B28D515887CDCFD1DA630FF6BEB0B78B35E33F7A81507`. Boot magic unread. FAT script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. SPI hashes unchanged.

Abe reported hearing music, and a small AUDIO blip with no real tone. Bluetooth: factory restore without `0x84` NOT HEARD; raw restore without `0x84` NOT HEARD; factory restore plus MCU `0x84` HEARD; winner `factory-mcu`. First confirmed Linux-boot cabin music. AUDIO tap HEARD is preserved separately from Abe’s later blip report. Player accepted 96000 frames and recorded `drain=OK`. Source `0x49` acknowledged. Volume 20. Sustained Linux AUDIO tone FAIL stands. FM reception PASS rssi=98 stereo=1. Abe tapped FM SKIP. Cabin UNKNOWN. MCU TX 14 complete allowlisted `0x83`/`0x84` writes. PE2 stayed mux 7 data 0. Gain stayed 20. FINISH and SD SAVE OK. Do not repeat 0102. Do not rewrite the card. Do not raise gain. See `linux-zcd/docs/zcd7106-0102-return.md`.

## 2026-12-27 authorized 0102 install

Abe authorized installation of the verified 0102 diagnostic. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`, p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35` (5045945 bytes). Live menu `E4D0C60120A0956FCBC25BBD93BF5D5DDAE6239042881B0FB0A4D2C44010E843`. Live MCU service `F9DE94D7BFDC3A2A0CD41600585B057E118984B0F32CAE5D885983A2EDF42581`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Live init `C1BCBB091F89F373E13BCE64EC1DC035367FEEA1D15262D21F049F517D2CE00F`. Flag `ZCD7106-20261227-0102`. FAT script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. Hardware-test `/etc/zcd-live.conf` is live-capable. Kernel, 12 MHz DTB and recovery DTBs unchanged. Gain stayed at volume 20. PE2 and A5 stayed undriven. SPI hashes unchanged. Card safely ejected. Radio test not run. Cabin FAIL stands. Do not rewrite the card until a later write is approved. Do not repeat 0100. See `linux-zcd/docs/zcd7106-0102-live.md`.

## 2026-12-27 0102 live MCU and speaker diagnostic

Abe named authorization for the next controlled car test: live Bluetooth AuxDevice routing, four-channel speaker restoration, factory and raw Bluetooth source plans, factory MCU mute `0x83` `55 AA 01 83 00 7C` and unmute `0x84` `55 AA 01 84 00 7B`, Linux digital playback with MCU communication, and FM listening with MCU communication. Those frames match UART_COM V7.33 ioctl 2 generic builder serialization. Electrical amplifier enable is unproven and is the purpose of the experiment.

Hardware-test package `ZCD7106-20261227-0102` is live-capable. `/etc/zcd-live.conf` sets `ZCD_LIVE_PACKAGE=1`. Live execute flags are scoped to manually selected AUDIO, FM and Bluetooth speaker stages. Simulation config `/etc/zcd-live-sim.conf` keeps `ZCD_LIVE_PACKAGE=0`. Volume stays 20. UART2 TX is exclusive and allowlisted to `0x83`/`0x84` only. PE2 and A5 stay undriven. Do not send `0x0F`, `0x82`, `0x98`, `0x99` or `0x9A`. Do not modify MCU firmware, enter update mode, write SPI flash, raise gain, or transmit from the development computer.

Offline initramfs `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35` (5045945 bytes), boot script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE` (19434 bytes), boot command `D908574A4C2D04B7D17C0C8F162AAF2237607C85CCBD04066C7182546C5D601F`, init `C1BCBB091F89F373E13BCE64EC1DC035367FEEA1D15262D21F049F517D2CE00F`, menu `E4D0C60120A0956FCBC25BBD93BF5D5DDAE6239042881B0FB0A4D2C44010E843`. `PREDEPLOY_0102_OK`. `PACKAGED_RUNTIME_OK`. `RUN_0102_OFFLINE_OK`. Preserved 0101 initramfs `C3F0B912B7BEFF61ED3C5AFACC1C6075E4CEC98F8CEB937D2D63D54A916C0597`. Card not written. Cabin FAIL stands. Installation waits for a separate write approval. See `linux-zcd/docs/zcd7106-0102-live.md`.

## 2026-12-27 0101 Codex Bluetooth repair integration

Independent review of Codex `6772549`, `52b5dfb` and `a966ab1` confirmed the factory ioctl 4 / ioctl 9 path, the F20 conditional source writes, and the 0100 mute leftover. Codex skip returns omitted cleanup, and the Codex tests did not cover SKIP, STOP, REPEAT, connection skip or live classification. Those defects are repaired. Revised offline 0101 initramfs `C3F0B912B7BEFF61ED3C5AFACC1C6075E4CEC98F8CEB937D2D63D54A916C0597` (5043812 bytes), boot script `3D22FC42F8186CC25EA36AA328F6EFC9922A71AB89CAE05CD59094F1473764DF` (19434 bytes), menu `6FA8DA6D5FDC2A225F249CC05514038B1F9DE66E03661670D1F5D600B86F8A5C`. Previous package `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2` (5042966 bytes) is preserved. Default boot remains simulation. MCU `0x84` and PE2 stay disabled. `PREDEPLOY_0101_OK`. Card not written. Cabin FAIL stands. Do not repeat 0100.

## 2026-12-27 0101 Bluetooth speaker-routing revision

Independent dump of factory `0x8408` showed the Bluetooth source setter always follows ioctl 4 with ioctl 9. Saved flag 0 writes `0x54` after `0x50`. `plan-bt` restores speakers and volume 20 but omits that modifier. Restoring only master volume would leave `0x9F`/`0xBF`/`0xDF`/`0xFF` muted. Revised 0101 prepares a guided speaker test that stays simulation unless both execute flags are later approved. `0x84` remains unqualified. Observer package preserved. Revised initramfs `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2` (5042966 bytes), boot script `884B3AE426EE63EC243355E239C51DCAAF46AB6A9DC777A76C619401AE954AC9`. Card not written. Cabin FAIL stands. Do not repeat 0100. See `linux-zcd/docs/zcd7106-0101-bt-speaker.md`.


## 2026-12-27 0101 Bluetooth, MCU and amplifier isolation

Independent review of Codex `dade0a7` confirmed the 0100 mute finding, factory reverse slot `0x63C` / PE11, and saved 0100 logs. 0100 Bluetooth stayed muted and never selected factory source `0x50`. PE11 reverse software 1 is required for factory Bluetooth switch-in; electrical polarity is unmeasured. `plan-bt` dry-run at volume 20 is `50 50 80 C0 A0 E0 67 77 13 67 77` and is not a complete live implementation. 0100 MCU capture: 2798 frames, `0x15` 242 length-14 reports, payload unpublished. AC6925C remains a hypothesis. `0x84` and PE2 are not qualified. Offline 0101 initramfs `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` (5038628 bytes), boot script `990CBED76BE9E6BD96977BAED9DFED7AC36EAB5089DDBD8BA7A72F1CEE31F05B` (19434 bytes), menu `F0EC86AD6BA9D84A21AC61A0B59125999CDCBD5BF277C7690C71B5F1F8926571`. Card not written. Cabin FAIL stands. Do not repeat 0100. See `linux-zcd/docs/zcd7106-0101-bt-isolation.md`.
## 2026-12-27 0100 MCU and Bluetooth architecture review

Independent offline review after Abe completed 0100 and reported still no sound. Abe also confirmed CAR-KIT Bluetooth starts even when a defective SD image prevents Linux from booting. That observation supports an independently operating MCU or Bluetooth subsystem. It does not prove Bluetooth audio reaches the speakers.

Codex `9eb0387` is confirmed against packaged 0100 menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Live AUDIO reused `_hit`, which also identifies the selected route. Codex renamed that live input to `_audio_touch_hit`. Independent review found the same collision on CONTROLS live volume and renamed it `_controls_touch_hit`. 0100 radio logs show no live mute or stop, so the collision did not trigger on that boot.

0100 START FULL TEST started and completed all ten AUDIO runs. Abe tapped NOT HEARD on every route and on the FAD30 repeat. Owner-reported silence is kept separate from those taps. Each run accepted 96000 frames and recorded `drain=OK`. AuxDevice acknowledged 231 writes. MOD9 wrote `0x4D`. Balance and fade plans matched factory arithmetic. PE2 stayed mux 7 data 0. MCU RX was 2798 mixed frames after AUDIO. First non-clock frame was `0x14` at 00:05:01 during FM.

`0x49 XOR 0x4D = 0x04`. The class map keeps the same input bits. Bit 2 is class loudness until the chip mark is read. Both routes were silent.

Working architecture is a combination: Allwinner headphone analog, AuxDevice source select, CAR-KIT UART status, and MCU mute/enable candidates. UART2 460800 cannot carry stereo PCM. `0x84` is not ready for a controlled test. PE2 remains a factory GPIO of unknown load. `6925C` / AC6925C remains a hypothesis. Offline repair initramfs `699C839521FECC46447306A6E52A5D0724A43197DB599799B25CA7D8E86E5E37` (5034704 bytes) is uninstalled. Card not written. No hardware transmit. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-bluetooth-mcu-audio.md`, `linux-zcd/docs/zcd7106-083-084-qualification.md` and `linux-zcd/docs/zcd7106-bt-audio-diagnostic.md`.
**0100 return 2026-12-27** Read-only card return after the 0100 radio boot. Abe tapped NOT HEARD on all nine routes and on the FAD30 repeat. Cabin sound FAIL stands. All ten AUDIO runs accepted 96000 frames and recorded `ZCD_PLAY drain=OK`. The hearing prompt appeared. AuxDevice `0x44` acknowledged 231 writes. FM reception PASS on WLTW 106.7. Abe tapped FM SKIP. MCU RX 2798 mixed frames after AUDIO, transmit gated, no `0x83` or `0x84`. PE2 stayed mux 7 data 0. p2 unchanged `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Card not written. Do not repeat this 0100 AUDIO observation. See `f1c200s-linux-zcd/output/card-read/extract-0100-return/ANALYSIS.md`.

**0100 install 2026-12-27** Abe authorized the verified 0100 diagnostic write. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`, p3 `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Live menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Live helper `6A02E785118F2723825B147955F30CEBD50D0A64360938217977C3531283DB53`. Live init `3AA874F7A6C26042DB76A5EFD1D414F7678F7F82ED7D45CCA07B2A96505D6543`. Flag `ZCD7106-20261227-0100`. FAT script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Gain stayed at volume 20. MCU transmit stayed gated. PE2 and A5 stayed undriven. SPI hashes unchanged. Card safely ejected. Radio test not run. Cabin FAIL stands. Do not repeat 0099.

**0100 offline speaker investigation 2026-12-27** Codex `8b8460c` removed three `tail` uses. Independent replay accepted 9/9 saved 0099 verdicts. Codex 5/5 routing claim failed without host `zcd-aux`. Packaged BusyBox qemu replay accepted the nine 0099 logs through HEARD/NOT HEARD/SKIP. Offline 0100 initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes), boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0100 not installed. Cabin FAIL stands. Do not write the card. Do not send Abe until a later write is approved. See `linux-zcd/docs/zcd7106-0100-offline.md`.

**0100 route review** Host dry-run confirmed MOD9 0x4D retains the 0x49 input selector. BAL0/30 and FAD0/30 suppress complementary channel pairs. Factory media slot 0x600 selects 0x49 and Bluetooth selects 0x50. No evidence of raw audio streaming over UART2. PE2 and MCU enable remain unresolved. Branch codex/0100-route-review isolates live touch from route identity, host test passed. Existing archive unchanged. No card access or hardware actions.
**0099 owner confirmation 2026-12-27** After the 0099 return, Abe confirmed he still did not hear anything. Cabin sound FAIL stands. The verified fix is not yet identified. Do not repeat 0099.

**0100 offline preparation** Abe confirmed all nine digital runs silent and FM NOT HEARD. Removed tail dependency from menu in codex/0100-proof. Restricted host replay passed 9 originals and rejected 45 altered cases. Five route tests passed with host zcd-aux. No packaged runtime test yet. No image, deployment or hardware action. Do not repeat 0099.

**0099 return 2026-12-27** Read-only card return after the 0099 radio boot. Abe tapped FM NOT HEARD. Cabin sound FAIL stands. AUDIO ran nine times. All nine accepted 48000 frames and recorded `ZCD_PLAY drain=OK`. Saved `play.log` files are populated. The menu still classified AUDIO FAIL because the initramfs has no `tail` applet, so the PID proof check failed and HEARD/NOT HEARD never appeared. FM reception PASS on WLTW 106.7. MCU RX 972 clock frames, transmit gated. PE2 stayed mux 7 data 0. p2 unchanged `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. p3 `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Card not written. Do not repeat this 0099 AUDIO observation. See `f1c200s-linux-zcd/output/card-read/extract-0099-return/ANALYSIS.md`.

**0099 install 2026-12-27** Abe authorized the verified 0099 diagnostic write. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`, p3 `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F`. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Live init `AA16923C04B8141C418E5656D798EBF7EEE59B40FBB79AC98C7387D95B30474C`. Flag `ZCD7106-20261227-0099`. FAT script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Gain stayed at volume 20. MCU transmit stayed gated. PE2 and A5 stayed undriven. SPI hashes unchanged. Card safely ejected. Radio test not run. Cabin FAIL stands. Do not repeat 0098.

**0099 offline audio routing 2026-12-27** Codex `7afce10` and `46b29aa` were independently checked against the installed 0098 package and copied 0098 logs. Capture repair was incomplete until PID, drain, two-run isolation and hearing checks were added. Window audit now requires 0098 registers, pointers 48020/48026 and first non-clock RX at 00:01:59. Offline 0099 initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes), boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). `PREDEPLOY_0099_OK`. Card not accessed. 0099 not installed. Cabin FAIL stands. Do not repeat 0098. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0099-offline.md`.
# PROJECT_STATE.md

**0098 offline replay and menu repair** Both 48000-frame drains followed full Aux channel ACKs with PE2 mux 7. Both after-playback snapshots precede first non-clock RX at 00:01:59. Host TX and electrical amplifier state cannot be inferred. FM reception PASS, hearing skipped. Abe reports silence. Source fix 7afce10 captures current player output before archiving. Four simulated verdict cases and 10 amp tests passed. No image change, SD access or transmission. Do not repeat 0098.

**0098 return 2026-12-27** Read-only card return after the 0098 radio boot. Abe reported still no sound. Cabin sound FAIL stands. Interactive AUDIO ran twice. Both runs accepted 48000 frames and recorded `ZCD_PLAY drain=OK`. The menu grepped empty `play.log` files, classified AUDIO FAIL, and never asked HEARD or NOT HEARD. FM reception PASS on WLTW 106.7, rssi=99 stereo=1. Abe tapped FM skip. MCU RX 2446 frames, transmit gated. AUDIO window was clock-only. PE2 stayed mux 7 data 0. p2 unchanged `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`. p3 `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F`. Card not written. Do not repeat this 0098 AUDIO observation. See `f1c200s-linux-zcd/output/card-read/extract-0098-return/ANALYSIS.md`.

**0098 install 2026-12-27** Abe authorized the verified repaired 0098 write. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`, p3 `A86A03FFD2E8E7C28C46B49401152D4826A71C0801EE35DB30282ABB8940FD46`. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Flag `ZCD7106-20261227-0098`. FAT script `CD47AE8EBF8B1ACC931769E68BDCBE0C054EABE6A9A3C0FA41B7E605566CF32D`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Card safely ejected. Gain stayed at volume 20. MCU transmit stayed gated. PE2 and A5 stayed undriven. SPI hashes unchanged. Radio test not run. Cabin FAIL stands.

**0098 boot logo review 2026-12-27** Codex `238bbc3` and `ce59923` were independently checked. Main had kept the independent lifecycle audit and omitted Codex `audit_amp_lifecycle.py`, `audit_restore_copy.py` and four regression tests; those files are restored beside the independent checks. Factory `app_config.bin` at SPI `0x27800`, size `0xD44`, hashes `7A1224D053CF23915E1F450A25394371748618079E3FC2DC7ED4C6DB5039891D`. `logo_type` at SPI `0x283CC` is zero. If loaded, `0x945E8` and `0x947F0` bypass logo ON `0x94624` and OFF `0x94814`. Other `0x628` callers remain. Factory `0x84` during logo playback is not inferred. `LOGO_MUTE_OK`, `LOGO_MUTE_INDEPENDENT_OK`, `AMP_LIFECYCLE_OK`, `RESTORE_COPY_OK`, `AMP_LIFECYCLE_INDEPENDENT_OK`, `SOURCE_AUDIT_OK`, `INDEPENDENT_0098_OK`, 10 amp tests and `PREDEPLOY_0098_OK` passed. Repaired 0098 hashes unchanged. Card not written yet. Cabin FAIL stands. See `linux-zcd/docs/0098-logo-mute.md`.

**0098 amplifier lifecycle review 2026-12-27** Codex `149c727`, `f3007e9` and `640d129` were independently checked. Init requests mute at `0xA77C` after PE2 high and host `0x82`. `0x2A50` is headbar event 7, not a boot unmute. Saved copy gate `+0x120` is zero. `0x2F08` sits inside that gated restore. Additional modifier apply sites exist. `power.drv` is a 100-byte stub. `0x84` remains a missing Linux software request, not a proven electrical unmute. PE2 and A5 remain unread. Repaired 0098 initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes) unchanged and uninstalled. Card not accessed. Cabin FAIL stands. See `linux-zcd/docs/0098-amp-lifecycle.md`.

**0098 drain repair 2026-12-27** Codex `a8e0be8`, `e314b3f` and `de5944e` were independently checked against the SPI backup, extracted firmware, kernel 6.18.42 and copied 0097 logs. Factory source modifier is verified. Saved record 10 byte 4 is zero. `0x2F08` can apply that byte only through the gated restore. Linux 0097 ACKs `0x42`/`0x49` match flag-nonzero, not flag-zero `0x46`/`0x4D`. Linux source bytes were not changed. Factory FM and media both request MCU ON through `0xD8FC`. V7.33 sends `0x83`/`0x84` on the generic ioctl 2 path and does not wait for ACK there. PE2 and A5 ownership remain unread. Previous 0098 archive `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` (5014676 bytes) is preserved. Repaired initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes), player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. `PREDEPLOY_0098_OK`. Card not accessed. 0098 not installed. Cabin FAIL stands. See `linux-zcd/docs/0098-shared-path-review.md`.

**0098 shared path review** Factory speakers work in normal use without SD. Both Linux sources remain silent. Amplifier control unresolved. The offline player drain fix is source only. The 5014676-byte archive 23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8 remains unchanged. No SD access or hardware activity. See linux-zcd/docs/0098-shared-path-review.md.

**0098 offline playback and FM repair 2026-12-27** Codex `d577974`, `bfbf94e` and `7cca2a5` were independently verified against the copied 0097 logs. 0097 boot PASS. AUDIO twice NOT HEARD. FM reception PASS. Linux FM cabin FAIL, confirmed by Abe. Factory speakers PASS, confirmed by Abe. Do not repeat 0097. `max_appl=1024` is a sampled pointer high-water mark. Both runs recorded `regression=1`, so cumulative accepted frames remain UNKNOWN. The second FM gain window stayed in standby and is invalid. Offline 0098 replaces tinyplay with `zcd-play`, keeps one FM listen, and asks HEARD or NOT HEARD after FM reception. Initramfs `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` (5014676 bytes). `PREDEPLOY_0098_OK`. The card was not accessed. 0098 is not installed. Cabin FAIL stands. See `linux-zcd/docs/zcd7106-0098-offline.md`.


**0097 owner confirmation and log review** Abe confirmed silence during the Linux WLTW listen and normal speaker operation after factory reboot. Both Linux tones NOT HEARD. FM reception PASS, Linux FM cabin FAIL by owner report. Gain 7 window invalid. Do not repeat 0097. No new package or deployment.

**0097 return 2026-12-27** Read-only card return after the 0097 radio boot. Abe tapped AUDIO NOT HEARD twice. Cabin sound FAIL stands. Native watcher recorded RUNNING progress on both runs, but `max_appl=1024` and peak `hw_ptr` 370 and 84, far short of 48000 frames. Shell 600 ms wait classified both runs FAILED. MCU RX was 2339 frames, all `0x12` clock; no `0x13`/`0x33`/`0x34`. FM reception PASS rssi=101 stereo=1, Linux FM cabin FAIL. PE2 stayed mux 7 data 0. p2 unchanged `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. p3 `A86A03FFD2E8E7C28C46B49401152D4826A71C0801EE35DB30282ABB8940FD46`. Card not written. Do not repeat this 0097 AUDIO observation. See `f1c200s-linux-zcd/output/card-read/extract-0097-return/ANALYSIS.md`.

**0097 independent MCU history verification 2026-12-27** Codex `aa6c423`, `cbb9edc` and `c94ffc8` were independently checked. Saved 0096 `mcu-svc-rx.bin` reconstructs 4955 frames and 1540/1540 testable 0x13 predecessor matches. 0x33/0x34 remain a duration/position hypothesis. Factory V7.33 stores 0x13 `payload[2]` at state `+6` and `paired_key_map` at `+46`. The 0x34 pause is 00:04:44 to 00:04:55, not 00:05:05. Installed 0097 remains sufficient for tomorrow. Offline save-repair candidate `4D3F6B04BC9FD4DBCCBF4CCF601AD3C710DF332D51E7319B7C6521BF9730A3E7` (5005835 bytes) is separate and uninstalled. Card not written. Last result 0096 NOT HEARD. See `linux-zcd/docs/zcd7106-0097-mcu-history-independent.md`.

**0097 pre-trip receive review** Installed 0097 remains sufficient for the first planned observation. No build, deployment or new physical verdict. Local codex/mcu-byte-history adds a PC replay and later save error handling.

**0097 independent Cursor verification 2026-12-27** Codex `e9d1abe`, `6100216`, `6193a23` and `99bf98d` match the saved p2, 0096 replay, factory PE2/MCU traces and public PT2313 sources. Installed initramfs remains `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B`. Repair remains `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711`. Installed 0097 is sufficient for the first observation. No new image. Card not written. Last result 0096 NOT HEARD. 0097 untested. See `linux-zcd/docs/zcd7106-0097-cursor-independent.md`.

**0097 public hardware comparison** First 0097 car visit planned, no 0097 hearing result yet. Last result 0096 NOT HEARD. No new image or speaker fix.

**0097 GPIO ownership review** 0097 remains untested. Local origin/main f9895cd matches the repaired helper. Installed C61A6789... and offline 079545A6... use the same native watcher. No new build, hardware action or speaker fix. See linux-zcd/docs/0097-car-audio-handoff.md in codex/pa-ownership.

**0097 independent Codex review 2026-12-27** Codex `89f9a51`, `ef8d998` and `26ba44d` were independently checked against the original mute/enable files, this radio's extracted firmware, and the saved installed 0097 image. The three research files match the original working copies. The unpatched helper failed both new observer fixtures. The repaired helper passed them. Installed kernel Speaker callback `0x4D31BC` calls `gpiod_set_value_cansleep` then `msleep(700)` even though the installed DTB has no codec PA GPIO. That missing GPIO means the codec driver does not toggle an external amplifier pin. It does not identify the physical enable circuit. 0096 already observed RUNNING at pointer 292 under the old 600 ms budget, so the 700 ms event does not explain that readiness failure. HPCOM accounts for the later `0xCCE68614` record. 0084 already held `0xCC068614` on a silent second tone. PE2 and A5 remain unidentified. The card still holds installed 0097. The repaired package is offline only: initramfs `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711` (5006073 bytes), boot script `3C3670118E6B618056D715E327D1EA90C99D31A38DD65ED0611EFFF57A05A782` (19434 bytes), helper `1747BA0398046301631F7A9DAC3390D4BA7EADF387ACFFC0B747B9C904A1DE73`. `PREDEPLOY_0097_OK`. Radio test not run. Cabin FAIL stands. Do not write the card. Do not send Abe to the car.

**0097 saved image review 2026-12-27** Saved PC readback matches installed ZCD7106-20261226-0097. No 0097 car test yet. Cabin FAIL last measured on 0096. Linux has Speaker <- HP but no codec PA GPIO assignment. The external enable line and A5 owner remain unknown.

**0097 install 2026-12-27** Abe approved the verified 0097 diagnostic write. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`, p3 `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B`. Live helper `4DF00E6328B4E7C36C796025038504359B5915529B51488B8994731627D311F5`. Live PCM watcher `75D352C0A3AE4CE82C5C76FDF87D68CA05F441DE6C46AFD8E4EA4DD669E3CAD6`. Flag `ZCD7106-20261226-0097`. FAT script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B`. Kernel, 12 MHz DTB and recovery DTBs unchanged. Card safely ejected. Gain stayed at volume 20. MCU commands were not sent. PE2 was not driven. SPI and MCU firmware were not written. Radio test not run. Cabin sound FAIL stands. Do not repeat 0096.

**0097 predeploy recheck 2026-12-27** Offline host check of the rebuilt 0097 staging package. `PREDEPLOY_0097_OK`. Initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes). Boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). Init `7203D5C0966D7911887C9A2D417D308B51359A9C6203A30E4BF5262375BC1FFA`. PCM watcher `75D352C0A3AE4CE82C5C76FDF87D68CA05F441DE6C46AFD8E4EA4DD669E3CAD6`. Packaged `tinyplay` unchanged `9E514883C28EA3538A55796418FA2F241E0E93330B4ECF6F9BB90B1A405E2C87`. Kernel `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. Original 0097 archive remains `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989`. No image rebuild. No card access. Gain stays at volume 20. Cabin sound FAIL stands. Do not write the card until Abe approves that write. Do not repeat 0096.

**Factory versus Linux enable checklist 2026-12-27** Offline reconstruction of the factory playback-enable path and scoring of the saved 0093 and 0096 logs. Factory start raises PE2, loads `audio.drv`, opens `AUDIO\CTRL`, sends host `0x82`, then later sets volume and requests enable. AuxDevice first-open `0xF20` runs from `MOpen` and ioctl 1. Desktop source setter `0x8330` uses ioctl 1, then record-10 lookup, not a delay. Host `0x96`/`0x97` stay LINE IN. Host `0x9F` is the V7.33 `UART_UPDATA!` path. 0093 and 0096 applied reconstructed AuxDevice restore and factory analog and stayed NOT HEARD. 0096 recorded one RUNNING pointer 292, PE2 observe-only, and no host mute/enable frames. Matching AuxDevice and codec stages was not sufficient. Cabin FAIL stands. No card access, transmit, GPIO write, or gain change. Do not repeat 0093 or 0096. See `linux-zcd/docs/zcd7106-factory-linux-enable.md`.

**Mute and enable decode 2026-12-27** Offline decode of factory mute and enable paths on this radio's extracted firmware. Host mute remains desktop `0xD8FC`: request 0 selects `0x83`, request 1 looks up record 10 and selects `0x84` only when inhibit is clear and the selected level is nonzero. That `mov r0,#0xa` is a record lookup, not a delay. AuxDevice ioctl 2 returns 0 and writes nothing. UI volume 0 writes packed byte `0x3F`. Speaker helpers clamp to `0x1F` and OR channel bits, so maximum attenuation is `0x9F`/`0xBF`/`0xDF`/`0xFF`. Linux `plan-mute` reconstructs those five bytes; they are not one factory ioctl. LINE IN start sends host `0x96`; LINE IN stop requests mute, sends `0x97`, then requests mute again. `SelMuteflag=1` is UI menu config. Codec `pa mute!` is the SoC PA. Cabin FAIL stands. No card access, transmit, GPIO write, or gain change. Do not repeat 0096. See `linux-zcd/docs/zcd7106-mute-enable.md`.

**Audio finish review 2026-12-27** Offline review of this radio's SPI backup, `audio.drv`, the suniv codec driver and the saved 0096 logs. `audio_para.method=1` at `0x9F7C`. Missing `hp_driver_need` forces interface value 1. Headphone Playback Switch On sets `OM_DACA` bits 26 and 27. 0096 during-playback `lmute=1` matches switch On, so that line is not evidence of a muted headphone path. Linux playback then recorded HPCOM 3 and COMPTEN 1. 0084 already held method=1 `0xCC068614` on a silent second tone. PCM evidence remains one RUNNING pointer 292. Cabin sound FAIL stands. 0097 was not rebuilt. The card was not accessed. MCU commands stay gated. Do not repeat 0096.

**Power-pair review 2026-12-26** Codex `adfa1b6`, `f4a33b9` and `fa5ad78` were independently checked against this radio's SPI backup and saved 0096 capture. Init raises PE2, then requests `audio.drv`. Application event 0 sends `0x99` then `0x82` only after a successful allocation. Standby requests mute, lowers PE2, sends `0x9A`, then selects source `0x49`. Wake skips `0x99` and PE2 high when the cached source is still `0x43`. Both saved settings copies store source `0x43` and window words `0x3001`. The saved 0096 capture has two `0x19` frames and no `0x99` or `0x9A` frames. `0x19` updates the phone-name buffer. None of these software links identifies the amplifier circuit or the A5 driver. 0096 NOT HEARD stands. 0097 was not rebuilt. The card was not accessed. MCU commands stay gated.

**Offline 0x99 and 0x9A review** Static checks link 0x99/0x9A with application start, standby and shutdown. PE2 high immediately precedes the factory audio driver load request. Neither finding establishes A5 ownership or electrical amplifier enable. 0096 NOT HEARD stands. No deployment.

**Amplifier trace review 2026-12-26** Codex `0499098`, `82dbff8` and `28870fa` were independently checked against this radio's SPI backup, extracted ARM code and the saved 0096 logs. The 640 volume-step cases match. A 0 to 1 step requests enable twice. The first request selects `0x83` because the selected cached level is still 0. The second selects `0x84` only if that cache changed and inhibit is clear. Steps such as 20 to 21 do not request a mute change. Factory `init` can set a stored level and request enable when that level is nonzero. Linux 0096 started at volume 20 and never sent `0x83` or `0x84`. That omission can leave a factory mute request in place if the MCU kept that state. It is not proven to be the cause of cabin silence. PE2 and A5 ownership remain unresolved. AuxDevice ioctl success is a software return. The separate 0096 restore recorded 11 I2C acknowledgements. 0097 was not rebuilt. Gain stays at volume 20. The card was not accessed. Do not repeat 0096. Do not transmit `0x83` or `0x84`.

**Factory volume and standby trace** Factory volume step 0 to 1 can select 0x83 then 0x84 around the AuxDevice level change. A positive step such as 20 to 21 does not request MCU unmute in that handler. PE2 and A5 ownership remain unresolved. 0096 NOT HEARD stands. No hardware change.

**0097 drain review 2026-12-26** Codex `1788d2d`, `6ea1d98` and `8236943` were independently checked against this radio's SPI backup, extracted factory code, preserved 0096 and 0097 archives, and matching kernel source. Both live `SETTING.BIN` copies store restore gate 0. File `+0x150` is `4 + 0x2C + 0x120`. Omitting `REG1` makes file `+0x14C` read as 1. `app_root` `0x5898` calls the PLAY restore only when that saved field equals 1. Desktop DATA `0xE1F22268` initializes to 1. Slots `+0x154` and `+0x158` can change that enable byte. Desktop `0xC270` writes object `+0x7C`, a different field. A successful settings load keeps the saved record. Saved PLAY 57 alone does not establish normal playback gain. The −92.88 dB figure is the 0096 after-close codec model, not a physical measurement. Archived `tinyplay` and TinyALSA accept short writes, ignore the `pcm_wait` return, poll instead of draining, and drop on close. The 46,976-frame minimum stays conditional on negotiated 1024 × 2 and accepted writes. Pointer 292 remains one sample. The packaged player was not changed. A host mock of a stricter player stays disabled. The rebuilt observer records paired pointers, sticky XRUN, owner PID and `drain=unknown`. Gain, routing and tone stay unchanged. 0096 AUDIO NOT HEARD and cabin FAIL stand. Offline 0097 initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes). Boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). Preserved original 0097 remains `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989`. `PREDEPLOY_0097_OK`. The card was not accessed. Do not rewrite it until Abe approves a later write. Do not repeat 0096.

**Offline amplifier review** Factory FM retune and source 0x49/0x50 share an MCU mute request path. The onboard amplifier identity, enable net and A5 driver remain unknown. 0096 AUDIO NOT HEARD stands. No deployment or gain change.

**Offline playback review after 0097** 0096 NOT HEARD remains FAIL. The saved startup condition skips one PLAY 57 restore path if unchanged. Normal factory gain is unresolved. 0096 and prepared 0097 share a player with no explicit drain. The observer repair is source-only on codex/drain-review, outside the prepared 0097 archive. No hardware activity or gain change.

**0097 offline 2026-12-26** Codex `b45e7c7`, `14a3aec` and `8ae13fd` were independently verified. Both SPI settings copies store PLAY 57, secondary volume 60, and record 10 bytes 18, 23 and `0x43`. The default mapping of 57 is HPVOL 59. Runtime application of 57 is unresolved. 0096 cabin sound FAIL stands. Abe selected NOT HEARD. 0097 is prepared offline and not installed. Initramfs `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` (5005539 bytes). Boot script `9D9292E3A672F3C68C17FB771DCD6DC3ABE5DD3A2AFC7704234CFAB6D7F5581C` (19434 bytes). `PREDEPLOY_0097_OK`. Gain stays at volume 20. The card was not accessed. Do not rewrite it until Abe approves a later write.


**0096 return and factory gain audit** 0096 was installed and tested. Interactive AUDIO NOT HEARD remains FAIL. A later RUN ALL overwrote the summary. The stored factory PLAY request is 57 in both SPI settings copies. The default transfer gives HPVOL 59, conditional on that path. No gain change. Local codex/normal-gain fixes are not installed.

**0096 return 2026-12-26** The card came back after the 0096 radio boot. Read-only dump: p2 unchanged `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`, p3 `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Interactive AUDIO started the tone. PCM reached RUNNING with hardware pointer 292. `tinyplay` exited 0. Abe marked NOT HEARD. After-playback registers `DAC_DPC=0x8002B000` and `OM_DACA=0xCCE68614`. Cabin sound FAIL stands. RUN ALL later overwrote `audio-result.txt`; the hearing mark remains in `menu.log`. The card is in the PC reader. Do not rewrite it until a later write is approved.

**0096 install 2026-12-26** Verified 0096 is installed on the Realtek card and the card was safely ejected. Build `ZCD7106-20261225-0096`. Initramfs `AE00B17917CA6AEFB5F681AC78F78D477E9142961B1AA73BA00B56512081B795` (4728997 bytes). Boot script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B` (19434 bytes). Installed p2 `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`. p3 remained `73051DB3FD608741C72AE43A6BD252EEFB371805C594AAE247488DE0CE53C36F`. Boot magic `eGON.BT0`. Live p2 contains flag `ZCD7106-20261226-0096` and repaired audio helper `0190F86B1126C07F0AA2248A39DB2E094869375C99B80A6C3D5986D11D2C25BA`. Gain was not raised. The later 0096 radio boot is recorded in the return note above.

**0096 playback and gain review 2026-12-26** Codex `8169711`, `0ae921b` and `3718746` were independently reviewed. The previous helper `B4748163` reported a closed stream ACTIVE from a cached `ACTIVE 200` record. The rebuilt helper classifies only a fresh PCM interval. Factory interface 1 clears digital attenuation and can set headphone volume 59 only while a software flag is zero. PLAY start then reapplies cached codec volume. 0093 physical playback read `DAC_DPC=0x80021000` and `OM_DACA=0xCCE6861E` and was NOT HEARD. Gain was not raised. Offline 0096 initramfs `AE00B17917CA6AEFB5F681AC78F78D477E9142961B1AA73BA00B56512081B795` (4728997 bytes), boot script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B` (19434 bytes). `PREDEPLOY_0096_OK`. Cabin sound FAIL stands until Abe's physical result.

**Offline review 2026-12-26** Codex `63c3f9a` and `d0b62f9` were independently verified. Factory `0x9B`, `0xA4`, `0xD0` and FM ioctl `0xD3` stay unsent. 0096 is unchanged and not installed. Cabin sound FAIL stands. Do not write the card until Abe approves that write.

Current subsystem state, verified 2026-12-27 after the 0099 return. The card holds installed 0099 and is in the PC reader. 0099 completed. Abe tapped FM NOT HEARD. Cabin sound FAIL stands. Nine AUDIO runs accepted 48000 frames and drained. The AUDIO hearing prompt never appeared because the initramfs has no `tail` applet. FM reception PASS. CONTROLS, CAMERA, USB, SD, Bluetooth and RUN ALL were not started. UART2 `ttyS2` at 460800 received 972 clock frames with transmit gated. A3 KEY function stays unverified. A5 stays undriven. PE2 stayed observe-only. MCU `0x83`/`0x84` stay unsent. The 0089 through 0098 diagnostic records remain on p3. 0086 remains the verified hardware baseline. Do not repeat 0098 or this 0099 AUDIO observation.

Status words: VERIFIED, PARTIAL, FAILED, UNKNOWN, NOT STARTED.

A register write or a successful function return is not enough to mark a cabin or glass result VERIFIED.

## Deployment snapshot

| Item | State |
|---|---|
| Image on the SD card | Kernel remains `ZCD7106-20261221-0081`. On-card `zImage` SHA-256 `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. Diagnostic revision `ZCD7106-20261227-0098`. Returned p2 `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`. Initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A`. FAT boot script `CD47AE8EBF8B1ACC931769E68BDCBE0C054EABE6A9A3C0FA41B7E605566CF32D`. OSTree boot DTB on p2 is the 12 MHz file `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. `uEnv.txt` names that p2 file. FAT 4 MHz recovery `EECE0CF4742A26172D7411834765759B62931A5D54A1204C1967D8304FD28167`. FAT 1 MHz recovery `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`. 400 kHz rollback `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. |
| Card location | In the PC reader after the 0098 return. `D:` is present. |
| Card safe to remove | The 0098 radio boot saved results. This return was read-only. The card has not been ejected after the return dump. |
| Latest completed physical test | 0098 return. Boot PASS. AUDIO twice, 48000 frames drained. AUDIO hearing prompt skipped by empty `play.log`. Abe reported still no sound. FM reception PASS. FM hearing skip. MCU receive PASS, transmit gated. Do not repeat 0097 or this 0098 AUDIO observation. |
| Latest diagnostic records | Returned p3 `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F` holds `ZCD7106-20261227-0098` plus the earlier records. |
| Operations running | No SD write, no SPI write, no MCU operation. The 0098 return read is finished. |
| Raw boot-magic re-read this session | Unread. `PhysicalDrive1` access was denied. Install-time magic remains `eGON.BT0`. |
| MP5 backup | VERIFIED. `spi-original.bin` SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, rechecked after the 0098 return. |
| Prepared next revision | Installed 0098 remains on the card. Delay-poll `23509674...88F8` and relaxed `A02AFE4C...7209` stay uninstalled. Gain stays at volume 20. |
| MCU backup | Does not exist. |

## Subsystems

### BootROM and SD boot

- Status: VERIFIED
- Latest measurement: Front microSD is BootROM SDC0. RAW01/RAW02 booted from SRAM. Linux images boot from the card before SPI. 0081 reached DIAG DONE.
- Evidence: `DEVICE_PROFILE.md`, `RESEARCH.md`, 0081 logs
- Build: RAW01, later Linux 0074 through 0081
- Blocker: 25 MHz / 4-bit failed partition scan. 0086 live DTB `max-frequency=12000000` is the configured limit. `mmc0 ios` is missing. Uncached p2 reads at 1139757 bytes/s. 0081 dmesg `mmc0: new high speed SDXC card` names the card type.
- Next: 0086 booted the 12 MHz DTB. Uncached p2 reads were 1139757 bytes/s. Storage integrity passed. 4 MHz remains the verified production limit until Abe approves a production clock change. Do not rewrite the card.

### CPU, clocks, timer, and DRAM

- Status: VERIFIED for CPU id, factory clocks, and 64 MB DRAM after DRM04. Earlier DRM01–DRM03 training failures are historical.
- Latest measurement: MIDR `0x41069265`. DRM03 clocks CPU 408 MHz, AHB 204 MHz, APB 102 MHz, peripheral 816 MHz. DRM04 DRAM 64 MB, DDR, 0 mismatches. Factory DRAM 168 MHz, 16-bit.
- Evidence: `DEVICE_PROFILE.md`, `NEXT_STEPS.md`, DRM notes
- Build: RAW03, DRM03, DRM04
- Blocker: SoC package mark is unread. F1C200S is the working identity because DRAM size is 64 MB.
- Next: Photograph the SoC when the board is already open for another approved reason. Do not reopen DRAM bring-up.

### SPI flash

- Status: VERIFIED
- Latest measurement: JEDEC `1C 70 17`, 8 MB. Backup hash `0D7C0ED9…21498`. Chip was restored from that backup on 2026-12-16 after an interrupted update. Radio came back.
- Evidence: `SPI_RECOVERY.md`, `firmware/original/README.md`, hash recheck this session
- Build: SPIREC-20261216A
- Blocker: None for backup. Do not write the chip.
- Next: Leave the chip and the backup untouched.

### Original factory firmware

- Status: VERIFIED as present and recoverable. PARTIAL as a Linux replacement.
- Latest measurement: Platform `ZCD7106-6925C-V2.0`, build timestamp `2021.10.22 19:35:21`, Melis/ePDK, extracted under `firmware/extracted`.
- Evidence: Product Info, SPI backup, extracted tree
- Build: factory SPI image
- Blocker: Custom Linux does not yet replace factory MCU-owned functions.
- Next: Keep factory SPI as the fallback. Continue Linux board port from SD.

### MCU firmware

- Status: UNKNOWN for the bytes. VERIFIED that the screen names V129.49 and that the MP5 backup does not contain the MCU image.
- Latest measurement: No MCU dump exists. Software extraction has not been established and has not been proven impossible.
- Evidence: `MCU_REVERSE_ENGINEERING.md`, `internal/zcd7106-mcu-update-handler.md`, `internal/zcd7106-mcu-offline-decode.md`
- Build: none
- Blocker: Factory update path serves a BFU file to the MCU. It does not read MCU flash back. No verified V129.49 dump from this radio was found.
- Next: Continue software MCU identification from factory firmware and saved captures. The listen-only parser `zcd-mcu-parse` implements the verified `55 AA` checksum. Do not run FW Update MCU. Do not install donor firmware. Motherboard extraction stays postponed.

### Display and backlight

- Status: PARTIAL
- Latest measurement: Factory panel 800×480, timing ht 1055, vt 1050, hbp 215, vbp 34, dclk div 8, PWM0 on PE12. Linux diagnostic images show a usable console. Abe has seen the 0076 prompt list and later diagnostic screens.
- Evidence: `factory-script-pins.txt`, 0075/0076/0081 car runs
- Build: DRM10 onward for SRAM display; Linux 0072+ for the console
- Blocker: Early DRM images showed glass pictures that did not match the framebuffer. That SRAM display path is historical. Linux backlight and panel are usable enough for diagnostics. Full LEHU UI was slow on 0074.
- Next: Do not repeat DRM glass experiments. Keep the factory timing already used by the Linux port.

### Touchscreen

- Status: PARTIAL
- Latest measurement: Factory `touchpanel_type=0` resistive. 0075 captured `1c24800.rtp`, BTN_TOUCH, ABS_X 3863–3889, ABS_Y 853 and 1429. Kernel `sun4i-ts` sets ABS_X and ABS_Y to 0..4095. The 0093 return log shows four-corner calibration `swap=0 invert_x=1 invert_y=0` and a center tap at `x=404 y=215`. CONTINUE worked. Later taps started AUDIO, CONTROLS, BLUETOOTH, CAMERA, FINISH, and CONFIRM. Abe marked FACTORY STARTUP NOT HEARD.
- Evidence: `app_config.fex`, 0075 log read, 0074 user report, 0087 `menu.log`, `sun4i-ts.c`, `extract-0093-return/ZCD7106-20261225-0093/menu.log`, `extract-0093-return/ANALYSIS.md`
- Build: 0072, 0074, 0075, 0087, 0089, 0090, 0091, 0092, 0093. 0093 booted and saved results.
- Blocker: Cabin sound FAIL stands. 0093 camera preview never opened TVD because `basename` is missing.
- Next: Keep 0093 results. Do not rerun 0087 or 0088. 0095 calibration completed with `swap=0 invert_x=1 invert_y=0` and later menu taps started named tests. CONTINUE worked.

### Physical buttons

- Status: FAILED on SoC GPIO and KEYADC. PARTIAL on the factory MCU path. UNKNOWN on Linux UART.
- Latest measurement: 0081 KEYADC DATA0 stayed `0x00000020`. No button step changed GPIO, KEYADC, or LRADC. Offline firmware read: MCU receive `0x13` posts key event `0x1A` to `key_ic`. 0095 MCU UART2 at 460800 captured factory `0x12` version frames. CONTROLS recorded `panel=0`. No `0x13` key frame was captured in that window.
- Evidence: `extract-0081`, 0079 and 0080 reads, `MCU_REVERSE_ENGINEERING.md`
- Build: 0075, 0079, 0080, 0081
- Blocker: Front buttons did not appear on the watched SoC pins. Saved UART2 `e3 66` frames are not button ids.
- Latest 0095 measurement: CONTROLS recorded `knob_cw=56 knob_ccw=55 touch=61 panel=0`. No front-panel key appeared. A3 KEY stays unverified.
- Next: Keep listen-only. Do not send a guessed button poll. 0095 CONTROLS reports panel-key events separately from knob and touch. Harness A3 KEY function stays unverified until its wiring is confirmed. Do not treat that label as a front-panel key.

### Volume knob

- Status: VERIFIED for the PF4/PF5 volume knob. FAILED for the second knob on PE9/PE10.
- Latest measurement: 0075 `soc:knob_pf` captured 147 `REL_WHEEL` steps. 0081 second-knob steps moved the volume knob instead; PE9/PE10 stayed 0. 0095 CONTROLS recorded 56 clockwise and 55 counterclockwise steps. UI volume started at 20 and ended at 29. Abe reported both directions work and the direction is reversed.
- Evidence: 0075 and 0081 logs, `extract-0093-return/ZCD7106-20261225-0093/controls-watch.log`
- Build: 0074, 0075, 0081, 0093
- Blocker: Second knob never produced PE9/PE10 IRQs. 0093 CONTROLS summed all knob events from 0 and clamped negatives, so a net counterclockwise turn left UI volume at 0.
- Latest 0096 measurement: CONTROLS recorded clockwise and counterclockwise knob steps. First watch `knob_cw=56 knob_ccw=5 panel=0`. UI volume ended at 30 unmuted. Hardware PASS. Front-panel key stayed unverified.
- Next: Keep PF4/PF5 as the verified volume knob. 0096 clockwise increased volume. Touch MUTE/UNMUTE remains available. Knob-push detection stays unresolved.

### Audio codec and amplifier

- Status: PARTIAL
- Latest measurement: 0098 interactive AUDIO ran twice at volume 20. Both runs accepted 48000 frames and recorded `drain=OK`. During-playback `DAC_DPC=0x8002B000` and `OM_DACA=0xCCE68614`. The menu skipped the HEARD prompt after grepping empty `play.log`. Abe reported still no sound. Cabin sound FAIL stands. Electrical output was not measured.
- Evidence: `extract-0098-return/ZCD7106-20261227-0098/audio-commands.log`, `extract-0098-return/ZCD7106-20261227-0098/menu.log`, `extract-0098-return/ANALYSIS.md`
- Build: 0098
- Blocker: 0081 never powered the headphone path. Factory playback is the SoC codec, default interface 1. IIS exists in `audio.drv` and `iis_para`, and is requested only if CHANGE_IF selects IIS. PD7–PD11 are LCD_D11–D15 mux 2 while the panel is on, and I2S mux 3 conflicts with those LCD pins. Amplifier chips are unphotographed. PAM8301 is the Lctech board, not this radio. Factory `AuxDevice.drv` talks TWI0 slave `0x44` with PT2313/TDA7313 command bytes. The chip mark is unread. 0093 applied recovered factory AuxDevice startup and the cabin stayed silent. Amplifier enable remains unconfirmed. Harness A5 is labeled Power Antenna/amplifier Turn On. Factory firmware and Linux are not known to drive A5.
- Next: Factory `sys_config` `mute_para` count is 0. Desktop mute helper `0xD8FC` sends MCU `0x83` at volume 0 and `0x84` otherwise. Those frames stay unsent until Abe approves the documented test. 0096 AUDIO configured the requested codec and AuxDevice fields and the cabin stayed silent. Do not raise gain from this return. Do not drive A5. See `AUDIO_ARCHITECTURE.md`.

### Bluetooth

- Status: PARTIAL
- Latest measurement: Factory name CAR-KIT, PIN 0000. Abe confirmed CAR-KIT Bluetooth was available during SD boot. Bluetooth company id `0x05D6` is JieLi. 0081 and 0081R1 Linux observe saw only USB host `1d6b:0002` and no HCI device. Factory `dsk_bluetooth.c` opens `b:\USER\UART_COM`. Ioctl 8 returns the receive `0x14` source byte. Ioctl 9 returns the mode byte. Ioctl 10 returns the 30-byte buffer filled by receive `0x15`. Ioctl 11 uses the second 30-byte buffer filled by receive `0x19`. Host `0x95` sends the Bluetooth name. Host `0x8C` sends one keypad character. Host `0x94` is sent when receive source becomes 3. `key_ic` prints `open bt file` when that same UART handle fails.
- Evidence: Product Info, Abe 0081 report, 0081 logs, extracted `desktop.mod`, `internal/zcd7106-mcu-offline-decode.md`
- Build: 0081
- Blocker: Linux has no HCI path. The Bluetooth processor operates independently of Linux HCI. The module is not an ESP32. `aa-stack` stayed skipped.
- Latest 0096 measurement: Guided Bluetooth listen ran on UART2 at 460800. MCU `0x14` source/mode frames appeared. `bt_state` moved 2 to 1 to 3 during the play window. No Bluetooth UART bytes were transmitted. Hardware UNKNOWN. Cabin UNKNOWN.
- Next: Linux `ttyS1` is UART0 PE0/PE1 and `ttyS2` is UART2 PE7/PE8. UART2 at 460800 is the verified MCU receive configuration. 0096 keeps a persistent MCU service on that path with transmit gated. Factory Bluetooth audio uses AuxDevice source `0x50` after CAR-KIT play. Do not transmit unverified commands. See `UART_INVESTIGATION.md`.

### USB

- Status: PARTIAL
- Latest measurement: Front socket is USB-A host. 0086 enumerated OnePlus 12 `22d9:2765` high-speed at 30.69 s and kept it through the diagnostic. No AOAP id. Diagnostic skipped LEHU. 0074 saw a phone connect, then babble and disconnects. Factory `usb_port_type=2`. VBUS unmeasured.
- Evidence: `RESEARCH.md`, 0074 logs, `extract-0081-ext/messages`, `extract-0081r1-return/`
- Build: 0074, and the 0081 kernel on the 0081R1 boot
- Blocker: Front USB-A must stay unplugged from the PC. Phone AOAP is not started. 0081R1 did not record an AOAP id.
- Next: Keep the port for a later phone test. Do not plug it into the laptop. Production source ships LEHU udev rules and records USB ids at LEHU start. Those production source changes are not on the diagnostic card.

### FM radio

- Status: PARTIAL. Linux observe ran. No FM driver.
- Latest measurement: 0098 FM tuned WLTW 106.7. Reception established at rssi=99 stereo=1. One 15-second listen ran. Abe tapped skip. Hardware PASS for reception. Cabin UNKNOWN from the skip; Abe reported still no sound. 0086 remains the verified QN8035 identify baseline.
- Evidence: extracted `fm.drv`, `extract-0086-return/r86/fm-commands.log`, QN8035 datasheet Rev 0.08
- Build: 0086
- Blocker: Tuner chip is unphotographed. Linux has no FM driver for this radio.
- Next: Preserve the 0086 QN8035 implementation. Develop frequency selection, station scanning, and radio controls from verified factory operations. Do not rerun 0086. Seek helpers stay unused until a later approved test.

### Reverse detection

- Status: FAILED on PE11 in the watched runs. Factory script names PE11.
- Latest measurement: 0095 CAMERA reverse watch: PE11 stayed 0 for 8 samples. `PE_DAT` stayed `0x00001000`. Abe has not recorded whether reverse was engaged.
- Evidence: 0079, 0080, 0081 logs
- Build: 0079–0081
- Blocker: PE11 did not change during the reverse step. The reverse wire may be MCU-side, or the step did not assert the factory pin.
- Next: Factory firmware names `reverse_det`, `back_io`, and `Parking_det`. No named MCU reverse UART command was found. 0095 keeps an independent PE11 read-only watch because 0093 never completed camera preview. Do not drive PE11.

### Backup camera

- Status: VERIFIED for live reverse-camera picture. Automatic reverse-trigger detection remains unresolved.
- Latest measurement: 0080 Abe saw a camera image. 0095 preview opened `/dev/video3` `sun4i-tvd` input 1, 720x576 stride 720, and captured 52 then 53 frames. Abe later confirmed the live reverse-camera picture works. Camera hardware PASS.
- Evidence: 0080 car read, 0095 camera-preview.log, Abe 4:09 PM ET observation
- Build: 0080, 0095
- Blocker: Automatic reverse-trigger detection is a separate unresolved function. PE11 stayed 0 on 0095.
- Next: Preserve the working 0095 live preview. Do not rebuild it unnecessarily. Do not drive PE11.

### Android Auto

- Status: NOT STARTED in the saved Linux logs. Abe stated at 2:19 AM ET that Android Auto, Waze, and touchscreen interaction previously worked. That owner observation is recorded. Saved 0074 logs show LEHU start at 569 s, phone USB connect, then babble, and no completed AOAP session. This diagnostic boot skipped LEHU.
- Latest measurement: Home screen has P-Link, not Auto Play. P-Link is mirror screen, not AOAP. The post-install boot enumerated USB devices and did not start LEHU.
- Evidence: `COMPATIBILITY.md`, 0074 LEHU start at 569 s, Abe 2:19 AM ET statement, `extract-0081-ext/messages`
- Build: 0074 started LEHU; later diagnostic images skip LEHU
- Blocker: MCU, audio, buttons, and a slow SD clock. Genuine Android Auto is not a hidden factory checkbox. Saved logs still do not show a completed AOAP session.
- Next: Android Auto and Waze were previously demonstrated. Do not require another full Android Auto test yet. Production optimization continues independently. Diagnostic images still skip LEHU.

### Linux performance and startup time

- Status: PARTIAL
- Latest measurement: 0086 kernel start 0.00 s. p2 mounted 1.11 s. p2 remount 3.64 s. p3 mounted 4.28 s. Launcher start 6 s. Runner `STARTED` 7 s. `DONE` 76 s. `DIAG DONE` 76 s. Live DTB `max-frequency=12000000`. Uncached `/dev/mmcblk0p2` 1 MiB reads 1139757 bytes/s.
- Evidence: `extract-0086-return/`
- Build: diagnostic revision 0086
- Blocker: MMC clock register unread because `CONFIG_DEBUG_FS` is off. 0086 uncached p2 reads were 1139757 bytes/s. 12 MHz 1-bit theoretical payload is 1,500,000 bytes/s.
- Next: Do not rerun 0086. 12 MHz diagnostic throughput and storage integrity passed. Production source keeps the verified 4 MHz limit until a later approved production change. 4 MHz, 1 MHz, and 400 kHz recovery DTBs stay on FAT.

### Direct computer communication

- Status: FAILED for front USB-A to PC. PARTIAL for SD card as the data path.
- Latest measurement: No safe A-to-A cable. FEL VBUS switch unmeasured. Logs return on the SD card and are read in the PC reader.
- Evidence: `RESEARCH.md`, USB-00
- Build: none
- Blocker: Front USB-A VBUS and host role.
- Next: Keep using the SD card for logs. Do not invent a USB cable procedure.

## 2026-12-25 independent MCU replay

Independent host work on codex/mcu-rx-analysis at b4dd0db adds read-only file replay and source/mode tracking. The 0095 MCU capture contains clock reports only. No change to Cursor 0096, deployment, Bluetooth verification or cabin audio status.

## 2026-12-25 independent 0096 review

Cursor 9dd59b0 remains the prepared 0096 package. Codex 302fdc8 is a separate source repair, built only inside a disposable container. Do not treat the original hashes or predeploy result as covering these fixes. The last verified radio state remains 0095.

## 2026-12-26 offline audio and MCU findings

The previous 0096 package wrote UI volume 20 to both codec mixers and AuxDevice. That predicted 92.88 dB codec attenuation before AuxDevice, matching the powered 0084 second-tone settings. The current package holds DAC Playback Volume at 20 and lets headphone and AuxDevice follow the UI volume. Steady-state factory gain remains unresolved. Do not infer an MCU failure from silence. No hardware changes.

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

## 2026-12-26 independent Codex 63c3f9a and d0b62f9 review

Codex commits `63c3f9a` and `d0b62f9` on `codex/d0-trace` were reviewed against the immutable SPI backup, extracted factory firmware and the saved 0095 capture. The merge-base with main is `cc2528a`. Codex `63c3f9a` added `audit_d0_consumers.py`. Codex `d0b62f9` added short handover notes. Those notes were replaced with independently verified findings. The Codex audit ran and printed `AUDIT_D0_CONSUMERS_OK`. The integrated audit also printed `AUDIT_9B_A4_OK`. ARM claims were rechecked by independent disassembly.

`63c3f9a` is accepted for the direct D0/50 dispatch, the bounded app_root state scan, the 19+5 direct slot `0x620` inventory, the `0x9B` constant `0x0000010B`, and the FM ioctl 1/2 limit. It is incomplete on three points: it did not identify PLAY/PLAY0 as the owner of the separate `0xD3` handler, it did not record that ioctl 2 has a special `0x9B` builder, and the committed script does not contain the three negative checks named in the Codex test note. `d0b62f9` is accepted only as a short note set. It does not identify slot `0x708`, `0xBA4C`, `0x9B` endianness, or PLAY ownership of `0xD3`.

Direct V7.33 ioctl 2 compares `0xD0` at `0x120` and dispatches builder `0x2500`. The builder stores the input word at `+0x2BA`, clears `+0x2BC` and bit 0 of `+0x2BE`, then calls writer `0x214C`. The ioctl returns 0 without waiting for RX `0x50`. The writer can fail if the UART handle is zero; the ioctl result stays 0. RX `0x50` at `0x13A0` updates `+0x2BC` and bit 0 of `+0x2BE`, does not compare the stored request, and returns to the receive loop at `0x1D18`. UART halfword stores of those fields exist; UART halfword loads do not. The bounded app_root scan found no direct read of `+0x2BA`, `+0x2BC` or `+0x2BE`. `init` stores the ioctl 13 pointer at `0xE1712500+0x70`; later init consumers of that stored pointer were not fully classified. `0xD0` is not classified as an amplifier command.

Host `0x9B` is requested once, from app_root message 0 at `0xC2B0`, after FM ioctl `0xD3`, `0x99` and `0x82`. The payload word is `0x0000010B`, stored little-endian as `0x0B` then `0x01`. V7.33 builder `0x2640` copies those two bytes. Computed unsent frame: `55 AA 02 9B 0B 01 57`. The meaning of `0x10B` is unresolved. It is not present in `app_config`. Init `0x10B` is a display line number. No RX handler compares `0x9B`. No amplifier or A5 relationship was established.

Host `0xA4` is requested once, from app_root message `0x13` at `0xC7C4`, and only if a prior call succeeds, a low halfword equals `0x37`, and cached `mcu_ver` is still 0. `0xBA4C` reads that version through KEY_IC ioctl 19. Slot `0x708` is UART_COM ioctl 15, which reapplies the stored baud. The path then requests `0x82`, delays, and requests `0xA4` with payload 0. Computed unsent frame: `55 AA 01 A4 00 5B`. Amplifier, Bluetooth and MCU peripheral-power roles are not demonstrated.

Startup FM ioctl `0xD3` opens `b:\AUDIO\FM`. The FM handler accepts only ioctl 1 and 2 and returns `-1` if `0xD3` is delivered unchanged. PLAY and PLAY0 share ioctl `0x345C`, which stores `0xD3` at software field `+0xD8` for later sample copying. The startup caller discards the FM result. Neither path was shown to enable analog playback, external circuitry or the cabin amplifier. Kernel SVC `0x310` translation was not reconstructed.

Factory software startup recovered so far is init PE2 high then `0x82`; app_root message 0 FM `0xD3`, `0x99`, `0x82`, `0x9B`; and a conditional message `0x13` path with ioctl 15, `0x82`, delay and `0xA4`. Mute, AuxDevice, codec and PE2 standby/restore remain separate. Linux 0096 listens on UART2 at 460800, keeps MCU transmit gated, leaves PE2 observe-only, and does not send those factory requests. That missing software behavior is proven. It is not a proven cause of cabin silence.

No 0096 implementation defect was found. Initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes) and boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes) stay unchanged. Offline tests: aux proto, 4 factory-audio, 5 standby, 4 display GPIO, UART/startup/V7.33 audits, `AUDIT_D0_CONSUMERS_OK`, `AUDIT_9B_A4_OK`, three negative checks, 59 MCU frame checks, 7 replay tests, 8 menu tests, 11 playback tests and 10 aux-restore tests. Card not written. SPI hashes unchanged. PE2 undriven. No UART, MCU, amplifier, codec, AuxDevice or GPIO transmit. See `linux-zcd/docs/FACTORY_D0_9B_A4.md`.


## 0103R2 evidence update

See [0103R2 verified results and next tests](../linux-zcd/docs/0103R2-verified-status.md). Bluetooth controls, metadata, seek, reconnect and FM passed. Calls were detected outside the telephone menu. Caller audio was reported silent after cleanup mute. Separate four repeat underruns from eleven clean player completions. Keep remote keys optional and test parking guidelines separately.


**Independent offline 0104 DAC review.** Branch codex/silent-dac-path commits ba0d7c0 and 2f84cd6. Both A2F18A6D and 5160D6DE helpers clear DAC inputs during FM mix restoration and request a split mixer enum. Check actual first-running OM_DACA with tools/audio/read_dac_return.py before interpreting hearing results. 0103R2 has 15 direct DAC samples and one split mux, all DVOL 43 and HPVOL 20. Extra DAC attenuation is a leading candidate. The branch changes mixer routing and validates it, with 59 passing host tests and targeted simulation. No package rebuild, SD access, hardware transmissions, gain increase or new physical result. See linux-zcd/docs/0104-dac-path-review.md.


**Independent 0104 return replay.** Local codex/pcm-write-repair 402da3b and c707423. All ten Linux attempts failed before confirmed RUNNING. Actual TinyALSA 2.0.0 source with simulated ARM kernel fallback reproduces 94/282/564/752 writes and a stale application pointer. One prepare and direct ALSA writes passed all four lengths offline. BACK now exits FULL after checkpoint. See linux-zcd/docs/0104-pcm-reproduction.md. Physical Linux audio unresolved. No image built, card access, hardware transmission or gain change. Do not repeat 0104.
