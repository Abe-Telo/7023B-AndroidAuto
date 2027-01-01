## 2027-01-01 0109 final offline package

No pin, chip or measurement changed. 0109 stages Wi-Fi from p2 on a private `/mnt/zcd-wifi` read-only `noload` mount. `/tmp` remains 4 MB. PE11 stays input-only. PE2 stays undriven. Front USB-A VBUS stays unmeasured. Linux cabin tone stays unconfirmed. The card still holds 0108. Do not write the card. Do not send Abe to the car.

## 2026-12-29 0107R1 final integration

`ZCD7106-20261229-0107R1` was rebuilt offline after independent verification of Codex `dfe6d37`. Initramfs `9818EAB7753EC617551CA7E147AFF2B93191D54A407FCA83ABA2E446A73D72EE` (5583490 bytes). Boot script `1C42C414A3BD0303DED94CCCDAAF6444E0DC4CBF08E7ED8D963E4BEAF2820E4F` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `240D25AF8978CB810A56BA4471AD2CD4F40ED9A314EFAB9F87E2548415154252` (802336 bytes). Packaged panel service `52DB24E7B0A3777E1E126DE7650B3905CE86A175010BA4315C3299D2576450AF` (674052 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous f30cd4e 0107R1 initramfs `C684204EEFC408665FE633D6CDF889F1405A7766DB9A3EBAB513E1C338184EC1` is preserved. Intermediate rebuild `4518D037FADE03536CA2A920403CDF61711E5FB01501260A34DE5E07EEFC460F` is preserved. 0107 initramfs `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` and 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` are preserved. SPI hashes unchanged. The SD card was not written for this rebuild. Last recorded boot magic remains `eGON.BT0`.

Codex `dfe6d37` is partially confirmed. KEY_IC profile-zero table `0xE0A03BC0` has 32 entries. PREVIOUS `0x03` and `0x13` both map to `0x215`. NEXT `0x04` and `0x14` both map to `0x216`. Payload types 0 and 1 both use the `panel_key` profile table. `0xE0A03940` is `panel_key` profile 1 and is unused because this radio has `panel_key=0`. MCU `press_ms` keeps payload types separate. MCU `0x1C` is unclassified evidence, not a key repeat. Saved 0105R2 stale ADC records do not classify. Learning stays for NEXT/PREVIOUS short and hold, knob push and hold, and MODE/HOME/POWER. ADC/GPIO stay observe-and-log only. Production gain stays DVOL 43, mixer 20, HPVOL 20. Touch cal stays `invert_x 1`.

Abe clarified that Linux-generated audio has never produced a recognizable sustained cabin tone. Historical hearing answers stay as evidence. Linux speaker audio is not classified as working. Bluetooth music, FM, telephone, volume rotation and speaker settings remain working production features and are not mandatory diagnostic questions.

Offline validation: `PANEL_TIMING_R1_OK`, `PANEL_TIMING_REPLAY_OK`, `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `PANEL_UI_TESTS passed=35 failed=0`, `PANEL_TESTS_OK`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=437 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `FOCUSED_GAIN_OK`, `GAIN_RECOVER_OK`. Unpacked 12991121 bytes, available RAM 26696 kB. Do not send Abe to the car until the card is verified ready. See `linux-zcd/docs/zcd7106-0107r1-offline.md` and `FEATURE_STATUS_0107.md`.

## 2026-12-29 0107 Factory Gain Comparison

`ZCD7106-20261228-0107` was rebuilt offline with Factory Gain Comparison after an independent review of Codex `07b5a89`. Initramfs `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes). Boot script `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `E4B8B86E1E37AB067D65FE010276D1B54C427BD02E0E4BF8E12B3760B7A8FFCD` (797820 bytes). Packaged panel service `326C417A8D47048FE52D05ED24CE42FBB5F15BE372F95F93FBA51A4EEDDC27EC` (673728 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107 hashes are superseded: initramfs `DD9BBD2A43FB012512F90B171A369116019E6D22D4592C6428C1EDDCC6CEB716` (5555150 bytes), boot script `A90D1FDB5E8E619244C4C7061E8F92D055C5EE5BFCCCEE51FEE14FD9D24831F9`. SPI hashes unchanged. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Factory PLAY cache discovery is substantially correct. Successful analog init writes HPVOL 59, then interface setup reads that hardware volume and replaces the cached PLAY level with 30. Default mapping sends PLAY 30 back to HPVOL 59. The ARM replay uses simulated memory and stubbed dependencies. It does not establish live factory registers. Linux production remains DAC mixer 20, raw DVOL 43, headphone 20. The suniv TLV model is nominal digital -49.88 dB, analog -43.00 dB, combined -92.88 dB against factory replay 0.00 / -4.00 / -4.00 dB. Difference 88.88 dB is a model, not cabin SPL. Saved 0105R2 samples remain preparation `OM_DACA=0xCC068614`, seven direct `0xCCE48414`, one mixer `0xFFE28214`, all `DAC_DPC=0x8002B000`. Production DTB still routes Headphone to HPCOM. Factory method 1 clears HPCOM and COMPTEN. The HPCOM comparison stayed offline and did not change the production DTB.

Settings, Diagnostics, Linux Audio, Factory Gain Comparison runs Bluetooth baseline, Linux reference, progressive digital DVOL 40 through 0 with HPVOL 20, progressive analog HPVOL 22 through 59 with DVOL 43, routing at reference gain, then confirmation. Raised digital and analog gain are never combined. Every step restores DVOL 43 and HPVOL 20. BLIP ONLY stays separate from HEARD. PCM completion is not cabin sound.

Offline validation: `INDEPENDENT_PLAY_CACHE_AUDIT_OK`, `GAIN_CACHE_REPLAY_OK`, `HPCOM_ROUTE_DIFF_OK`, `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=27 failed=0`, `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=75 failed=0`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=423 failed=0`, `PREDEPLOY_0103_OK`. Unpacked 12974679 bytes, available RAM 26696 kB. Do not install 0107 until Abe approves that write. Do not send Abe to the car. See `FEATURE_STATUS_0107.md`, `linux-zcd/docs/zcd7106-0107-offline.md` and `linux-zcd/docs/0107-factory-play-cache.md`.

## 2026-12-29 0107 panel, learning, and day/night

`ZCD7106-20261228-0107` was rebuilt offline with front-panel decode, production button handlers, button learning, optional factory SEL knob mode, headlight classification, automatic day/night, calibration, and diagnostics. Initramfs `DD9BBD2A43FB012512F90B171A369116019E6D22D4592C6428C1EDDCC6CEB716` (5555150 bytes). Boot script `A90D1FDB5E8E619244C4C7061E8F92D055C5EE5BFCCCEE51FEE14FD9D24831F9` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `BF69F8DB73ED33106CCFD612A911690018972C0F1A049039B161D8D9818972F7` (797820 bytes). Packaged panel service `326C417A8D47048FE52D05ED24CE42FBB5F15BE372F95F93FBA51A4EEDDC27EC` (673728 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107 hashes are superseded: initramfs `FF45E14B74845E9A75DA2DE626DECAD9E723672F16307879F06BDAFA5F6E5FE8` (5237286 bytes), boot script `679F46323D6214651A919FBA11124B0F5A8076EC8A0E34DBC3D6EA3C49B159B8`. SPI hashes unchanged. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Factory profile-zero KEY_IC table `0xE0A03BC0` has 32 entries. Payload types 0 and 1 both use that `panel_key=0` table. Table `0xE0A03940` is `panel_key` profile 1 and is unused on this radio. Payload byte 0 is table type. `0x10` is press and `0x11` is release. Hold time is press to release. PREVIOUS `0x03`/`0x13` map to `0x215`. NEXT `0x04`/`0x14` map to `0x216`. Upper indices stay unconfirmed until learned. MCU `0x1C` is unclassified evidence. Knob push is not defaulted to index `0x0B`. MODE/HOME/POWER stays unbound until learned. Saved 0103R2, 0104, 0105R2 and 0106 logs still contain no `0x10`/`0x11` events. The factory headlight classifier matches app_root `0xBAB8`. Saved LRADC 39 and 32 remain unconfirmed headlights because knob activity produced similar values. Automatic day/night stays off until calibration succeeds. High beam is not shown. PE2 stays undriven. PE11 stays input-only.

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

PE11 reverse: 0105R2 claimed PE11 as a pulled-up input. The reverse-input summary is `PE11 LOW IN REVERSE AND HIGH AGAIN IN PARK` with mux 0 and pull 1. PE11 was never driven. Electrical voltage remains unmeasured.

## 2026-12-28 0106 Bugbot follow-up

`ZCD7106-20261228-0106` was rebuilt offline after Bugbot review of PR 38 at `55b7c3f`. Initramfs `EB98D9D2ABF19352C0AC2469F92ECFF8572A20C7AE739BA3A120970F3842C912` (5218745 bytes). Boot script `3DEF37BD46B715068ABFE1F3B3A4EE24FAA004E05AD5904AE10FB45BF398B79F` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). Six Bugbot findings were already repaired in `55b7c3f`. This rebuild applies call volume on call pages, adopts tuner frequency after seek and scan, requires a one-shot Bluetooth confirm when MCU evidence is stale, and caches home artwork. Previous 0106 hashes are superseded: initramfs `0AF7057D2623F25481526A2677F0E07961065E2E245DE1D7F37CC890C5CDDFFB` (5217812 bytes), boot script `35E3EC4915F23C92605F4A45299F3A5238059C29529EE1FC11DCA662FE985F09`. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. SPI hashes unchanged. The SD card was not accessed. Offline validation: `UI_TESTS passed=74 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 0106 Codex review repairs

`ZCD7106-20261228-0106` was rebuilt offline after Codex review of PR 38. Initramfs `0AF7057D2623F25481526A2677F0E07961065E2E245DE1D7F37CC890C5CDDFFB` (5217812 bytes). Boot script `35E3EC4915F23C92605F4A45299F3A5238059C29529EE1FC11DCA662FE985F09` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). The rebuild opens FM and Bluetooth routes, restores speaker attenuation on unmute, transfers MCU ownership around diagnostics, restarts production input helpers, opens the telephone route on answer, keeps the knob watcher alive, follows call-state screens, and loads the camera wrapper before preview. Previous 0106 hashes are superseded: initramfs `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes), boot script `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB`. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. SPI hashes unchanged. The SD card was not accessed. Offline validation: `UI_TESTS passed=70 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 0106 Highlander production interface

`ZCD7106-20261228-0106` is prepared offline in `f1c200s-linux-zcd/output/0106`. Initramfs `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes). Boot script `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). Startup draws the factory Toyota splash, then the native 800x480 Highlander home screen. Settings, Diagnostics opens the packaged 0105R2 diagnostic and RETURN TO HOME. Missing UI or `/etc/zcd-ui-diag` falls back to diagnostics. The MCU service remains the exclusive UART2 owner. Latest physical return remains 0104. 0105R2 was installed and ejected at 8:17 PM ET; no newer radio return was present. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. The SD card was not accessed. Offline validation: `UI_TESTS passed=56 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 0105R2 CAMERA & STEERING diagnostic

`ZCD7106-20261228-0105R2` is prepared offline in `f1c200s-linux-zcd/output/0105r2`. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). Boot script `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It adds a CAMERA & STEERING menu to 0105R1 and keeps the existing 0105 work. The 0104, 0105 and 0105R1 outputs are unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R2. Offline validation passed: `PACKAGE_TESTS passed=415 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `AUDIT_0105R2_OK`.

PE11 is unclaimed in the 12 MHz device tree. The new tests share the `r_pe11` input-only setup with pull-up and restore the saved mux and pull on every exit. PE11 is never driven.

Do not stage update images, `config.bin`, `app_config.bin` or `setting.bin`. Do not write the card until a later write is approved. The Highlander production UI stays separate. See `linux-zcd/docs/zcd7106-0105r2-offline.md`.

## 2026-12-28 0105R1 Toyota splash and factory configuration audit

`ZCD7106-20261228-0105R1` is prepared offline in `f1c200s-linux-zcd/output/0105r1`. Initramfs `475BFF41F963717BA9CF971F69D04A62479940CECF6036C8C0E0F10B29D597E8` (4171632 bytes). Boot script `24E0BAF0EF5D8F1832751B5A9E974B70CE00858DEAABAE9C26C86463E1CEA3D9` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It keeps all 0105 diagnostic work and adds the Toyota startup splash; the 0105 output is unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R1. Offline validation passed: `PACKAGE_TESTS passed=351 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

PE10 is both `DIRECT_KNOB_RIGHT_IO` and `Parking_det`. No knob-push GPIO is configured. `csi0_para` and `tvout_para` are unreferenced and conflict with this board's pins.

0105R1 adds no MCU command and no hardware write. Do not write the card until a later write is approved. The unchanged 0104 tests should not be repeated. See `linux-zcd/docs/zcd7106-0105r1-offline.md`.

## 2026-12-28 0105 offline package

`ZCD7106-20261228-0105` is prepared offline in `f1c200s-linux-zcd/output/0105`. Initramfs `09D11BF7DEE116C8B02C1BFCDF496E264104E3120780B5824E6FAE3C1FFA26AF` (4119035 bytes). Boot script `053E083B683994117033F89EE369EF4D7AD2749DDD79DA331DA43C2E82DFF627` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). The inner filenames keep their 0103 names. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105. Offline validation passed: `PACKAGE_TESTS passed=348 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Other: `r_pe11` sets only PE11 as a pulled-up input and restores it. The camera renderer draws rows in cached memory. `v_lights` decodes the factory LRADC headlight state. `f_station` and `f_scan` add consented factory FM tuning and scanning with the new `zcd-fm-tuner`; the verified 106.7 helper is unchanged. The verified speaker mapping `0x80` front left, `0xA0` front right, `0xC0` rear left and `0xE0` rear right is packaged.

The gain comparison, PE11 and new FM tuner writes need review and approval before installation. No new MCU command is added. Do not write the card until a later write is approved. Do not repeat the unchanged 0103R2 or 0104 tests. See `linux-zcd/docs/zcd7106-0105-offline.md`.

## 2026-12-28 0104 return

The radio booted `ZCD7106-20261228-0104` once in the 2007 Toyota Highlander. Initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes). Read-only return: p2 unchanged `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`, p3 now `4CA64397DB937407AD54998A6364878B043E737B2D222FB74C6A3BB9F5503C2B`, boot magic `eGON.BT0`. FINISH saved the results.

Abe confirmed the speaker channels: `0x80` front left, `0xA0` front right, `0xC0` rear left, `0xE0` rear right. Speaker, volume, tone and EQ checks passed. Bluetooth reconnection, metadata and navigation audio passed. Incoming calls, reject `0x86`, answer `0x87`, two-way call audio on the Bluetooth route with `0x84`, transfer `0x93` and end `0x85` passed. FM was heard. The color camera worked and its embedded guidelines stayed fixed in the stationary steering test. No steering or reverse signal was found; PE11 stays in mux 7. The knob's rotation was recorded. Knob push and the panel buttons recorded no dedicated events. LRADC moved between 39 and 32 during the headlights test, which remains a candidate. All 102 MCU commands were within the approved set.

All ten Linux playback tests failed before reaching active playback. The likely cause is tinyalsa 2.0.0 resetting the ALSA application pointer on each 1024-frame write. This adds no new cabin sound evidence, and the 0103R2 Linux cabin tone FAIL stands. Do not repeat the unchanged 0104 package. Repair the player before another Linux playback test. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-return.md`.

## Vehicle

The head unit is installed in a 2007 Toyota Highlander, as recorded by Abe on 2026-12-28. The vehicle has no steering-wheel remote buttons. No steering-angle interface for this vehicle has been verified.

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
## 2026-12-28 remaining MCU research

Remaining research against this radio's SPI backup, extracted factory firmware, saved 0102 logs and public sources closed the recovered slot-`0x620` and desktop `D00C` caller lists. Factory EQ and Loud stay on AuxDevice, not MCU `0xB9`. AuxDevice jump recount with ARM PC+8 matches desktop ioctl 1 and ioctl 4. No public V129.49 UART dictionary was found. Nearby dumps, JieLi HSC025A, FYT/Canbox and ElektrodaBot MCU claims stay unmatched. PR 20 merge was refused on this machine. Inventory coverage stays 64. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO still only blipped. Offline only. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card. See `linux-zcd/docs/zcd7106-remaining-mcu-research.md`.

## 2026-12-27 independent MCU progress review

Independent review of Codex `95ff11e` and `d7356b4` confirmed factory Bluetooth `0x85`–`0x93`, including `0x8A` next and `0x8B` previous. `0x8C` is the keypad character send while panel ID is 7. Panel ID and local display status remain separate. RX `0x14` mapping and RX `0x16`/`0x17` Dialed/Received/Missed lists match the factory code. Steering settings send previously omitted `0x9C` and `0x9E`. Inventory coverage is now 64 direction-specific entries. See `linux-zcd/docs/MCU_PROGRESS.md` and `linux-zcd/docs/zcd7106-bt-linux-audio-compare.md`. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO still only blipped. Offline only. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card.

## 2026-12-27 independent MCU UART inventory

No pin or measurement changed. MCU UART, AuxDevice I2C `0x44`, FM tuner `0x10`, SoC codec and USB remain separate namespaces. Offline only.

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

Init GPIO helper `0x6AC` is called with port 5 pin 2 before host `0x82`. That is factory PE2 software use, not a voltage measurement. PE11 reverse software 1 remains required for Bluetooth switch-in. A5 ownership is still unmeasured.

## 2026-12-27 0101 PE11 and PE2 stay observe-only

Factory Bluetooth switch-in still requires PE11 reverse software 1. Electrical polarity is unmeasured. Revised 0101 records PE11 and PE2 without configuring or driving them. PE2 load remains unknown. No new voltage measurement.

## 2026-12-27 0101 PE11 reverse mapping

Factory `key_ic_para/reverse_det` is GPIO port 5, pin 11, mux 0. That is PE11, not PE2. Software maps GPIO 0 to result 1. Electrical polarity is unmeasured. PE2 stayed observe-only. No new voltage measurement.
## 2026-12-27 0100 MCU and Bluetooth architecture review

Independent offline review after Abe completed 0100 and reported still no sound. Abe also confirmed CAR-KIT Bluetooth starts even when a defective SD image prevents Linux from booting. That observation supports an independently operating MCU or Bluetooth subsystem. It does not prove Bluetooth audio reaches the speakers.

Codex `9eb0387` is confirmed against packaged 0100 menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Live AUDIO reused `_hit`, which also identifies the selected route. Codex renamed that live input to `_audio_touch_hit`. Independent review found the same collision on CONTROLS live volume and renamed it `_controls_touch_hit`. 0100 radio logs show no live mute or stop, so the collision did not trigger on that boot.

0100 START FULL TEST started and completed all ten AUDIO runs. Abe tapped NOT HEARD on every route and on the FAD30 repeat. Owner-reported silence is kept separate from those taps. Each run accepted 96000 frames and recorded `drain=OK`. AuxDevice acknowledged 231 writes. MOD9 wrote `0x4D`. Balance and fade plans matched factory arithmetic. PE2 stayed mux 7 data 0. MCU RX was 2798 mixed frames after AUDIO. First non-clock frame was `0x14` at 00:05:01 during FM.

`0x49 XOR 0x4D = 0x04`. The class map keeps the same input bits. Bit 2 is class loudness until the chip mark is read. Both routes were silent.

Working architecture is a combination: Allwinner headphone analog, AuxDevice source select, CAR-KIT UART status, and MCU mute/enable candidates. UART2 460800 cannot carry stereo PCM. `0x84` is not ready for a controlled test. PE2 remains a factory GPIO of unknown load. `6925C` / AC6925C remains a hypothesis. Offline repair initramfs `699C839521FECC46447306A6E52A5D0724A43197DB599799B25CA7D8E86E5E37` (5034704 bytes) is uninstalled. Card not written. No hardware transmit. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-bluetooth-mcu-audio.md`, `linux-zcd/docs/zcd7106-083-084-qualification.md` and `linux-zcd/docs/zcd7106-bt-audio-diagnostic.md`.
**0100 return 2026-12-27** No new pin or voltage measurement. PE2 stayed mux 7 data 0. Amplifier and A5 wiring remain unidentified.

**0100 install 2026-12-27** No new pin or voltage measurement. PE2, amplifier and A5 wiring remain unidentified. The card holds verified 0100. Do not drive PE2 or A5.

**0100 offline speaker investigation 2026-12-27** Codex `8b8460c` removed three `tail` uses. Independent replay accepted 9/9 saved 0099 verdicts. Codex 5/5 routing claim failed without host `zcd-aux`. Packaged BusyBox qemu replay accepted the nine 0099 logs through HEARD/NOT HEARD/SKIP. Offline 0100 initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes), boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0100 not installed. Cabin FAIL stands. Do not write the card. Do not send Abe until a later write is approved. See `linux-zcd/docs/zcd7106-0100-offline.md`.
**0099 return 2026-12-27** No new pin or voltage measurement. PE2 stayed mux 7 data 0. Amplifier and A5 wiring remain unidentified.

**0099 install 2026-12-27** No new pin or voltage measurement. PE2, amplifier and A5 wiring remain unidentified.

**0099 offline audio routing 2026-12-27** Codex `7afce10` and `46b29aa` were independently checked against the installed 0098 package and copied 0098 logs. Capture repair was incomplete until PID, drain, two-run isolation and hearing checks were added. Window audit now requires 0098 registers, pointers 48020/48026 and first non-clock RX at 00:01:59. Offline 0099 initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes), boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). `PREDEPLOY_0099_OK`. Card not accessed. 0099 not installed. Cabin FAIL stands. Do not repeat 0098. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0099-offline.md`.
# HARDWARE_MAP.md

**0098 amplifier lifecycle review 2026-12-27** No new pin or voltage measurement. Ramdisk `power.drv` has 100 bytes of text and no GPIO store or outbound call. That stub is not the amplifier circuit. PE2, amplifier and A5 wiring remain unidentified. See `linux-zcd/docs/0098-amp-lifecycle.md`.

**0098 drain repair 2026-12-27** No pin, chip or voltage measurement changed. PE2, A5 and the amplifier enable circuit remain unread. Factory software still does not name PE2 or the MCU as A5 owner. Do not configure a guessed PA GPIO.

**0098 offline playback and FM repair 2026-12-27** No pin, chip or voltage measurement changed. 0097 PE2 records stayed mux 7, data 0. Factory speakers worked after the Linux boots. PE2, A5 and the amplifier enable circuit remain unread. Do not configure a guessed PA GPIO.


**0097 return 2026-12-27** PE2 observe-only records stayed `PE_CFG0=0x37777755`, `PE_DAT=0x00001000`, mux 7, data 0. No PE2 or A5 write. Amplifier enable remains unread.

**0097 independent MCU history verification 2026-12-27** No pin, chip or voltage measurement changed. PE2, A5 and the amplifier enable circuit remain unread. Nearby TM2313 and YD7388 inventories are not this unit. Do not configure a guessed PA GPIO.

**0097 independent Cursor verification 2026-12-27** Independent DTB decode confirmed one GPIO controller, phandle 0x13, encoder consumers PF4/PF5 and PE10/PE9, no PE2 group, no GPIO hog and no codec PA GPIO. No pin, chip or voltage measurement changed. PE2 and A5 stay undriven.

**0097 GPIO ownership review** Saved 0097 DTB phandle 0x13 has only PF4/PF5 and PE10/PE9 encoder GPIO consumers. No PE2 group or GPIO hog. Donor ESP32 handshake PE2 is disabled and absent from diagnostics. No new voltage measurement or A5 assignment.

**0097 independent Codex review 2026-12-27** No pin, chip or voltage measurement changed. The installed codec node has no PA GPIO property, so Linux does not claim a codec amplifier pin. Factory firmware still has no `pa_gpio`, `amplifier` or `antenna` string. SPI `A5` hits are binary coincidences, not a harness label. PE2 remains a factory GPIO in startup, standby, restore and shutdown. No evidence identifies PE2 as amplifier enable, mute, Bluetooth, or A5. A5 ownership remains UNKNOWN. PE2 and A5 stay undriven.

**Factory versus Linux enable checklist 2026-12-27** No pin or chip measurement changed. Factory init still raises PE2 before `audio.drv`. 0096 PE2 reads stayed mux 7, data 0. Those are register observations, not voltages. PE2 and A5 stay undriven.

**Audio finish review 2026-12-27** No pin or chip measurement changed. SPI `audio_para.method=1` is a script value, not a board measurement. PE2 and A5 stay undriven.

**Power-pair review 2026-12-26** Init `0x4B0` calls the PE2 high routine at `0x6AC`, then requests `\drv\audio.drv`. Init later sends `0x82` at `0x514`. Standby lowers PE2 at `0x418B8` before `0x9A`. Wake sends `0x99` before the PE2 high routine at `0x4196C`, unless the cached source is `0x43`. Shutdown joins before PE2 low, then sends `0x9A` and `0x98`. The order associates PE2 with factory audio startup in software. It does not identify the load, the amplifier standby net, or the A5 driver. No electrical measurement was added.

**Offline 0x99 and 0x9A review** Factory init 0x4B0 calls the PE2 high routine immediately before requesting audio.drv at 0x4C4. At standby exit the host issues 0x99 before calling the PE2 high routine. Both operations share a source guard. This temporal relationship cannot identify the A5 driver, board wiring or amplifier standby net. No new physical measurement.

**Amplifier trace review 2026-12-26** Standby call `app_root` `0x93A60` is desktop slot `0x658` with argument 8. Slot `0x658` is `0xB720`. Argument 8 takes the default branch at `0xBBC0`, which drives `led_r` PD20, `led_g` PD21 and `led_b` PE4 low when those handles exist. That path is separate from PE2. Wake reads cached source `0x5E0` and skips `0x99` and the PE2 high transition when the cache is `0x43`. No recovered string names PE2, amplifier, antenna or `pa_gpio`. The `A5` bytes in the SPI backup are not a harness label. PE2 control of amplifier power, standby, or A5 remains a hypothesis. No electrical measurement was added. PE2 stays observe-only. A5 stays undriven.

**Factory volume and standby trace** The nearby standby call at app_root 0x93A60 is desktop slot 0x658 with argument 8. Desktop 0xB720 resolves lcd0_para led_r, led_g and led_b to PD20, PD21 and PE4. Its default branch requests low on those available handles. This is separate from the PE2 operation. Wake checks the software source cache for 0x43 before 0x99 and PE2 restore. No direct 0x628 immediate call was identified in that restore window. A5 has no verified mapping. No new electrical measurement.

**0097 drain review 2026-12-26** No new pin, chip or voltage measurement. PE2 stays observe-only. A5 stays undriven. The rebuilt observer reads the same three codec registers and does not write them.

**0097 offline 2026-12-26** No new pin, chip or voltage measurement. 0096 PE2 reads stayed `PE_CFG0=0x37777755`, mux 7, `PE_DAT` bit 2 clear. Factory startup, standby, restore and shutdown code uses PE2 mux 1. Mux 7 is unnamed in the suniv PE2 pin table. Those are register and code observations, not voltage measurements. PE2 stays observe-only. A5 stays undriven.


**0096 return 2026-12-26** PE2 register reads stayed `PE_CFG0=0x37777755`, `PE_PULL0=0x00000000`, `PE_DAT=0x00001000`, mux 7, data bit 0. Those are register values, not voltage measurements. PE2 stayed observe-only. A5 stayed undriven.

**0096 install 2026-12-26** No pin, chip or voltage measurement changed. PE2 stays observe-only. A5 stays undriven.

**0096 playback and gain review 2026-12-26** No new pin, chip or voltage measurement. PE2 stays observe-only. A5 stays undriven. Codec headphone volume 59 is a software register field, not an electrical measurement. The AuxDevice chip mark is still unread.

Known and suspected hardware for this 7023B radio. Confirmed measurements are separated from hypotheses and from related-board notes.

## Confirmed on this unit

| Item | Value | Evidence |
|---|---|---|
| Faceplate | 7023B | Unit menus |
| Platform string | `ZCD7106-6925C-V2.0` | Product Info |
| MCU string | `V129.49` | Product Info |
| CPU core | ARM926, MIDR `0x41069265` | RAW03 |
| DRAM | 64 MB DDR, 16-bit, 168 MHz factory clock | DRM04, factory FEX |
| Factory CPU clocks | 408 / 204 / 102 / 816 MHz | DRM03 |
| SPI NOR | JEDEC `1C 70 17`, 8 MB | RAW03, SPI recovery |
| SPI pins | PC0 CLK, PC1 CS0, PC2 MISO, PC3 MOSI, mux 2 | Factory script, 1-based ports |
| Panel | 800×480 | Factory script, Linux console |
| LCD timing | ht 1055, vt 1050, hbp 215, vbp 34, dclk div 8 | Factory script |
| LCD pins | PD18 clock, PD19 DE, data pins on PD including PD7–PD11, mux 2 | Factory script, F1C200S mux table |
| IIS pins | PD7–PD11 mux 3 in `iis_para` | Named in the script. Live factory use is not shown. LCD mux 2 owns those pins while the panel is on. |
| Backlight PWM | PE12 function 4 PWM0 | Factory script; 0076 saw PE12 high |
| Touch | Resistive, `touchpanel_type=0`, SoC RTP `0x01C24800`, PA0–PA3. Linux `sun4i-ts` ABS range 0..4095. 0075 ABS_Y 853 and 1429. 0089 reached the menu after four-corner calibration. Abe said the 12 menu rows are too small. The current mapper splits 480 pixels into 12 bands of 40 pixels. | `app_config.fex`, 0075, `sun4i-ts.c`, 0087 menu, 0088 touch helper, 0089 RAM init, 0089 menu photo |
| Volume knob | PF4/PF5, IRQs 68/69 | 0075 car log |
| UART0 | PE0 RX, PE1 TX, mux 5, script port 0 | SPI sys_config, 1-based ports |
| UART2 | PE7 TX, PE8 RX, mux 3, script port 2 | SPI sys_config, 1-based ports |
| Debug UART | PF4 mux 3, `debugenable=0` | SPI sys_config. PF4 is also the volume knob. |
| TWI0 | SCL PD12 mux 3, SDA PD0 mux 3 | SPI sys_config, F1C200s mux table |
| USB | One controller, host-style USB-A, `usb_port_type=2` | Factory script, RESEARCH.md |
| Bluetooth name | CAR-KIT, PIN 0000 | Product Info |
| Front slot | BootROM SDC0 | RAW01/RAW02 |
| Harness label | ISO-style A/B plug, 10A fuse, RCA block | Abe photo 2026-12-25, `harness-label.jpg` |

GPIO port numbers in this radio's `sys_config` are 1-based: 1=PA, 4=PD, 5=PE, 6=PF. A 0-based decode produces nonexistent `PF7`/`PF8` and is wrong. F1C200S GPIO F ends at PF5.

## Harness label

Recorded 2026-12-25 from Abe's photo `harness-label.jpg`. The photo has no caption. This label names vehicle wires. It does not name a SoC pin. Do not drive any pin from this label alone.

| Pin | Label text |
|---|---|
| A1 | Parking Sensor Control Wires +12V |
| A2 | Parking single check |
| A3 | KEY |
| A4 | B+ |
| A5 | Power Antenna/amplifier Turn On |
| A6 | Head Lamp |
| A7 | ACC |
| A8 | GND |
| B1 | Right Rear Speaker+ |
| B2 | Right Rear Speaker- |
| B3 | Right Front Speaker+ |
| B4 | Right Front Speaker- |
| B5 | Left Front Speaker+ |
| B6 | Left Front Speaker- |
| B7 | Left Rear Speaker+ |
| B8 | Left Rear Speaker- |
| Fuse | 10A FUSE |
| RCA | A-OUT-R, A-OUT-L, V-OUT1, V-OUT2, V-IN, CAM-IN, ANT |

A3 KEY label text is KEY. Its function stays unverified until the wiring is confirmed. Front-panel keys are a separate MCU path.

A5 is the labeled power-antenna and amplifier turn-on wire. Amplifier activation stays an open investigation. Factory `sys_config` `mute_para` count is 0. The SPI backup has no `antenna`, `pa_ctrl`, or `pa_gpio` string. Factory `audio.drv` `paNotMuteBit` is the SoC codec. Desktop mute helper sends MCU `0x83`/`0x84`. Those frames stay unsent, and they are not proven to be A5. MCU V129.49 firmware is unread, so MCU drive of A5 stays UNKNOWN. Linux 0093 does not drive A5. CONTROLS only reads PA, PE, and PF data registers. The board net, polarity, and live voltage of A5 stay UNKNOWN. Do not drive unknown pins.

## Datasheet pins that match the factory script

F1C200S datasheet V1.1 and user manual:

- UART0 mux 5: PE0 RX, PE1 TX
- UART2 mux 3: PE7 TX, PE8 RX
- UART2 alternate mux 3: PD13 TX, PD14 RX
- TWI0 mux 3: PD12 SCK, PD0 SDA
- PF0–PF5 only on port F

The 0086 DTB aliases are `serial0=/soc/serial@1c25400` UART1 disabled, `serial1=/soc/serial@1c25000` UART0, and `serial2=/soc/serial@1c25800` UART2. 0086 dmesg registered `ttyS1` at MMIO `0x1c25000` and `ttyS2` at MMIO `0x1c25800`. `ttyS0` was not registered. UART parent clock is APB. Kernel `base_baud=6250000` implies uartclk 100 MHz. Expected 115200 divisor is 54. 0093 `/proc/tty/driver/serial` recorded UART2 framing errors: after search `rx=283 fe=153`, after disconnect `rx=1654 fe=964`. Live DLL remains unread.

## Suspected or related-board only

| Item | Hypothesis | Why it is not confirmed |
|---|---|---|
| SoC package | F1C200S | 64 MB DRAM fits F1C200S. The package mark is unread. F1C100S shares the same MIDR. |
| Mainboard silk | ZCD7106-C200S-MAIN V2.x | Related listings. A 7023B listing also names `ZCD7089 C200S V 2.0`. This board has not been photographed. See `HARDWARE_COMPATIBILITY.md`. |
| Secondary chip | JieLi AC6925C / BR21 | Product string contains `6925C`. Filename `hsn_6905.bfu` and commented `6905C` strings also exist. No chip photo. |
| AC6925C flash | 4 Mbit / 512 KB if that part is present | Public BR21 table. Not measured on this radio. |
| Bluetooth silicon | JieLi, company `0x05D6` | CAR-KIT serial instance used that company id. USB VID `05D6` is not JieLi. |
| Audio processor / amp | PT2313 or TDA7313 class at 7-bit `0x44`, plus TDA7388 or YD7388 | 0082 ACKed every `0x44` byte. Factory first-open order is `src src 0x80 0xC0 0xA0 0xE0 0x67 0x77 vol 0x67 0x77`. Mute is `0x3F 0x9F 0xBF 0xDF 0xFF`. Factory music uses source `0x49`. FM uses `0x42`. AUX uses `0x41`. Bluetooth region uses `0x50`. No factory PA GPIO. Desktop mute helper sends MCU `0x83`/`0x84`; those frames stay unsent. Chip marks unread. PAM8301 is the Lctech Pi, not this radio. |
| Second knob | PE9/PE10 in the factory script | Those pins never moved in Linux watches. `key_ic` reads `key_ic_para` knob pins. |
| Reverse | PE11 in the factory script, plus firmware names `reverse_det` and `back_io` | PE11 stayed 0 during reverse steps. No named MCU reverse UART command was found. |
| FM tuner | TWI0 slave `0x10`. QN8035 CID2 match, chip mark unread | `fm.drv` opens `b:\BUS\TWI0` and uses random 8-bit registers at `0x10`. 0086 identify matched CID2 `0x84` and CID1 `0x42`. Pre-init crystal registers read `0x15=0x01`, `0x16=0x08`, `0x17=0x5C`. Phase 1 wrote factory clock `0xDC` `0x02` `0x54`, then `0x54=0x47`, `0x2D=0xD6`, `0x43=0x10`. Tune and receive ACKed. RSSI 104. SNR 35. STATUS1 FSM RECEIVING. Stereo locked. Reception was established. Phase 2 did not run. |
| `key_ic` PE0 | Firmware string `set PE0 as input` | PE0 is UART0 RX in `sys_config`. Board use is unconfirmed. |
| Camera | CVBS / TVD channel 1 | 0080 showed a picture. hsync lock was still reported missing. |
| Front USB VBUS | Host role confirmed, voltage and current capacity unmeasured | [0108 audit](../linux-zcd/docs/0108-usb-power.md). Saved phone enumeration does not establish adapter power margin. |
| Wi-Fi | Probably absent | No chip identified. |
| PE4 | Factory `led_b`, GPIO mux 0 | Inherited Lctech boot treats PE4 as ESP32 EN. 0093 boot pulses it. 0095 diagnostic boot skips that pulse. |
| PE5 | Factory touch `int`, GPIO mux 0 | Inherited Lctech comment treats PE5 as Wi-Fi C3 reset. Diagnostic boot does not drive PE5. |

## UART and baud

- Factory `uart_com.drv` default baud 115200 when the plugin baud argument is 0. Literal at `0xE2800E20`.
- Linux listen-only captures used 115200 on UART2.
- Saved UART2 streams are dominated by `e3 66` frames. Factory `55 AA` frames were not present in 0075, 0079, 0080, or 0081 captures. Offline decode on 2026-12-22 found that `e3 66` is not the factory header under invert, bit-reverse, nibble swap, or XOR `0x55`/`0xAA`. Later captures show a repeating four-byte unit `e3 66 | mode | trailer` about every 0.30 to 0.34 s. 0083 used `e3 24` instead of `e3 66`. 0092 and 0093 UART2 captures remain `e3 24`, 0 `55 AA`. Invert and XOR `0x55`/`0xAA` of the 0092 MCU capture still produce 0 `55 AA`. Meaning remains UNKNOWN.
- Factory `sys_config` enables `uart_para0` used=1 port 0 type 2, and `uart_para2` used=1 port 2 type 2. Rechecked value addresses are `0x9D6C` and `0x9DA8`. `uart.drv` plugin registers UART0, UART1, and UART2. Device open then requires `uart_used`. `uart_com` plugin `r2` selects UART0, UART1, or UART2. Userspace does not pass that argument. Default baud is 115200. The factory plugin constant is still unrecovered.
- Linux UART2 captures contain `e3 66` and zero `55 AA` or `AA 55` headers. UART0 stayed `00 00` on 0081. Original 0081 UART2 remains 7956 bytes, 0 `55 AA`, 819 `e3 66`. 0081R1 wrote a new UART2 capture: 1811 bytes, 0 `55 AA`, 390 `e3 66`. UART0 remains two zero bytes.
- Factory `iis_para` names IIS_MCLK PD7, IIS_BCLK PD8, IIS_LRCK PD9, IIS_DI PD10, IIS_DO0 PD11, mux 3.
- Factory `lcd0_para` names `lcdd11`–`lcdd15` as PD7–PD11 mux 2. F1C200S PD7 mux 2 is LCD_D11 and mux 3 is DA_MCLK. The same conflict exists on PD8–PD11. The panel works on original firmware, so LCD mux 2 is the live assignment while the panel is on.
- Debug UART TX is PF4 mux 3. `debugenable=0`. PF4 is also the volume knob.

## LCD registers and display history

Factory timing above is the board timing. Early SRAM display builds used video PLL `0x81002C03` and divider 8. DRM glass results often disagreed with the framebuffer; see `TEST_HISTORY.md`. Linux diagnostic images use the ZCD7106 panel port, not the Lctech 480×272 timing in `f1c200s-linux-zcd/docs/display.md`.

## Touch

Factory config says resistive. Linux bound `1c24800.rtp`. 0075 coordinates are raw and uncalibrated. The Lctech GT911 notes do not apply.

## Reverse camera and CVBS

Factory `cvbs_para` channel 1, `kernel_cvbs_para` `cvbs_enable=1`, `select_tvd_uvc=0`. Linux TVD path is `/dev/video1` 720×576 on older boots. Reverse pin PE11 is named in the factory script and was not seen changing. 0093 loaded TVD as `sun4i-tvd` on `/dev/video3`. Preview failed because the RAM image has no `basename` applet. No 0093 camera picture was shown.

## USB electrical characteristics

- One USB 2.0 OTG controller.
- Front receptacle USB-A, no ID pin.
- Normal role is host.
- FEL identity would be `1F3A:EFE8` if the ROM entered FEL. That has not been observed because the port was never connected.
- Do not join the radio USB-A to a PC USB-A.
- The post-install 0081 boot enumerated high-speed USB devices on port 1-1 at 242 s and 283 s, then both disconnected. The kernel log has no VID/PID. 0074 recorded the same connect pattern and later `Babble`. This boot's saved log has no babble line.

## Bluetooth interfaces

- Factory Bluetooth name CAR-KIT, PIN 0000.
- Abe confirmed CAR-KIT Bluetooth was available during SD boot.
- Factory `dsk_bluetooth.c` opens `b:\USER\UART_COM`. It does not open an HCI device. Command table: `f1c200s-linux-zcd/docs/zcd7106-bluetooth-command-table.md`. Ioctl 8 returns receive source. Ioctl 9 returns receive mode. Host `0x95` sends the Bluetooth name. Host `0x8C` sends one keypad character. Host `0x94` is sent when receive source becomes 3. Other host Bluetooth payloads are recovered as bytes. Their meanings stay UNKNOWN except the name send and the keypad send. Do not transmit them.
- 0081 Linux observe step found no Bluetooth controller. That Linux result does not mean the Bluetooth processor was off.
- UART0 stayed silent except two zero bytes.
- ESP32 `bt on` is the Lctech/LEHU path and does not match this radio. Production source now refuses `bt on` so it cannot attach HCI on ttyS1.
- Bluetooth company id `0x05D6` is JieLi. The chip marking on this board is unread.

## Passive capture pins

A later original-firmware capture can watch UART0 PE0/PE1, UART2 PE7/PE8, TWI0 PD12/PD0, and PD7–PD11 after photographs confirm the pads. On PD7–PD11 expect LCD activity. I2S clocks would be new evidence. PF4 debug TX is listen-only and shares the volume knob. Motherboard capture stays postponed. The 0083 boot used p2 OSTree `devicetree-6.18.42`, hash `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`, node `mmc@1c0f000`, `bus-width = <1>`, `max-frequency = <400000>`. 0084 replaced that p2 file with the 1 MHz DTB `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`, `bus-width = <1>`, `max-frequency = <1000000>`. `uEnv.txt` `fdt_file` names that p2 path. FAT also holds the same 1 MHz file. OSTree loads the DTB from p2. The 400 kHz rollback remains off-card and on FAT. The 0084 boot loaded that p2 DTB. Live `bus-width=1`, `max-frequency=1000000`. That value is the DTB limit. `mmc0 ios` was missing because `CONFIG_DEBUG_FS` is off. Uncached p2 reads were 119156 bytes/s. The 0085 boot loaded the 4 MHz p2 DTB `EECE0CF4742A26172D7411834765759B62931A5D54A1204C1967D8304FD28167`. Live `max-frequency=4000000`. Uncached p2 reads were 468114 bytes/s. The 0086 boot loaded the 12 MHz p2 DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. Live `bus-width=1`, `max-frequency=12000000`. That value is the DTB limit. `mmc0 ios` was missing. Uncached p2 reads were 1139757 bytes/s. Storage integrity passed. FAT keeps the verified 4 MHz recovery DTB. Factory QN8035 clock registers are `0x15=0xDC`, `0x16=0x02`, `0x17=0x54`.

## Source files

- `wt-drm29-da59/7023B-AndroidAuto/DEVICE_PROFILE.md`
- `wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/app_config.fex`
- `tmp-5885e7e95db641bf/7023B-AndroidAuto/sdcard/diag/factory-script-pins.txt`
- `f1c200s-linux-zcd/output/mcu-re/` disassembly helpers
- F1C200S datasheet: http://whycan.com/files/members/1510/Allwinner_F1C200s_Datasheet_V1_1.pdf
- JieLi BR21: https://kagaimiq.github.io/jielie/chips/br21/

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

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
