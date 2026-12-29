## 2026-12-29 0107 Factory Gain Comparison

`ZCD7106-20261228-0107` was rebuilt offline with Factory Gain Comparison after an independent review of Codex `07b5a89`. Initramfs `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes). Boot script `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `E4B8B86E1E37AB067D65FE010276D1B54C427BD02E0E4BF8E12B3760B7A8FFCD` (797820 bytes). Packaged panel service `326C417A8D47048FE52D05ED24CE42FBB5F15BE372F95F93FBA51A4EEDDC27EC` (673728 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107 hashes are superseded: initramfs `DD9BBD2A43FB012512F90B171A369116019E6D22D4592C6428C1EDDCC6CEB716` (5555150 bytes), boot script `A90D1FDB5E8E619244C4C7061E8F92D055C5EE5BFCCCEE51FEE14FD9D24831F9`. SPI hashes unchanged. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Factory PLAY cache discovery is substantially correct. Successful analog init writes HPVOL 59, then interface setup reads that hardware volume and replaces the cached PLAY level with 30. Default mapping sends PLAY 30 back to HPVOL 59. The ARM replay uses simulated memory and stubbed dependencies. It does not establish live factory registers. Linux production remains DAC mixer 20, raw DVOL 43, headphone 20. The suniv TLV model is nominal digital -49.88 dB, analog -43.00 dB, combined -92.88 dB against factory replay 0.00 / -4.00 / -4.00 dB. Difference 88.88 dB is a model, not cabin SPL. Saved 0105R2 samples remain preparation `OM_DACA=0xCC068614`, seven direct `0xCCE48414`, one mixer `0xFFE28214`, all `DAC_DPC=0x8002B000`. Production DTB still routes Headphone to HPCOM. Factory method 1 clears HPCOM and COMPTEN. The HPCOM comparison stayed offline and did not change the production DTB.

Settings, Diagnostics, Linux Audio, Factory Gain Comparison runs Bluetooth baseline, Linux reference, progressive digital DVOL 40 through 0 with HPVOL 20, progressive analog HPVOL 22 through 59 with DVOL 43, routing at reference gain, then confirmation. Raised digital and analog gain are never combined. Every step restores DVOL 43 and HPVOL 20. BLIP ONLY stays separate from HEARD. PCM completion is not cabin sound.

Offline validation: `INDEPENDENT_PLAY_CACHE_AUDIT_OK`, `GAIN_CACHE_REPLAY_OK`, `HPCOM_ROUTE_DIFF_OK`, `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=27 failed=0`, `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=75 failed=0`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=423 failed=0`, `PREDEPLOY_0103_OK`. Unpacked 12974679 bytes, available RAM 26696 kB. Do not install 0107 until Abe approves that write. Do not send Abe to the car. See `FEATURE_STATUS_0107.md`, `linux-zcd/docs/zcd7106-0107-offline.md` and `linux-zcd/docs/0107-factory-play-cache.md`.

## 2026-12-29 0107 panel, learning, and day/night

`ZCD7106-20261228-0107` was rebuilt offline with front-panel decode, production button handlers, button learning, optional factory SEL knob mode, headlight classification, automatic day/night, calibration, and diagnostics. Initramfs `DD9BBD2A43FB012512F90B171A369116019E6D22D4592C6428C1EDDCC6CEB716` (5555150 bytes). Boot script `A90D1FDB5E8E619244C4C7061E8F92D055C5EE5BFCCCEE51FEE14FD9D24831F9` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `BF69F8DB73ED33106CCFD612A911690018972C0F1A049039B161D8D9818972F7` (797820 bytes). Packaged panel service `326C417A8D47048FE52D05ED24CE42FBB5F15BE372F95F93FBA51A4EEDDC27EC` (673728 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107 hashes are superseded: initramfs `FF45E14B74845E9A75DA2DE626DECAD9E723672F16307879F06BDAFA5F6E5FE8` (5237286 bytes), boot script `679F46323D6214651A919FBA11124B0F5A8076EC8A0E34DBC3D6EA3C49B159B8`. SPI hashes unchanged. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Factory profile-zero KEY_IC table `0xE0A03BC0` and type-1 table `0xE0A03940` were re-verified against the SPI backup. RX `0x10` and `0x11` type 0 enter the profile-zero table. Type 1 branches to `0xE0A03940`. Payload byte 5 selects the index. Payload byte 0 is table type. `0x10` is press and `0x11` is release. Hold time is press to release. Knob push is not defaulted to index `0x0B`. MODE/HOME/POWER stays unbound until learned. Saved 0103R2, 0104, 0105R2 and 0106 logs still contain no `0x10`/`0x11` events. The factory headlight classifier matches app_root `0xBAB8`. Saved LRADC 39 and 32 remain unconfirmed headlights because knob activity produced similar values. Automatic day/night stays off until calibration succeeds. High beam is not shown. PE2 stays undriven. PE11 stays input-only.

Offline validation: `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=27 failed=0`, `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=72 failed=0`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=411 failed=0`, `PREDEPLOY_0103_OK`. Do not install 0107 until Abe approves that write. Do not send Abe to the car. See `FEATURE_STATUS_0107.md` and `linux-zcd/docs/zcd7106-0107-offline.md`.

## 2026-12-29 0107 offline package

`ZCD7106-20261228-0107` is prepared offline in `f1c200s-linux-zcd/output/0107`. Initramfs `FF45E14B74845E9A75DA2DE626DECAD9E723672F16307879F06BDAFA5F6E5FE8` (5237286 bytes). Boot script `679F46323D6214651A919FBA11124B0F5A8076EC8A0E34DBC3D6EA3C49B159B8` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged streamed player `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes). Packaged UI `D007D7FDEAFF7E4659D5C5F54737F388559D1A5BCCB9F7BC8BCF2C2EA67E540E` (784404 bytes). Touch calibration is `invert_x 1`. SPI hashes stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Codex `710c097` is partially confirmed and its touch, flicker and FINISH repairs are kept. `e731bd3` is partially confirmed: the streamed player is packaged and Linux cabin audio stays unconfirmed. `d43368c` is partially confirmed: `0x10`/`0x11` stay observe-only, payload byte 0 is table type, and no button is assigned. `6363e49` is partially confirmed and was not integrated as-is. 0107 keeps factory EQ User/Classic/Rock/Pop, hardware rollback, MCU result matching, discovered USB/SD without mounting the boot card, AUX `0x41`, four FM presets, phone-time before a valid MCU clock, logo-controlled splash, camera `show=1`, and 0105R2 PE11 evidence. Automatic reverse, panel buttons, LRADC headlights and Linux speaker audio remain unconfirmed. Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=72 failed=0`, `PACKAGE_TESTS passed=411 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not install 0107 until Abe approves that write. Do not repeat 0105R2 or the unchanged 0106 AUDIO test. See `linux-zcd/docs/zcd7106-0107-offline.md`.


## 2026-12-28 0106 return

The radio booted `ZCD7106-20261228-0106`. Read-only return at 11:24 PM ET: p2 stayed `EC6F75241AE9940AE5459EDFACACD1B94ADC27EFD18875A03324348F2BA6A623`, FAT boot script stayed `154027CC4C5E9493C217B40CC67042BFBE6FB61FD87A5C1F71325F938A35D449`, p3 is now `A086C99F65087B59E6AB5AE6880F9E3EB71B1CBF5C0F8BEDCC5B6E7657DEEB77`. Boot magic `eGON.BT0`. The 0106 results directory holds only a partial `ram-init.log` with the two p3 mount lines and no splash, menu-exit or sync line. Production UI logs stayed in RAM because the session did not finish cleanly. New `zcd-ui/prefs.conf` records `volume=16` and `source=Bluetooth`, which the UI writes after a tap or knob change. Videos show the Highlander home screen, working volume knob, Bluetooth connected with sound, delayed touch, a stuck Bluetooth Confirm dialog, and no reverse camera. The Toyota splash is not in the clips. Clock and date read 8:08 AM TUE, JAN 7. Do not rewrite the card. Do not repeat 0105R2. See `linux-zcd/docs/zcd7106-0106-return.md`.

## 2026-12-28 authorized 0106 install

Abe asked for an independent 0106 review and installation while Codex was unavailable. Independent review of PR 38 at `65bbcd0` found one blocking reverse-camera defect: the production UI redrew the Camera menu over `/dev/fb0` every 80 ms while PE11 stayed low. That repair keeps the camera on the framebuffer during reverse, restarts the preview if the child exits, and keeps the saved PE11 mux and pull until restore succeeds. PE11 is never driven. MCU commands stay on the 0103 profile. Ordinary volume stays at 20. Gain was not raised. PR 38 was not merged.

The installed package is `ZCD7106-20261228-0106`. Initramfs `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` (5225051 bytes). Boot script `154027CC4C5E9493C217B40CC67042BFBE6FB61FD87A5C1F71325F938A35D449` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `EB33534F2AA797C99596B136294FE85F461C3F6959AE40515F05E3E2EE12EFF6`. Precheck p3 `9CD05E97E8B4F2B7B9167B1314183C149CAF3D7A48A7F533CC08E4610A3C5B35` holds the 0105R2 logs and was preserved. Backups are in `output/0106-deploy`. The write completed at 11:13 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `EC6F75241AE9940AE5459EDFACACD1B94ADC27EFD18875A03324348F2BA6A623`. p3 unchanged. Boot magic `eGON.BT0`. Live flag and build ID `ZCD7106-20261228-0106`. All 24 packaged hashes matched. 0105R2 is kept on p2 as `zcd-0105R2.cpio.gz` and `zcd-0105R2.flag`. Earlier packages, p3 logs, kernel and recovery DTBs were preserved. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected at 11:14 PM ET. The radio has not booted 0106. Do not repeat 0105R2. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0106-live.md`.

## 2026-12-28 0105R2 return and 0106 PE11 reverse

The radio booted `ZCD7106-20261228-0105R2`. Read-only return at 10:10 PM ET: p2 stayed `EB33534F2AA797C99596B136294FE85F461C3F6959AE40515F05E3E2EE12EFF6`, p3 is now `9CD05E97E8B4F2B7B9167B1314183C149CAF3D7A48A7F533CC08E4610A3C5B35`. Boot magic was unread because `PhysicalDrive1` access was denied. The session ran about 36 minutes and FINISH was confirmed. Live camera saw 318 frames. PE11 was claimed as a pulled-up input and recorded low in Reverse and high again in Park. Parking lines stayed fixed. SIGNAL MONITOR recorded `angle=none`. The repaired Linux player reached RUNNING and drain OK. HEARD count is 0. MEDIA, MIXER and LONG were BLIP ONLY. LOUDNESS was NOT HEARD. PRE FAILED because the 3-second clip can end during the post-unmute hold. MCU transmits were `0x83` and `0x84` only. USB reported no devices. Do not repeat this 0105R2 session. See `linux-zcd/docs/zcd7106-0105r2-return.md`.

`ZCD7106-20261228-0106` was rebuilt offline so the production UI claims PE11 as that same pulled-up reverse input, shows the camera while PE11 stays low, and restores the saved mux and pull afterward. PE11 is never driven. Initramfs `1C24CF2DF78159A50EA0DC1C900CF3F3BF4D618E6937A5730603476E50EA0640` (5225412 bytes). Boot script `665670F0269A967F2D14E5F7C4C9F7C3C900283245B452D2EFF56D0DC1277F42` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Previous 0106 hashes are superseded: initramfs `EB98D9D2ABF19352C0AC2469F92ECFF8572A20C7AE739BA3A120970F3842C912` (5218745 bytes), boot script `3DEF37BD46B715068ABFE1F3B3A4EE24FAA004E05AD5904AE10FB45BF398B79F`. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. SPI hashes unchanged. The SD card was not accessed for this rebuild. Offline validation: `UI_TESTS passed=81 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.
## 2026-12-28 0105R2 CAMERA & STEERING diagnostic

`ZCD7106-20261228-0105R2` is prepared offline in `f1c200s-linux-zcd/output/0105r2`. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). Boot script `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It adds a CAMERA & STEERING menu to 0105R1 and keeps the existing 0105 work. The 0104, 0105 and 0105R1 outputs are unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R2. Offline validation passed: `PACKAGE_TESTS passed=415 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `AUDIT_0105R2_OK`.

Codex `8ba1116`, `7569f6f`, `df9f37c` and `ba94e08` were confirmed against the SPI backup, and `audit_sd_logo.py` printed `SD_LOGO_STATIC_OK`. The factory configuration loader reads only internal `d:\app_config.bin`. Wallpaper is a separate setting at group 0 `+0x14`. Hot insertion can start the `ePDKv100.img` updater. No manufacturer-specific vehicle settings were found beyond the artwork. The logo menu password check is at `app_root` `0x82F70`. The local kit's `bg_default6.bgd` matches SPI and only its preset JSON is committed.

CAMERA & STEERING only records MCU receive traffic and excludes button reports from steering candidates.

Do not stage update images, `config.bin`, `app_config.bin` or `setting.bin`. Do not write the card until a later write is approved. The Highlander production UI stays separate. See `linux-zcd/docs/zcd7106-0105r2-offline.md`.

## 2026-12-28 0105R1 Toyota splash and factory configuration audit

`ZCD7106-20261228-0105R1` is prepared offline in `f1c200s-linux-zcd/output/0105r1`. Initramfs `475BFF41F963717BA9CF971F69D04A62479940CECF6036C8C0E0F10B29D597E8` (4171632 bytes). Boot script `24E0BAF0EF5D8F1832751B5A9E974B70CE00858DEAABAE9C26C86463E1CEA3D9` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It keeps all 0105 diagnostic work and adds the Toyota startup splash; the 0105 output is unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R1. Offline validation passed: `PACKAGE_TESTS passed=351 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Configuration audit: all 59 application keys match `app_config.fex`; `output_format` and `PowerOffLogo` have no consumer. `panel_key=0` is one of 26 profiles. MODE, HOME, PREVIOUS, NEXT and the knobs have factory handlers, and no GPIO is configured for a knob push. No vehicle profile, steering-angle input, guideline renderer or CAN section exists. The factory USB phone link is mirroring and AUX2 and `app_test` are uncalled. The full table of used, disabled and unused settings is in `linux-zcd/docs/zcd7106-0105r1-offline.md`.

0105R1 adds no MCU command and no hardware write. Do not write the card until a later write is approved. The unchanged 0104 tests should not be repeated. See `linux-zcd/docs/zcd7106-0105r1-offline.md`.

## 2026-12-28 0105 offline package

`ZCD7106-20261228-0105` is prepared offline in `f1c200s-linux-zcd/output/0105`. Initramfs `09D11BF7DEE116C8B02C1BFCDF496E264104E3120780B5824E6FAE3C1FFA26AF` (4119035 bytes). Boot script `053E083B683994117033F89EE369EF4D7AD2749DDD79DA331DA43C2E82DFF627` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). The inner filenames keep their 0103 names. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105. Offline validation passed: `PACKAGE_TESTS passed=348 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Front panel: factory `key_para.panel_key=0` selects profile 0 at KEY_IC `0xE0A03BC0`, indexed by MCU receive `0x10` and `0x11` payload byte 5. 0104 recorded no dedicated panel button events. 0105 records an idle baseline and three guided presses per button on one timeline across MCU, Linux input, GPIO, LRADC and touch. Panel tests are observe-only.

The gain comparison, PE11 and new FM tuner writes need review and approval before installation. No new MCU command is added. Do not write the card until a later write is approved. Do not repeat the unchanged 0103R2 or 0104 tests. See `linux-zcd/docs/zcd7106-0105-offline.md`.

## 2026-12-28 0104 return

The radio booted `ZCD7106-20261228-0104` once in the 2007 Toyota Highlander. Initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes). Read-only return: p2 unchanged `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`, p3 now `4CA64397DB937407AD54998A6364878B043E737B2D222FB74C6A3BB9F5503C2B`, boot magic `eGON.BT0`. FINISH saved the results.

Abe confirmed the speaker channels: `0x80` front left, `0xA0` front right, `0xC0` rear left, `0xE0` rear right. Speaker, volume, tone and EQ checks passed. Bluetooth reconnection, metadata and navigation audio passed. Incoming calls, reject `0x86`, answer `0x87`, two-way call audio on the Bluetooth route with `0x84`, transfer `0x93` and end `0x85` passed. FM was heard. The color camera worked and its embedded guidelines stayed fixed in the stationary steering test. No steering or reverse signal was found; PE11 stays in mux 7. The knob's rotation was recorded. Knob push and the panel buttons recorded no dedicated events. LRADC moved between 39 and 32 during the headlights test, which remains a candidate. All 102 MCU commands were within the approved set.

All ten Linux playback tests failed before reaching active playback. The likely cause is tinyalsa 2.0.0 resetting the ALSA application pointer on each 1024-frame write. This adds no new cabin sound evidence, and the 0103R2 Linux cabin tone FAIL stands. Do not repeat the unchanged 0104 package. Repair the player before another Linux playback test. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-return.md`.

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

Independent review of Codex `95b8bb6` confirmed the missing host command `0xB9` in UART_COM V7.33. Ioctl max is 17. Stub `0x2BC` calls builder `0x2908`, which writes `55 AA 0E B9` plus 14 bytes and rejects any unsigned byte above 20. The error string is `eq gain err@%d`. V7.33 RX `0x0F` starts at `0x1C84`. Desktop `0x91` wrappers pass payload 0. `0x9F` stays on the update path. Recovered UART_COM callers use ioctls 2, 8–15 and 16. No recovered caller uses UART_COM ioctl 17. Desktop ioctl 17 is radio send. orange.mod ioctl 17 opens display. key_ic opens UART_COM and uses ioctl 2 for `0x9D`. MCU firmware remains unread. Do not send `0xB9`. See `linux-zcd/docs/MCU_UART_V733.md`.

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

Factory Bluetooth switch-in requests slot `0x628` ON before source `0x50`. Desktop `0xD8FC` selects `0x83` or `0x84`. Init still sends `0x82` after PE2 high. App entry still sends `0x99` then `0x82`. Separate Bluetooth helpers can send `0x88`/`0x8B` when Bluetooth state is 5. None of those meanings is electrically proven. UART2 remains listen-only. `0x84` is still not ready for a controlled transmit test.

## 2026-12-27 0101 0x14 timeline and 0x84 matrix

0100 replay: first `04 02` 00:05:01, first `04 04` 00:05:16 during FM, first `03 05` 00:05:45, search `05 05`, connect no `0x14`, play first `04 03` 00:07:30, pause `04 03` then `04 04`, disconnect `03 05` then `05 05`. Names stay unassigned. `0x15` remains 242 length-14 reports, payload unpublished. `0x84` is factory-software verified and not transport, hardware, prerequisite or recovery verified. Not ready for separate approval.

## 2026-12-27 0101 MCU 0x14 and 0x15 decode

0100 `mcu-svc-rx.bin` SHA-256 `38A9BAB94A202090C2D01C92FD6A03D0D56D05C5A4A10959F6461D5F95E084D2`. 2798 frames. `0x14` pairs `03 05` 24, `04 02` 20, `04 03` 20, `04 04` 40, `05 05` 40. Connect window had no `0x14` or `0x15`. Play first `04 03` at 00:07:30. V7.33 `0x15` handler `0x16C4` requires length `payload[0]+2`. All 242 reports length 14, first byte `0x0C`. Last byte `01` 11 times and `00` 231 times. Payload bodies unpublished. `0x84` remains unqualified.
## 2026-12-27 0100 MCU and Bluetooth architecture review

Independent offline review after Abe completed 0100 and reported still no sound. Abe also confirmed CAR-KIT Bluetooth starts even when a defective SD image prevents Linux from booting. That observation supports an independently operating MCU or Bluetooth subsystem. It does not prove Bluetooth audio reaches the speakers.

Codex `9eb0387` is confirmed against packaged 0100 menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Live AUDIO reused `_hit`, which also identifies the selected route. Codex renamed that live input to `_audio_touch_hit`. Independent review found the same collision on CONTROLS live volume and renamed it `_controls_touch_hit`. 0100 radio logs show no live mute or stop, so the collision did not trigger on that boot.

0100 START FULL TEST started and completed all ten AUDIO runs. Abe tapped NOT HEARD on every route and on the FAD30 repeat. Owner-reported silence is kept separate from those taps. Each run accepted 96000 frames and recorded `drain=OK`. AuxDevice acknowledged 231 writes. MOD9 wrote `0x4D`. Balance and fade plans matched factory arithmetic. PE2 stayed mux 7 data 0. MCU RX was 2798 mixed frames after AUDIO. First non-clock frame was `0x14` at 00:05:01 during FM.

`0x49 XOR 0x4D = 0x04`. The class map keeps the same input bits. Bit 2 is class loudness until the chip mark is read. Both routes were silent.

Working architecture is a combination: Allwinner headphone analog, AuxDevice source select, CAR-KIT UART status, and MCU mute/enable candidates. UART2 460800 cannot carry stereo PCM. `0x84` is not ready for a controlled test. PE2 remains a factory GPIO of unknown load. `6925C` / AC6925C remains a hypothesis. Offline repair initramfs `699C839521FECC46447306A6E52A5D0724A43197DB599799B25CA7D8E86E5E37` (5034704 bytes) is uninstalled. Card not written. No hardware transmit. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-bluetooth-mcu-audio.md`, `linux-zcd/docs/zcd7106-083-084-qualification.md` and `linux-zcd/docs/zcd7106-bt-audio-diagnostic.md`.
**0100 return 2026-12-27** Saved `mcu-svc-rx.bin` SHA-256 `38A9BAB94A202090C2D01C92FD6A03D0D56D05C5A4A10959F6461D5F95E084D2`, 33911 bytes, 2798 frames. Commands: `0x12` 1717, `0x13` 350, `0x14` 144, `0x15` 242, `0x30` 1, `0x31` 1, `0x33` 172, `0x34` 171. keys=0. No `0x83` or `0x84`. Transmit gated. AUDIO stayed clock-only. First non-clock frame was `0x14` at 00:05:01 during FM. That capture does not identify amplifier, PE2 or A5 ownership.

**0100 install 2026-12-27** No MCU firmware write. No MCU command was transmitted. Listen-only UART remains in force.

**0100 offline speaker investigation 2026-12-27** Codex `8b8460c` removed three `tail` uses. Independent replay accepted 9/9 saved 0099 verdicts. Codex 5/5 routing claim failed without host `zcd-aux`. Packaged BusyBox qemu replay accepted the nine 0099 logs through HEARD/NOT HEARD/SKIP. Offline 0100 initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes), boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0100 not installed. Cabin FAIL stands. Do not write the card. Do not send Abe until a later write is approved. See `linux-zcd/docs/zcd7106-0100-offline.md`.
**0099 return 2026-12-27** Saved `mcu-svc-rx.bin` SHA-256 `25BE86CF17215D60BC835A755837A3602525EAF0A4071F6049FD9B505FEA0FFA`, 12636 bytes, 972 frames, all `0x12` clock. No `0x13`, `0x14`, `0x19`, `0x33` or `0x34`. No `0x83` or `0x84`. Transmit gated. That capture does not identify amplifier, PE2 or A5 ownership.

**0099 install 2026-12-27** No MCU firmware write. No MCU command was transmitted. Listen-only UART remains in force.

**0099 offline audio routing 2026-12-27** Codex `7afce10` and `46b29aa` were independently checked against the installed 0098 package and copied 0098 logs. Capture repair was incomplete until PID, drain, two-run isolation and hearing checks were added. Window audit now requires 0098 registers, pointers 48020/48026 and first non-clock RX at 00:01:59. Offline 0099 initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes), boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). `PREDEPLOY_0099_OK`. Card not accessed. 0099 not installed. Cabin FAIL stands. Do not repeat 0098. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0099-offline.md`.
# MCU_REVERSE_ENGINEERING.md

**0098 offline replay and menu repair** Both 48000-frame drains followed full Aux channel ACKs with PE2 mux 7. Both after-playback snapshots precede first non-clock RX at 00:01:59. Host TX and electrical amplifier state cannot be inferred. FM reception PASS, hearing skipped. Abe reports silence. Source fix 7afce10 captures current player output before archiving. Four simulated verdict cases and 10 amp tests passed. No image change, SD access or transmission. Do not repeat 0098.

**0098 return 2026-12-27** Saved `mcu-svc-rx.bin` SHA-256 `E00245C6061EF2CC8341C9F6FD95F547A2300C82307CDD1D79DBD43AC63D4823`, 25044 bytes, 2446 frames. Counts: `0x12` 990, `0x13` 648, `0x14` 31, `0x19` 1, `0x30` 1, `0x31` 1, `0x33` 387, `0x34` 387. AUDIO window was 140 clock frames only. Mixed media-like frames started after AUDIO. No `0x83` or `0x84`. Transmit gated. That capture does not identify amplifier, PE2 or A5 ownership.

**0098 install 2026-12-27** Installed 0098 keeps UART2 listen-only at 460800. No MCU bytes were transmitted during the card write. PE2 and A5 stayed undriven.

**0098 boot logo review 2026-12-27** `app_root` `0x94244` reads `d:\app_config.bin` `logo_para`/`logo_type` into selector `0xD261C`. Saved selector is zero at SPI `0x283CC`. Zero skips logo source `0x49` and requests ON `0x94624` / OFF `0x94814`. A failed load stores zero. Other mute callers remain. Nothing was transmitted. See `linux-zcd/docs/0098-logo-mute.md`.

**0098 amplifier lifecycle review 2026-12-27** Init `0x51C` reaches `0xA77C` after `0x82` and requests mute before app_root launch. `0x2A50` is a headbar volume event. Video-in uses two Bluetooth-state-dependent audio requests. Known app_root PE2 BL sites remain standby and wake. Linux RX cannot verify factory host TX. Nothing was transmitted. See `linux-zcd/docs/0098-amp-lifecycle.md`.

**0098 drain repair 2026-12-27** Factory `0x83`/`0x84` are selected only in desktop `0xD8FC`. App_root has 30 ON and 43 OFF requests. FM and media both request ON after source select. V7.33 ioctl 2 has no `0x83`/`0x84` special case and does not wait for ACK in the generic send helper. `0x82`/`0x98`/`0x99`/`0x9A` remain separate. No factory working-speaker UART capture exists. MCU firmware is unavailable. Nothing was transmitted.

**0098 offline playback and FM repair 2026-12-27** 0097 RX `D72459935D7C9CBB9660FBCC623D47BFCB0190FC80421C506433E0158D20E0E1` replayed 2339 frames, all `0x12`. 0096 had mixed `0x12`/`0x13`/`0x14`/`0x19`/`0x33`/`0x34`. 0095 was clock-only. Clock-only capture does not mean the MCU was inactive, and it does not identify amplifier, PE2 or A5 ownership. Nothing was transmitted.


**0097 owner confirmation and log review** Saved 0097 RX D72459935D7C9CBB9660FBCC623D47BFCB0190FC80421C506433E0158D20E0E1 replay verified 2339 clock reports only. Silence also occurred without the 0096 media-like reports. Neither run identifies A5 or PE2 ownership.

**0097 return 2026-12-27** Saved `mcu-svc-rx.bin` SHA-256 `D72459935D7C9CBB9660FBCC623D47BFCB0190FC80421C506433E0158D20E0E1`, 30407 bytes, 2339 frames, all `0x12`. The 0096 0x13 carryover and 0x33/0x34 counters did not appear. That absence does not prove the MCU media path was off, and it does not explain cabin silence by itself.

**0097 independent MCU history verification 2026-12-27** Independently confirmed 1540/1540 0x13 `payload[2]` matches to previous raw `frame[6]`. V7.33 stores that byte at state `+6` and `paired_key_map` at `+46`. `app_root` keypad reads use state `+14`, not `+6`. 0x33/0x34 store halfwords at `+76`/`+78`; a confirmed application consumer is still missing. Counters progressed before the Linux tone and continued after a reset to 00:00. They do not prove audible playback or amplifier enable. Nothing was transmitted.

**0097 pre-trip receive review** On 0096, 0x13 payload[2] equals preceding raw frame[6] in all 1540 comparable cases. 0x33/34 fit duration and position in binary minutes and seconds. See linux-zcd/docs/UART_COM_VARIANTS.md. No verified amplifier flag or 0x1B captured.

**0097 independent Cursor verification 2026-12-27** Rechecked factory PE2 lifecycle, source `0x43` restore skip, and host `0x82`/`0x83`/`0x84`/`0x98`/`0x99`/`0x9A`/`0x9B`/`0xA4`/`0xD0`. AuxDevice source `0x50` stays separate from MCU `0x50`. Saved 0096 RX still has no host mute or enable frames. Nothing was transmitted. MCU meanings remain UNKNOWN.

**0097 independent Codex review 2026-12-27** Rechecked host send sites for `0x82`, `0x83`, `0x84`, `0x98`, `0x99`, `0x9A`, `0x9B`, `0xA4`, `0xD0` and AuxDevice source `0x50`. Desktop still sends `0x83`/`0x84` from `0xD8FC`. Init still sends `0x82` after PE2 high. App entry still sends `0x99` then `0x82`. `0x9B` and `0xA4` remain app_root slot-620 requests. `0xD0`/`0x50` remain UART_COM state stores, not proven amplifier commands. AuxDevice ioctl 2 still returns 0 with no I2C write. No MCU firmware was read. Nothing was transmitted. Meanings on the MCU remain UNKNOWN.

**Factory versus Linux enable checklist 2026-12-27** The userspace host `0x9F` caller is now named: `init` `0xA4C8` through desktop slot `0x620`. V7.33 ioctl 2 compares `0x9F` at `0x110` and calls helper `0x2A18`, which loads `UART_UPDATA!`. LINE IN remains the only UART `0x96`/`0x97` send sites. MCU meanings of `0x96` and `0x97` stay UNKNOWN. The saved 0096 capture has none of `0x82`, `0x83`, `0x84`, `0x88`, `0x8B`, `0x96`, `0x97`, `0x98`, `0x99`, `0x9A`, or `0x9F`. Nothing was transmitted. Update mode stays closed.

**Mute and enable decode 2026-12-27** Desktop `0xD8FC` still selects host `0x83` or `0x84`. Request 1 now confirmed as record-10 lookup through `0xC7DC`, not a delay. LINE IN start sends host `0x96`; LINE IN stop sends `0x97` between two mute requests. Init shutdown still sends `0x9A` then `0x98` after mute and source `0x43`. Init `0xA4C8` sends `0x9F`. Bluetooth helpers can send `0x88`/`0x8B`. None of these meanings is established on the MCU. Nothing was transmitted. Do not transmit `0x82`, `0x83`, `0x84`, `0x88`, `0x8B`, `0x96`, `0x97`, `0x98`, `0x99`, `0x9A` or `0x9F`.

**Audio finish review 2026-12-27** No new MCU command meaning was established. Factory `audio.drv` startup does not itself identify an MCU mute or amplifier action. 0096 stayed listen-only. Do not transmit `0x82`, `0x83`, `0x84`, `0x98`, `0x99` or `0x9A`.

**Power-pair review 2026-12-26** V7.33 sends `0x99` and `0x9A` through ioctl 2 and the one-byte builder. That path does not wait for a matching reply. Incoming `0x99` and `0x9A` reach the unmatched-command handler. Incoming `0x19` copies up to 30 bytes into the phone-name buffer and posts notification `0x02000006`. The saved 0096 capture contains two `0x19` frames and no `0x82`, `0x83`, `0x84`, `0x98`, `0x99` or `0x9A` frames. `0x19` is not an acknowledgement of `0x99`. MCU-side handling remains unread. Nothing was transmitted.

**Offline 0x99 and 0x9A review** App root event 0 at 0xC084 reaches 0xC274 (0x99) then 0xC288 (0x82) on the allocation-success path. Standby event 0 requests mute, lowers PE2, then requests 0x9A at 0x93A94. Exit event 1 requests 0x99 at 0x93CDC before PE2 high unless cached source is 0x43. Init shutdown lowers PE2 before 0x9A then 0x98. V7.33 sends both 0x99 and 0x9A through the generic one-zero-parameter builder, with no ACK wait there. No MCU-side behavior or physical A5 connection is established.

**Amplifier trace review 2026-12-26** Independent disassembly confirmed the volume-step use of `0x83` and `0x84`. Request 0 always selects `0x83`. Request 1 selects `0x84` only when inhibit is clear and the selected cached level is nonzero. `init` `0x2A50` sets a stored level, then requests enable when that level is nonzero and mute when it is zero. Shutdown requests mute, then selects source `0x43`. No new MCU command byte was found. `0x82`, `0x98`, `0x99` and `0x9A` stay separate from the mute helper. Nothing was transmitted. MCU handling of these bytes remains unread.

**Factory volume and standby trace** The app_root step handlers 0x3DBF8 and 0x3DC68 read slot 0x5E4, set volume through 0x604 and request mute state through 0x628. With stable selector, 0 to 1 requests ON twice. The first request sees zero and selects 0x83. The second selects 0x84 only if the selected cache changed and inhibit is clear. A 1 to 0 step requests OFF before setting zero. Ordinary positive steps skip 0x628. A separate direct-level path at 0x3CCD4 requests ON after setting a positive level. These are host decisions only. Do not infer power, physical mute polarity or A5 switching.

**0097 drain review 2026-12-26** The saved 0096 MCU capture was replayed offline. No new MCU command meaning was established. No MCU command was transmitted.

**Offline amplifier review** Desktop initialized DATA shows selector 0xE1F22184, inhibit 0xE1F22208 and cached request 0xE1F22270 all zero. These are initial values. Both saved levels 18 and 23 select 0x84 for ON with inhibit clear. OFF or inhibit selects 0x83. D908 caches before dispatch, D984 reads the request, D97C forces success. V7.33 writer 214C can return failure on a missing port, but 285C then 2864 goes to 3A8 which forces zero after release. No MCU acknowledgement or physical pin state follows. Nothing sent.

**0096 MCU capture, independently recounted 2026-12-26** Saved `mcu-svc-rx.bin` SHA-256 `98F5E398F4986385A6753B210E113C641B8E777F395CFF98833F99729CF4ED94`, 48604 bytes, 4955 checksum-valid frames, 0 bad checksums, 0 tail bytes. Counts: `0x12` 1548, `0x13` 1541, `0x14` 75, `0x19` 2, `0x33` 894, `0x34` 895. Every `0x13` payload is 5 bytes, key 0, flags `0x01`; the third byte varies and is unassigned. `0x14` pairs match the known BT-state and call-state fields; call state stayed 5. `0x19` had one empty report and one longer report; personal payload text is not published. `0x33` was only `0x060B` and `0x060A`. `0x34` changed mostly by 0 or 1 and did not equal the clock. Clock payloads progressed from 2020-01-05 03:18 through 03:26, with most adjacent clock payloads repeated. No amplifier meaning is assigned. 0097 logs raw RX bytes separately from MCU text-log bytes. No MCU command was transmitted.


**0096 return and factory gain audit** 0096 offline RX replay from saved mcu-svc-rx.bin SHA-256 98f5e398f4986385a6753b210e113c641b8e777f395cff98833f99729cf4ed94. 48604 bytes, 4955 checksum-valid frames. Counts 0x12 1548, 0x13 1541, 0x33 894, 0x34 895, 0x14 75, 0x19 2. No bad checksums or remaining tail. No verified amplifier flag. The 0096 MCU snapshot bytes counter measured log text. b45e7c7 separates log and binary RX sizes.

**0096 return 2026-12-26** UART2 at 460800 received 4955 frames: `0x12` 1548, `0x13` 1541, `0x33` 894, `0x34` 895, `0x14` 75, `0x19` 2. No host transmit. `0x14` appeared during the Bluetooth window. These counts are receive evidence only.

**0096 install 2026-12-26** No MCU command was transmitted during the card write. 0096 still listens on UART2 at 460800. `0x83`, `0x84`, `0x82`, `0x99`, `0x9B` and `0xA4` stay unsent.

**0096 playback and gain review 2026-12-26** No new MCU command evidence. Headphone volume 59 is a codec register write in `audio.drv`, not an MCU command. 0096 still listens on UART2 at 460800 and does not transmit. `0x83`, `0x84`, `0x82`, `0x99`, `0x9B` and `0xA4` stay unsent.

## Direct V7.33 extended reports, independently verified 2026-12-26

`linux-zcd/tools/audio/audit_v733_extended.py` and an independent ARM disassembly of the direct UART_COM V7.33 code were run against the immutable SPI backup. Addresses below are code-section offsets. UART state base `0xE2805F18`. Receive thread loads `r5` from that literal at `0x1010` and sets `r4 = r5+512` at `0x1024`. These are factory host-driver paths. None of these nine reports appeared in the 0095 capture. No transmit path was added to Linux.

| RX | Handler | Recovered behavior |
|---|---|---|
| 30, 31, 32 | 1AE4, 1B28, 12E4 | Nonzero length gates a 200-byte clear and copy at `+0x50`, `+0x118`, `+0x1E0`. Copy starts at the count byte and is capped at 200. Notifications `0x02000008` through `0x0200000A`. Data meaning unresolved. |
| 33, 34 | 1B6C, 1B98 | Big-endian words at `+0x4C`, `+0x4E`. Notifications `0x0200000B` and `0x0200000C`. Units unresolved. |
| 40 | 1344 | Four big-endian words at `+0x2AA` through `+0x2B0`. Event `0x40` goes to the callback path at `0x1A28`. KEY_IC `0x1248` compares `0x1A`, `0x1258` branches to `0x1320`, misses `0x1B` and `0x1C`, and exits at `0x1604`. No key action identified. |
| 41 | 1BC4 | Four words at `+0x2B2` through `+0x2B8`. `bic #65536` does not change a 16-bit store. Factory string `kadc_max` at `0x1E00`. Call at `0x1C24` reaches `0x2260`, which prepares host `0xA9` from those words. Likely key ADC calibration. Electrical meaning unconfirmed. |
| 42 | 1C2C | Prefix at `+0x2BF` and 30 triples at `+0x2C0`, `+0x2DE`, `+0x2FC` with raw, modulo 24 and modulo 60 values. Host `0xAA` at `0x2758` copies 91 bytes. Possible time-related table. Pairing unconfirmed. |
| 50 | 13A0 | Big-endian word at `+0x2BC` and payload byte 2 bit 0 into `+0x2BE` bit 0. RX `0x13` loads payload byte 1 at `0x1520` and maps bit 7 to `+0x2BE` bit 1 at `0x156C`–`0x157C`. Host `0xD0` at `0x2500` stores the request at `+0x2BA` and clears `+0x2BC` and bit 0. Candidate request/status pair only. Host `0xD2` at `0x25B8` takes two bytes without that reset. |

Host `0x81`: dispatch at `0xE4` and `0x140` reaches `0x2318`, reduces the value modulo 9, and calls the writer at `0x2394`. The earlier no-send label does not describe direct V7.33. A recovered writer path does not prove transmission or hardware safety. Do not send `0x81`, `0xA9`, `0xAA`, `0xD0` or `0xD2`.

No PE2, amp or mute string was found in V7.33. Notification IDs `0x02000008`–`0x0200000C` appear as UART_COM literals. Extracted-tree byte hits in audio codecs and fonts look coincidental. No consumer outside UART_COM was established. No direct amplifier or PE2 control was found in the nine handlers.

Current priority: understand MCU V129.49 without writing it, and without claiming a backup that does not exist.

Checked against the MP5 backup and saved UART logs on 2026-12-21 night ET, then restated here on 2026-12-22. A 2026-12-23 offline scan after the 0089 install still found no `uart_com.drv` plugin path. No UART bytes were transmitted. The 9:45 PM ET 0087 return kept listen-only UART. The 0087 boot wrote no new UART capture because the menu finished before the MCU test. The 8:11 PM ET 0087 install keeps listen-only UART. Linux `ttyS1` is UART0 and `ttyS2` is UART2 from the 0086 DTB aliases and dmesg. The 0087 Bluetooth session will capture those ports with timestamps and serial error counters. No UART bytes were transmitted during the install. Offline decode continued at 1:25 AM ET. As of Abe's 5:53 PM ET priorities update, MCU work stayed listen-only. MCU `0x83`/`0x84` remain unsent. Factory Bluetooth command table: `f1c200s-linux-zcd/docs/zcd7106-bluetooth-command-table.md`. Do not transmit unverified Bluetooth commands. 0086 skipped UART capture, so the 0086 UART files are empty. 0085 skipped UART capture, so the 0085 UART files are empty. 0084 skipped UART capture, so the 0084 UART files are empty. Saved 0083 UART2 remains 2792 bytes. Offline readback and direct PC debugging research continue from the saved captures. Direct PC-to-radio remains blocked by front USB-A. The 0083 boot wrote a new listen-only UART2 capture: 2792 bytes, 0 `55 AA`, 0 `e3 66`. Frames begin `e3 24`. UART0 remains two zero bytes. 0083 did not send MCU bytes. The 0082 boot wrote a listen-only UART2 capture: 1063 bytes, 0 `55 AA`, 234 `e3 66`. UART0 remains two zero bytes. 0082 did not send MCU bytes. The 0081R1 boot wrote a new listen-only UART2 capture: 1811 bytes, 0 `55 AA`, 390 `e3 66`, 389 aligned 4-byte frames, 44 unique. Top frames `e366a6fc` n=51, `e36626fd` n=48, `e36606fc` n=35. Timestamp median interval 0.28 s. Original 0081 UART2 remains 7956 bytes, 0 `55 AA`, 819 `e3 66`. UART0 remains two zero bytes. Baud windows at 9600 through 115200 captured short `e3 66` fragments and do not prove those other rates. FAT `zcd-mcu-parse` is still present, hash `3EE7E55F26443839A22514043EFC9E42168C22985595582DEC72CD59E7BCA914`. Factory `desktop.mod` still opens `b:\USER\UART_COM` for Bluetooth, `b:\USER\FM` for FM, and `b:\USER\AUX` for the external audio processor. Motherboard extraction stays postponed. No MCU bytes from this radio have been extracted. Software extraction has not been established. It has not been conclusively proven impossible. This session did not write MCU firmware and did not send UART bytes.

## Two different jobs

**Communication with the MCU** is UART traffic between the Allwinner and the secondary processor. Factory software does this. Linux has listened. 0095 captured factory `55 AA` frames on UART2 at 460800. That port and baud are now the verified receive configuration. UART2 at 115200 still shows 0 `55 AA`. UART0 stayed silent.

**Reading the MCU firmware** means extracting the bytes stored in that processor. That has not happened. No file on disk is an MCU V129.49 dump. The factory update handler is a UART file server. That fact does not close every other read-only path.

Do not treat a UART capture, a version string on the Product Info screen, or a BFU filename as an MCU backup.

## What exists

| Item | State |
|---|---|
| MP5 SPI backup | Exists. SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` |
| Extracted MP5 apps and drivers | Exist under `wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/` |
| Archived UART_COM | `uart_com.rar` member, 18408-byte ELF, version `V5.17`. Direct MINFS driver is V7.33, decoded 18068 bytes. See `linux-zcd/docs/UART_COM_VARIANTS.md`. |
| Disassembly | `f1c200s-linux-zcd/output/mcu-re/uart_com.elf.dis` |
| Unpacked `key_ic.drv` | Coordinator store `internal/key_ic-unpack/key_ic.sec0.dec` and `key_ic.sec1.dec`. Packed source was `f1c200s-linux-zcd/output/mcu-re/ramdisk/drv/key_ic.drv`. |
| MCU firmware dump | Does not exist |
| `hsn_6905.bfu` from this radio | Does not exist |
| JieLi recovery loader inside the MP5 image | Not found |

## Processor identity

Confirmed:

- Product Info names MCU `V129.49`.
- Platform string is `ZCD7106-6925C-V2.0`.
- Bluetooth company id `0x05D6` is JieLi. That is a Bluetooth SIG company id, not USB VID `05D6`.
- CAR-KIT serial instance used `VID&000105D6_PID&000A`.

Hypothesis, not confirmed on this motherboard:

- Secondary chip JieLi AC6925C / BR21, public flash 4 Mbit / 512 KB, markings ending `-25C4`.
- Filename `hsn_6905.bfu` and commented strings `ZCD-7089-6905C` / `ZCD-7106-6925C` do not identify the chip.
- A related listing named FM&BT `AC22BPOC840-25C4` on `ZCD7106-C200S-MAIN-V2.2`. That is a different unit.

A motherboard photograph is still required before AC6925C is treated as this radio's chip.

## Factory UART pins

`sys_config` GPIO ports are 1-based: 1=PA, 5=PE, 6=PF.

| Key | Pins | Datasheet |
|---|---|---|
| `uart_para0` | PE0 RX, PE1 TX, mux 5 | UART0 |
| `uart_para2` | PE7 TX, PE8 RX, mux 3 | UART2 |
| debug | PF4 mux 3 | UART0 TX alternate |
| `twi0` | PD12 SCL, PD0 SDA, mux 3 | TWI0 |

A 0-based decode that produced `PF7`/`PF8` is wrong. F1C200S port F ends at PF5.

Linux names: `ttyS1` = UART0, `ttyS2` = UART2. Listen-only captures used 115200. Factory `uart_com` stores 115200 when the baud argument is 0, literal `0xE2800E20`.

Which UART index the factory `UART_COM` plugin passes was not recovered as a constant. Userspace callers in `app_root`, `init`, `desktop.mod`, and `key_ic` open `b:\USER\UART_COM` with name and mode only. They do not pass a UART index or baud. `uart_com` `MOpen` at `0xE2800ECC` stores the module id. Plugin arguments arrive at `MIoctrl` `0xE2800F24`: `r2` is port, `r3` is baud. Port 0 opens `b:\BUS\UART0`, 1 opens `UART1`, 2 opens `UART2`. Baud 0 stores 115200, literal `0xE2800E20`. Unicorn plugin runs recorded those opens, `DevReg` of `USER` `UART_COM` with `pOpenArg=0`, and baud ioctl 115200 or 460800. `MInit` at `0xE2800E94` zeros driver state and does not hardcode the port. Setup at `0xE2800D18` programs baud and starts the receive thread. That setup path does not send a `55 AA` handshake. Factory `uart.drv` plugin registers `BUS` `UART0`, `UART1`, and `UART2` together. Device open then checks `uart_used`. `sys_config` value base `0x607C` gives `uart_para0` used=1, port 0, type 2 at `0x9D6C`, and `uart_para2` used=1, port 2, type 2 at `0x9DA8`. There is no `uart_para1`. `uart.drv` type 2 writes `MCR=0`, `FCR=0x47`, `IER=5`. The `startx` plugin caller remains UNKNOWN. `app_root` `0x9F4` opens `UART_COM` with mode `r+` and uses ioctl 16, which builds host `0xA8`. Receive `0x12` can send host `0x0F`. `init` `0x8CAC` points at the GET_SYS_STATE error text, not a recovered open. Linux UART2 had traffic. Linux UART0 stayed almost silent. That is consistent with MCU traffic on UART2. It is not a recovered plugin constant. Saved Linux UART2 frames remain `e3 66` four-byte units, except 0083 which used `e3 24`. Those frames are not the factory `55 AA` protocol. Their meaning stays UNKNOWN. The 0081 trailer is usually `f8`–`ff`. The median pair interval is about 0.30 to 0.34 s. Saved captures contain almost no `0x55` or `0xAA` bytes.

## Normal MCU protocol

Taken from `uart_com.drv` send and receive code. These bytes were not sent from Linux.

Frame:

`55 AA | length | command | payload | checksum`

- Receiver waits for `55`, then `AA`.
- `length` is the payload length.
- Frame ends after `length + 3` bytes following the header.
- Checksum is the two's complement of the sum of bytes from `length` through the payload. Header `55 AA` is not in that sum.

Archived V5.17 MCU-to-host commands: `0x0F` through `0x1F`. Jump table at `0xE28005CC`. Direct V7.33 also has receive branches for `0x30`–`0x34`, `0x40`–`0x42` and `0x50`. Most still have no factory string name.

| Receive | Handler | What the code does |
|---|---|---|
| `0x0F` | `0xE2800C38` | Keyed 6-byte check against stored state |
| `0x10`, `0x11` | `0xE2800610`, `0xE2800634` | Copy 7 bytes and post an event |
| `0x12` | V5.17 `0xE2800658`; V7.33 `0x1484` | Store RTC clock bytes. Can send host `0x0F`. V5.17 retry comparison 5; V7.33 comparison 20. |
| `0x13` | `0xE28006E8` | Copy key byte and status bits. Post event type `0x1A`. Key `1` is remapped to `0x80` |
| `0x14` | V5.17 `0xE280082C`; V7.33 `0x1608` | V7.33 logs BT state and call state. The `0x94` branch requires previous BT state below 3 and new state at least 3. Legacy source/mode names are historical. |
| `0x15` | `0xE280089C` | Copy up to 30 bytes into a status buffer |
| `0x16`, `0x17` | `0xE280095C`, `0xE2800A14` | Copy a counted payload, then notify |
| `0x18`, `0x1A` | `0xE2800CF0` | Ignore |
| `0x19` | `0xE2800AD8` | Copy up to 30 payload bytes into a second 30-byte buffer |
| `0x1B` | V5.17 `0xE2800774` | Copy 7 bytes. Values 4 and `0x1F` set a flag. Direct V7.33 forwards the first two payload bytes through KEY_IC ioctl 19 as the raw `mcu_ver` word. |
| `0x1C` | `0xE2800B34` | Copy 12 bytes and notify |
| `0x1D` | `0xE2800B68` | Copy 6 bytes. Ioctl 14 later returns 6 bytes |
| `0x1E` | `0xE2800B9C` | Copy up to 20 bytes into a status buffer |
| `0x1F` | `0xE2800BEC` | Print six payload bytes. Driver string `CMD_BT_MAC_ADDR` |

Host-to-MCU commands built by the driver include `0x80`, `0x81`, `0x8D`, `0x95`, `0x9B`, `0x9D`, `0x9F`, and `0xA8`. Generic ioctl 2 sends `55 AA 01 | cmd | payload | checksum` for other command bytes. One builder sends `55 AA 08 80` plus payload and checksum. Archived V5.17 ioctl 2 command `0x81` returns without a send. Direct V7.33 dispatch reaches `0x2318`, reduces the value modulo 9, and calls the writer at `0x2394`. A recovered writer path does not prove transmission or hardware safety. Do not send `0x81`.

Userspace:

- Factory app opens `b:\USER\UART_COM`.
- `key_ic` also opens `b:\USER\UART_COM`. Front-panel keys can arrive on the MCU UART even when SoC pins stay still.
- `app_root` helper `0x9F4` opens `UART_COM` and uses ioctl 16 with subcommands 4, 3, and 48.
- `app_root` `mcu_ver` opens `UART_COM` and uses ioctl `0x13`.
- `UART_COM_CMD_GET_SYS_STATE_P` is printed after callback `+0x704` on global `0xE1F00000`. Both `app_root` `0xB9EC` and `init` `0x8C84` use that callback. `init` stores a word on success. No `STR [Rn,#0x704]` was found in the extracted apps and modules. The function that fills `+0x704` is still unnamed. The ioctl number inside the callback is still unnamed.
- `init` also uses ioctl 4 when a compared value equals 100. Ioctl 4 copies 4 status bytes. That path is separate from GET_SYS_STATE.
- `desktop.mod` `dsk_volume.c` helper `0xD00C` uses ioctl 2. Argument 0 sends host `0x83`. The later path sends host `0x84`. Both use payload 0. A later volume helper opens `UART_COM` and uses ioctl 14, which copies 6 bytes.
- `desktop.mod` `dsk_bluetooth.c` opens `b:\USER\UART_COM`. Open failure prints `open bt file handle failed!`. Ioctl 9 at `0x87AC` returns the mode byte written by receive `0x14`. Ioctl 10 at `0x8828` copies the 30-byte buffer filled by receive `0x15`. Ioctl 11 at `0x88A4` uses the second 30-byte buffer filled by receive `0x19`. It also sends host `0x85`, `0x86`, `0x87`, `0x88`, `0x8A`, `0x8B`, `0x8C`, `0x8D`, `0x8F`, `0x90`, `0x91`, `0x92`, `0x93`, and `0x95`. Host `0x95` sends the Bluetooth name. Host `0x8C` sends one keypad character. Other Bluetooth meanings stay UNKNOWN. Do not transmit them.
- Earlier notes said ioctl 8 and 9 read `+0x278` and `+0x27c`. Those offsets came from reading literal-pool words as instructions. Ioctl 8 returns the source byte at `0xE2802F9E`. Ioctl 9 returns the mode byte at `0xE2802F9F`.
- `key_ic` opens the same `UART_COM` path and prints `open bt file` on failure. Factory firmware treats that handle as the Bluetooth/MCU link.
- Strings include `UART_COM_CMD_GET_SYS_STATE_P failed`, `app root mcu_ver=0x%x`, and `CMD_BT_MAC_ADDR`.

## Keys, reverse, mute, FM, and wheel

These names come from extracted firmware. None of these host bytes were sent.

**Keys.** Receive `0x13` is the MCU key report. Harness A3 KEY label text is KEY. Its function stays unverified until the wiring is confirmed. It is a separate name from that MCU key report. `key_ic` stores event type `0x1A` as the current MCU key. `key_ic` ioctl 20 matches nine GUI ids `0x215`, `0x224`, `0x216`, `0x20D`, `0x26D`, `0x20C`, `0x218`, `0x217`, `0x223` and sends host `0x9D` with payload high byte, low byte, and table index 0–8. `key_ic` also reads `key_ic_para` knob pins and prints `set PE0 as input`. PE0 is UART0 RX in the factory script. That GPIO use is not confirmed on this board.

**Reverse.** `desktop.mod` reads script name `reverse_det` beside `key_ic_para`. `epos.img.dec` has `back_io`. `app_root` has `Parking_det`. No named MCU reverse UART command was found.

**Mute.** Desktop helper `0xD8FC` stores a Boolean audio request, sends `0x83` payload 0 when the request is 0, the selected stored volume is 0, or the inhibit flag is active, and otherwise sends `0x84` payload 0. Cached enable does not prove physical unmute. Send helper `0xD00C` opens `b:\USER\UART_COM` and uses ioctl 2. Computed frames, not sent: `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`. `0x83` is factory mute or zero volume. `0x84` is factory unmute or nonzero volume. Cabin behavior is not established. Do not transmit either command until Abe approves the exact test. `SelMuteflag=1` is a UI config key. `audio.drv` `paNotMuteBit` is the SoC codec. `init.c` loads `\drv\audio.drv`, opens `b:\AUDIO\CTRL`, and uses ioctl `0x2D` `CLOSE_DEV` with argument 1. `dsk_audio_if.c` ioctl `0x29` is `CHANGE_IF` and ioctl `0x5C` is `GET_INTERFACE`. Ioctl 6 in that file opens HDMI, not audio CTRL. `dsk_volume.c` sets play volume with PLAY ioctl `0x19`. `sys_config` `mute_para` has count 0. IIS pins PD7–PD11 mux 3 conflict with LCD mux 2. Factory `MInit` selects codec interface 1. No cabin-amplifier MCU command was named. 0082 cabin sound FAIL does not by itself prove an MCU mute, because `0x84` was not sent and the factory analog path also differs.

**FM.** `fm.drv` opens `b:\BUS\TWI0` and has no `UART_COM` string. Candidate slave address `0x10` is at file offset `0x37C`. 0071 I2C scan saw `0x10`. The tuner chip is unphotographed.

**Wheel.** `app_root` `setting\setting_steer.c` opens `b:\INPUT\KEY_IC` and sends `kpad`. No separate MCU wheel command was found.

## UART2 captures

Listen-only Linux captures do not contain factory `55 AA` frames.

| Capture | Bytes | `55 AA` | Notes |
|---|---|---|---|
| 0073 raw | 634 | 0 | starts with `e3`/`e2` family |
| 0074 raw | 1611 | 0 | |
| 0075 raw | 1234 | 0 | mostly `e3` |
| 0079 timestamped | 4916 raw-equivalent; log 26197 timestamped bytes | 0 | mostly `e3 66 a6` and `e3 66 26` |
| 0080 raw | 3531 | 0 | mostly `e3 66` |
| 0081 raw | 7956 | 0 | 819 occurrences of `e3 66`. SHA-256 `1891DBABDFD6802F1061519FA69E003BBE746F69823A74349EA816BC551D5701` |

Paths:

- `f1c200s-linux-zcd/output/card-read/extract-0075/`
- `extract-0079/`, `extract-0080/`, `extract-0081/`
- `wt-gh-linux-da59/7023B-AndroidAuto/linux-zcd/logs/0073/uart2-115200.bin` and `0074/`

The `e3 66` frames appear in idle windows and in button, knob, wheel, and reverse windows. They are not decoded to a button id. Rare other frames also appear in idle, so they are not tied to one press.

Offline decode on 2026-12-22 12:31 AM ET: invert, bit-reverse, nibble swap, XOR `0x55`, and XOR `0xAA` do not recover `55 AA`. `uart_com` and `key_ic` contain no `e3 66` literal. On 0081 the mode byte stays `06` / `86` through the button and knob windows, then switches to `26` / `A6` at 323.48 s during the tone window. Later wheel and reverse windows keep that later mode. The switch is not a press report.

UART0 captures were empty or two zero bytes `00 00`. Saved UART2 captures also contain zero `AA 55` headers. Public JieLi UART uboot uses `AA 55`. That header was not present in the listen-only logs.

Listen-only parser: `f1c200s-linux-zcd/tools/mcu/zcd-mcu-parse`. Older classifier: `f1c200s-linux-zcd/tools/uart-listen-decode.py`.

Possible reason the factory header is missing: the MCU may send `55 AA` only after factory software opens the port and talks to it. That is not proven. It is why a listen-only capture can miss the protocol. Sending a factory poll still needs Abe's approval of the exact bytes.

Public MCU formats from other head units, such as `88 55` or `f2`, are not this radio's protocol.

## Factory MCU update handler

FW Update MCU does not dump the secondary processor.

Menu path in `app_root.axf.sec0.dec`, loaded at vaddr 0:

| Address | Role |
|---|---|
| `0x5580` | FW Update confirm. Disk-presence helper `0x3B8C`. |
| `0x5590` | Zero selects MP5. Nonzero selects MCU. |
| `0x559C` | MP5 opens `f:\ePDKv100.img`. |
| `0x5604` | MCU opens `f:\hsn_6905.bfu`. |
| `0x5630` | `blx` through `[global+0xC8]`. |
| `0x97010` | Stores callback id `0x224` at `[obj+0xC8]`. |

The menu proves the BFU file can be opened, then jumps to the callback. The runtime callee of id `0x224` was not resolved to a named file function.

`uart_com` update path:

| Address | Role |
|---|---|
| `0xE2801938` | Ioctl switch, commands 0–16 |
| `0xE28019B8` | Ioctl 2 |
| `0xE2801A14` | Command `0x9F` starts update |
| `0xE28016C8` | Sends 12-byte `UART_UPDATA!` |
| `0xE2800268` | Update receive state machine |
| `0xE2800364` | Parses 12-byte `READ` |
| `0xE2801710` | Seeks `f:\hsn_6905.bfu`, sends payload plus 4-byte sum |

ASCII tokens: `UART_UPDATA!`, `RECEIVE_CMD!`, `READ`, `UPDATA_SUCC!`, `UPDATA_FAIL!`.

`READ` format: address bytes 4..7 big-endian, length bytes 8..11 big-endian. Address cap `0x62000`. Address `>= 0x62000` prints `read_addr error!!!!!!` and still sends. Chunk checksum is a 32-bit sum of payload bytes, little-endian, first 4 bytes of the reply.

**`READ` is the MCU asking the Allwinner to read the BFU file. It is not a flash dump.** The post-install boot captured no new UART bytes, so it adds no `READ` traffic and no other readback command.

The userspace instruction that passes ioctl 2 command `0x9F` is `init` `0xA4C8` through desktop slot `0x620`. V7.33 ioctl 2 compares `0x9F` at `0x110` and calls `0x2A18`, which loads `UART_UPDATA!`. MCU behavior on this radio remains unverified. Update mode stays closed.

Gap: no `.bfu` file is inside the SPI backup. `uart_com` does not check a BFU magic.

## I2C identification, not a flash read

`usb_host0.drv` at file offset `0xD910` writes command `0xAA`, uses slave address `0x58` at `0xD940`, reads 6 bytes, and compares them with ASCII `H S N P L K` at `0xDA88` through `0xDAB4`. Failure prints `check pin code failed` or `check hsn mcu failed`. This is identification. It is not USB access to MCU flash.

## Can the Allwinner reach the MCU bootloader?

UART: yes, for the factory MCU link. The Allwinner can speak the normal `55 AA` protocol and the ASCII update protocol. That is communication. It is not a flash read.

USB: no code was found that enumerates a JieLi USB bootloader. Front USB-A is the Allwinner host port. It stays unplugged. Front USB-A VBUS is unmeasured.

I2C: `HSNPLK` check only.

No other interface in this backup exposes MCU flash readback.

## JieLi AC6925C / BR21 research

Public BR21 facts, not measured on this radio:

- USB download mode is the JieLi chip's own USB bootloader, entered by USB_KEY `0x16EF` on that chip's USB lines, or by ISP.
- USB IDs: `E2B5:6911` UBOOT 1.00; `E3B5:2305` UBOOT 2.00.
- `jl-uboot-tool` `read` can dump flash after that USB bootloader is entered.
- Documented flash-read opcodes `0xFD01` / `0xFD05`. Those commands were not run.
- Public BFU magic `JL_UDFIR`. Not verified against a file from this radio.

The Allwinner update path is not `jl-uboot-tool`. Front USB-A is not shown to be the JieLi USB download port.

Sources:

- https://kagaimiq.github.io/jielie/chips/br21/
- https://kagaimiq.github.io/jielie/chips/chip-marks.html
- https://github.com/kagaimiq/jl-uboot-tool
- https://github.com/kagaimiq/jl-misctools

## Existing extraction tools

On this PC:

- SPI backup and extracted MP5 tree
- `uart_com` unpack and disassembly under `f1c200s-linux-zcd/output/mcu-re/`
- Listen-only UART logs from the SD diagnostics

Not used, and not approved:

- `jl-uboot-tool` flash read
- Forum or AI-named MCU files such as `S32K144_UPDATE_V129.49_220227.bin`
- FW Update MCU
- Chip-off or clip programming

## Potential read-only MCU backup methods

None of these has been done. None is approved. Software extraction has not been established. It has not been proven impossible.

1. Continue offline decode of factory `uart_com`. Unnamed host commands and receive handlers remain. A later technically verified read command, if one exists, would still need Abe to name the exact bytes.
2. Photograph this motherboard when it can be opened for another approved reason. Identify the secondary chip marking, package, and pads. As of 2:05 AM ET that photograph is still unavailable and is not a prerequisite for software work. Hardware extraction investigation starts only after that chip is confirmed.
3. If the chip is a JieLi BR21-class part and its USB pins are identified, a later approved session could consider that chip's own USB download mode. That is not the front USB-A port. Public `jl-uboot-tool` can read BR21 flash only after that chip's UBOOT mode. That path is unverified on this radio.
4. I2C currently shows a 6-byte `HSNPLK` identification read. A wider I2C map is unread.
5. A flash programmer clip or chip-off read, only after Abe approves that hardware session and the pads are identified.
6. Relevant third-party firmware may be downloaded for offline analysis only. Never install it. A nearby 7018B MP5 dump is a different unit and was not downloaded. No matching V129.49 dump from this radio was found.

An SD extraction utility was not prepared. The factory update path does not dump MCU flash.

## Outstanding blockers

- No MCU dump exists.
- Factory update protocol is a UART file server.
- Linux UART2 captures have no `55 AA` frames.
- `e3 66` frames are not factory `55 AA` under the tested transforms, and they are not button ids.
- UART index used by factory `UART_COM` plugin is unrecovered as a constant. Userspace does not pass it. `0xE2800F24` is `MIoctrl`, not `MOpen`. A 2026-12-23 read of `orange.mod`, `update.mod`, `init`, `app_root`, `desktop.mod`, `epos.img`, `startup.esh`, and packed `key_ic.drv` still found no `uart_com.drv` plugin path.
- Userspace `0x9F` caller is unnamed.
- GET_SYS_STATE ioctl number is unnamed. The callback slot `+0x704` is named. The filler of that slot is unnamed.
- Cabin-amplifier MCU command is unnamed. Desktop `0xD8FC` sends `0x83`/`0x84`. Behavior is not established. Do not transmit those frames.
- Harness A5 is labeled Power Antenna/amplifier Turn On. Amplifier activation stays an open investigation. MCU drive of A5 stays UNKNOWN. MCU firmware is unread. Do not drive A5 or any unknown pin.
- Harness A3 KEY function stays unverified until its wiring is confirmed.
- 2026-12-25 offline scan found no `antenna`, `amplifier`, `amp_en`, `pa_ctrl`, or `pa_gpio` string in the extracted factory firmware. `app_root` `standby` strings are `app_standby.c`. `epos` standby strings are the SoC `standby.bin` / `HID\POWER` path, with wakeup sources KEY, USB, EXT_POWER, IR. Desktop `mov #0x83` and `mov #0x84` remain only at `0xD914` and `0xD974`. Those frames stay unsent.
- 2026-12-25 plugin-caller scan: unpacked `uart_com.drv` names `b:\BUS\UART0`, `UART1`, and `UART2`. SPI still names `uart_com.drv`, `uart.drv`, `startx`, and `key_ic.drv`. No extracted caller named the plugin path. 0093 UART2 recorded about 58 percent framing errors. Search and pause stamps later showed 4-byte reads about every 0.301 s. A simplified baud-mismatch resampler did not turn factory `55 AA` into `e3 24`. `epos` and `init` driver tables do not name `uart_com.drv`. See `UART_INVESTIGATION.md`.
- 0081 audio is inconclusive. Do not treat it as an amplifier or MCU failure.
- Factory playback is the SoC codec. IIS on PD7–PD11 conflicts with LCD mux 2.
- Chip identity needs a board photo. No motherboard photograph is on file as of 1:32 AM ET.
- Front USB-A cannot be used as a PC link.
- Listen-only rule still forbids sending MCU bytes.
- Software extraction is still open.
- Factory Bluetooth is `UART_COM`, not HCI. The chip that runs CAR-KIT is still unidentified. Host `0x95` sends the Bluetooth name. Host `0x8C` sends one keypad character. Other Bluetooth host commands have recovered payloads and unrecovered meanings. Do not transmit them.

## Left untouched

Disk 0, the SPI chip, `spi-original.bin`, MCU V129.49, UART transmit, and the front USB-A port. The 0093 return read was read-only. SPI and MCU were not written. Listen-only UART stayed in force. 0093 Bluetooth UART2 captures remain 0 `55 AA` and use the `e3 24` family: connect 706 bytes, play 253, search 279, pause 199, disconnect 202. MCU test was not started on that boot. Desktop mute helper `0xD8FC` sends host `0x83` or `0x84`. Those frames stay unsent. Factory Bluetooth audio uses AuxDevice source `0x50`. Bluetooth volume UART command remains unrecovered.

Longer notes: `internal/zcd7106-mcu-update-handler.md`, `internal/zcd7106-mp5-mcu-path.md`, `internal/zcd7106-ac6925c-review.md`, `internal/zcd7106-mcu-offline-decode.md`, `internal/zcd7106-passive-capture-plan.md`, `internal/zcd7106-corrected-audio-diag.md`, `internal/zcd7106-factory-audio-architecture.md`, `internal/zcd7106-bench-session-hold.md`.

## 2026-12-25 independent MCU replay

Rechecked uart_com.drv SHA-256 41130DFD8A4CB8B485D21608C72C8F3EC4175B392564C47366C11994988FA79B. ELF EXEC_MOD begins at file offset 0x34. At 0xE280082C the source comparison branches to the independent mode check at 0xE280087C when unchanged. Thus a mode-only change does not enter the source-3 send branch. Offline b4dd0db records initial, repeat, source, mode and combined changes without generating responses. No 0x14 in the final 0095 capture. Source values do not establish cabin mute or pairing.

## 2026-12-26 repaired 0096 integration

The repaired MCU service is in the rebuilt 0096 package. Transmit remains gated. `0x83`, `0x84`, and `0x0F` stay unsent. Hardware verification of those commands is still pending.

## 2026-12-26 offline audio and MCU findings

Correction to earlier numeric volume labels. Desktop 0x628 requests a Boolean audio state (43 zero and 30 one calls verified). 0xD8FC selects 0x83 on request zero, selected volume zero or active inhibit. Otherwise it selects 0x84. The cached request does not confirm transmission or physical mute. Separate slot 0x604 sets numeric AuxDevice volume. Branch interpreter matched 136 cases with external calls stubbed. No MCU behavior or A5 connection confirmed.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.

Correction to the earlier immediate search. Factory init contains an immediate 0x9F through desktop slot 0x620. The precise UI path remains unverified. Update mode stays closed.

## 2026-12-26 independent Codex 9579c6f review

Codex commits `47c3244` and `9579c6f` were reviewed against the extracted factory firmware, SPI backup, Linux source and saved hardware logs. Factory `display.drv` direct GPIO calls use PE12 and PD1–PD11 / PD13–PD19. No recovered direct call uses PE2. Factory config names PA4 as `lcd_bl`, PE12 as `lcd_pwm`, PE4 as `led_b` and PE11 as reverse detection. PE2 remains a factory GPIO output in the startup, standby, restore and shutdown sequences. Calling it a power-state output overstates the evidence. Desktop slots `0x40`, `0x50` and `0x54` open `b:\DISP\DISPLAY`. PE2 transitions occur before the conditional LCD branches. Cached source `0x43` is software state, not electrical routing. Selected logs still show 12 `PE_CFG0` mux-7 records and 229 `PE_DAT` bit-2-clear records. Those records are not voltage measurements. PE2 load, amplifier enable and A5 ownership remain hypotheses. MCU control of A5 remains unresolved.

The previous 0096 during-playback snapshot raced asynchronous player startup. The current offline package waits for a bounded ALSA PCM readiness check, requires `RUNNING` and an advancing hardware pointer before classifying playback as active, and takes a later sustained snapshot. Requested software state, actual PCM playback, electrical output and human-confirmed cabin sound stay separately classified. Gain was not raised. PE2 stays observe-only.

Current offline 0096 hashes: initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes), boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes); interim initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes), boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes). Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md` and `linux-zcd/docs/PE2_DISPLAY_EVIDENCE.md`.

| Command | Nearby factory software | Confidence | Hardware effect |
|---|---|---|---|
| `0x82` | init startup after PE2 high, slot `0x620` | high as a host request beside startup | unverified, unsent |
| `0x83` / `0x84` | desktop `0xD8FC` mute decisions, slot `0x628` | high as Boolean mute/unmute requests | unverified, unsent |
| `0x98` | init shutdown after PE2 low and `0x9A` | high as a host request beside shutdown | unverified, unsent |
| `0x99` | app_root restore before PE2 high, skipped when cached source is `0x43` | high as a host request beside restore | unverified, unsent |
| `0x9A` | app_root standby after PE2 low, and init shutdown after PE2 low | high as a host request beside standby/shutdown | unverified, unsent |
| `0x0F` | receive `0x12` handler candidate | medium as a startup acknowledgment candidate | unverified, unsent |

A wrapper return does not prove UART delivery. Cached source values do not prove electrical audio routing or physical amplifier state. MCU independent control of harness A5 remains unresolved because MCU firmware is not available.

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
