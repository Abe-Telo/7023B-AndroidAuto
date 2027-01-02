## 2027-01-01 authorized 0109 install

The card now holds `ZCD7106-20270101-0109`. Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` (5815714 bytes). Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` at p2 `/boot/zcd-wifi-0108.tar.gz`. Live p2 `B38373DACEAD9BC2225BB3D98F283A2C0F4B7CEBECE53716FB75A295FD7D4A9E`. p3 `0150C863C9F47201344EEF841745D617CD3134979A164C5BD3B7C94116BECED3`. Boot magic `eGON.BT0`. Card ejected at 11:31 PM ET. The radio has not booted 0109. These install results are card verification, not vehicle results. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0109-live.md`.

## 2027-01-01 0109 final offline

`ZCD7106-20270101-0109` was rebuilt offline. Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` (5815714 bytes). Card not written. Offline: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=211 failed=0`, `PANEL_UI_TESTS passed=43 failed=0`, `ART_PACK_EARLY_OK`, `KERNEL_EARLY_ASSETS_OK`, `WIFI_STAGE_OWNERSHIP_OK`, `AA_WIFI_COORD_OK`, `TEST_STAGE_0109_OK`, `PACKAGE_TESTS passed=446 failed=0`, `RUN_0109_OFFLINE_OK`. Extracted-worker proof printed `WIFI_STAGE_OWNERSHIP_OK`. Original 0108 copy failed at 2824 KiB with `No space left on device`; direct install succeeded. Kernel-style fresh unpack created `etc/highlander-fallback.zrgb` and `etc/toyota-fallback.zsp`. A later test-only follow-up against the same image printed `PACKAGED_AA_RUNTIME_OK`, `CACHED_SKIPS_LIBRARY_OK`, `CACHED_LEHU_RECHECK_OK`, `AA_TIMING_PACKAGED_OK` and `STAGE_PRIVATE_MOUNT_OK`. Host times `AA_FIRST_CHECK_MS 1326` and `AA_CACHED_CHECK_MS 1149` are not radio results. Not vehicle results. Do not send Abe to the car.

## 2027-01-01 0108 return

0108 booted. Read-only return. p2 unchanged. p3 `F0288F45A1AF2D11561406E8E486C4FE1BD000A1C02BDFCA391DA2961CD88138`. Boot magic unread. Wi-Fi package FAIL with intact archive. T3U driver FAIL. Android Auto runtime check PASS, not projection. Factory Audio Test UNCONFIRMED, no heard result. Linux cabin tone UNCONFIRMED. This 0108 return note is historical. 0109 was later installed. Do not repeat 0108. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0108-return.md` and `linux-zcd/docs/zcd7106-0109-live.md`.

## 2027-01-01 authorized 0108 install

The card now holds `ZCD7106-20261231-0108`. Initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes). Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` at p2 `/boot/zcd-wifi-0108.tar.gz`. Live p2 `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A`. p3 `91746B885A3B5A13BBD06793A10F7C4C7F4E3D40D8D0FA01289D89E6E8946654`. Boot magic `eGON.BT0`. Card ejected at 12:34 PM ET. This install note is historical. The later radio boot is recorded in the 0108 return note above. See `linux-zcd/docs/zcd7106-0108-live.md`.

## 2027-01-01 0108 finish offline

`ZCD7106-20261231-0108` was rebuilt offline. Initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes). Card not written. Offline: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=182 failed=0`, `PANEL_UI_TESTS passed=43 failed=0`, `WPA_SUPPLICANT_SHA256SUMS_OK`, `PACKAGE_TESTS passed=444 failed=0`, `RUN_0108_OFFLINE_OK`. ARM live proof recovered Always Day 40, refused Test Mapping, cancelled the Android Auto check, and reported Insert Archer T3U. Not vehicle results. Do not send Abe to the car.

## 2027-01-01 0108 Android Auto readiness offline

`ZCD7106-20261231-0108` was rebuilt offline. Initramfs `585A06560818F50247E5281AF245A77AFC034DFD238EEE33E9AE7381B836EE84` (5806943 bytes). Card not written. Offline: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=181 failed=0`, `PANEL_UI_TESTS passed=42 failed=0`, `PANEL_EXTRA_REPLAY_OK`, `AA_UI_RESPONSIVE_PACKAGED_TREE_OK`, `AA_RUNTIME_CHECK_OK`, `PACKAGE_TESTS passed=444 failed=0`, `RUN_0108_OFFLINE_OK`. Not vehicle results. Do not send Abe to the car. Do not merge.

## 2027-01-01 0108 panel evidence offline

`ZCD7106-20261231-0108` was rebuilt offline. Initramfs `23571B606C1A5C88A2D2990C39279BC899B260296CD7927881676D919B649E84` (5805645 bytes). Card not written. Offline: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=181 failed=0`, `PANEL_UI_TESTS passed=42 failed=0`, `PANEL_EXTRA_REPLAY_OK`, `PACKAGE_TESTS passed=444 failed=0`, `RUN_0108_OFFLINE_OK`. Not vehicle results. Do not send Abe to the car. Do not merge.

## 2026-12-31 0107R3 gain-recovery fault lock

`ZCD7106-20261230-0107R3` was rebuilt offline after Codex reviewed PR 41 at `c5645c7`. Initramfs `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` (5829876 bytes). Card not written. Offline: `UI_0107R3_TESTS passed=163 failed=0`, `PACKAGE_TESTS passed=441 failed=0`, `RUN_0107R3_OFFLINE_OK`. Not vehicle results. Do not send Abe to the car.

## 2026-12-31 0107R3 telephone, failure and Android Auto discovery

`ZCD7106-20261230-0107R3` was rebuilt offline after Codex reviewed PR 41 at `82dd655`. Initramfs `ADE12B919F8562DF639C28AD68C269306DB4EAF1873E2417A637F5EE8130419D` (5829627 bytes). Card not written. Offline: `UI_0107R3_TESTS passed=138 failed=0`, `PACKAGE_TESTS passed=441 failed=0`, `RUN_0107R3_OFFLINE_OK`. Not vehicle results. Do not send Abe to the car.

## 2026-12-31 0107R3 Codex speaker-test repair

`ZCD7106-20261230-0107R3` was rebuilt offline after Codex `4f75fbe`. Initramfs `A570F4364176C9F10CF24544904392E0C2EAC55275B3FB8CD2557834F8766109` (5820821 bytes). Card not written. Offline: `UI_0107R3_TESTS passed=110 failed=0`, `PACKAGE_TESTS passed=438 failed=0`, `RUN_0107R3_OFFLINE_OK`. Not vehicle results. Do not send Abe to the car.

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

Factory profile-zero KEY_IC table `0xE0A03BC0` and type-1 table `0xE0A03940` were re-verified against the SPI backup. Payload byte 0 is table type. `0x10` is press and `0x11` is release. Hold time is press to release. Knob push is not defaulted to index `0x0B`. MODE/HOME/POWER stays unbound until learned. Saved 0103R2, 0104, 0105R2 and 0106 logs still contain no `0x10`/`0x11` events. The factory headlight classifier matches app_root `0xBAB8`. Saved LRADC 39 and 32 remain unconfirmed headlights because knob activity produced similar values. Automatic day/night stays off until calibration succeeds. High beam is not shown. PE2 stays undriven. PE11 stays input-only.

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

Offline review only. No new build, card write, or hardware test. Codex `95b8bb6` inventory was checked against this radio's firmware and the saved 0096–0102 captures. `0xB9` is a factory UART_COM builder. It was not transmitted and was not shown to explain the Linux AUDIO blip. 0102 remains complete. Do not repeat 0102. See `linux-zcd/docs/MCU_UART_V733.md`.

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

## 2026-12-27 0101 speaker-routing offline revision

No new radio boot. Offline factory route audit, 0100 timeline replay, speaker-byte tests, guided menu tests, MCU gate fixtures, packaged qemu replay and `PREDEPLOY_0101_OK` passed. Revised initramfs `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2` (5042966 bytes). Observer package `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` preserved. Card not accessed. Repeat 0100: no. Do not deploy a muted observe-only Bluetooth trip.

## 2026-12-27 0101 offline isolation

No new radio boot. 0100 Bluetooth observation is reclassified: processor left fully muted, no `0x50` write, not a Bluetooth hardware verdict. Offline 0101 audits, reverse checks, `plan-bt` dry-run, 0100 MCU replay, menu runtime and packaged qemu replay passed. Initramfs `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` (5038628 bytes). Boot script `990CBED76BE9E6BD96977BAED9DFED7AC36EAB5089DDBD8BA7A72F1CEE31F05B`. Card not accessed. Repeat 0100: no.
## 2026-12-27 0100 MCU and Bluetooth architecture review

Independent offline review after Abe completed 0100 and reported still no sound. Abe also confirmed CAR-KIT Bluetooth starts even when a defective SD image prevents Linux from booting. That observation supports an independently operating MCU or Bluetooth subsystem. It does not prove Bluetooth audio reaches the speakers.

Codex `9eb0387` is confirmed against packaged 0100 menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Live AUDIO reused `_hit`, which also identifies the selected route. Codex renamed that live input to `_audio_touch_hit`. Independent review found the same collision on CONTROLS live volume and renamed it `_controls_touch_hit`. 0100 radio logs show no live mute or stop, so the collision did not trigger on that boot.

0100 START FULL TEST started and completed all ten AUDIO runs. Abe tapped NOT HEARD on every route and on the FAD30 repeat. Owner-reported silence is kept separate from those taps. Each run accepted 96000 frames and recorded `drain=OK`. AuxDevice acknowledged 231 writes. MOD9 wrote `0x4D`. Balance and fade plans matched factory arithmetic. PE2 stayed mux 7 data 0. MCU RX was 2798 mixed frames after AUDIO. First non-clock frame was `0x14` at 00:05:01 during FM.

`0x49 XOR 0x4D = 0x04`. The class map keeps the same input bits. Bit 2 is class loudness until the chip mark is read. Both routes were silent.

Working architecture is a combination: Allwinner headphone analog, AuxDevice source select, CAR-KIT UART status, and MCU mute/enable candidates. UART2 460800 cannot carry stereo PCM. `0x84` is not ready for a controlled test. PE2 remains a factory GPIO of unknown load. `6925C` / AC6925C remains a hypothesis. Offline repair initramfs `699C839521FECC46447306A6E52A5D0724A43197DB599799B25CA7D8E86E5E37` (5034704 bytes) is uninstalled. Card not written. No hardware transmit. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-bluetooth-mcu-audio.md`, `linux-zcd/docs/zcd7106-083-084-qualification.md` and `linux-zcd/docs/zcd7106-bt-audio-diagnostic.md`.
**0100 return 2026-12-27** Read-only return. Disk 0 and Disk 1 confirmed. p2 unchanged `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Boot magic unread. AUDIO ten times, all 96000 frames and `drain=OK`. Abe tapped NOT HEARD on DAC, mixer, left, right, MOD9, BAL0, BAL30, FAD0, FAD30 and the FAD30 repeat. FM reception PASS rssi=96 stereo=1. Abe tapped FM SKIP. MCU 2798 mixed frames after AUDIO. PE2 observe-only. SAVE RESULTS, FINISH and SD SAVE OK. Card not written. Repeat: no.

**0100 install 2026-12-27** Abe approved the verified 0100 Disk 1 write. Disk 0 `SDDPTQD-1T00-1124-WD` NVMe 1024209543168 boot. Disk 1 Realtek PCIE Card Reader SCSI 127865454592. Precheck p2 `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`, p3 `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Wrote p2 offset 8912896 size 536870912 and FAT boot script. Readback and live p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Flag `ZCD7106-20261227-0100`. FAT script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5`. Card ejected. `D:` gone. SPI hash unchanged. Radio test not run. Gain unchanged. Repeat 0099: no.

**0100 offline speaker investigation 2026-12-27** Codex `8b8460c` removed three `tail` uses. Independent replay accepted 9/9 saved 0099 verdicts. Codex 5/5 routing claim failed without host `zcd-aux`. Packaged BusyBox qemu replay accepted the nine 0099 logs through HEARD/NOT HEARD/SKIP. Offline 0100 initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes), boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0100 not installed. Cabin FAIL stands. Do not write the card. Do not send Abe until a later write is approved. See `linux-zcd/docs/zcd7106-0100-offline.md`.

**0100 route review** Host dry-run confirmed MOD9 0x4D retains the 0x49 input selector. BAL0/30 and FAD0/30 suppress complementary channel pairs. Factory media slot 0x600 selects 0x49 and Bluetooth selects 0x50. No evidence of raw audio streaming over UART2. PE2 and MCU enable remain unresolved. Branch codex/0100-route-review isolates live touch from route identity, host test passed. Existing archive unchanged. No card access or hardware actions.
**0099 owner confirmation 2026-12-27** Abe confirmed he still did not hear anything after the 0099 boot. Cabin FAIL stands. No new card access, transmit, GPIO write or gain change. Repeat: no.

**0100 offline preparation** Abe confirmed all nine digital runs silent and FM NOT HEARD. Removed tail dependency from menu in codex/0100-proof. Restricted host replay passed 9 originals and rejected 45 altered cases. Five route tests passed with host zcd-aux. No packaged runtime test yet. No image, deployment or hardware action. Do not repeat 0099.

**0099 return 2026-12-27** Read-only return. Disk 0 and Disk 1 confirmed. p2 unchanged `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. p3 `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Boot magic unread. AUDIO nine times, all 48000 frames and `drain=OK`. Menu AUDIO FAIL from missing `tail`; no AUDIO HEARD tap. FM reception PASS rssi=97 then 96 stereo=1. Abe tapped FM NOT HEARD, then skip. MCU 972 clock frames. PE2 observe-only. FINISH and SD SAVE OK. Card not written. Repeat: no.

**0099 install 2026-12-27** Abe approved the verified 0099 Disk 1 write. Disk 0 `SDDPTQD-1T00-1124-WD` NVMe 1024209543168 boot. Disk 1 Realtek PCIE Card Reader SCSI 127865454592. Precheck p2 `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`, p3 `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F`. Wrote p2 offset 8912896 size 536870912 and FAT boot script. Readback and live p2 `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Flag `ZCD7106-20261227-0099`. FAT script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB`. Card ejected. `D:` gone. SPI hash unchanged. Radio test not run. Gain unchanged. Repeat 0098: no.

**0099 offline audio routing 2026-12-27** Codex `7afce10` and `46b29aa` were independently checked against the installed 0098 package and copied 0098 logs. Capture repair was incomplete until PID, drain, two-run isolation and hearing checks were added. Window audit now requires 0098 registers, pointers 48020/48026 and first non-clock RX at 00:01:59. Offline 0099 initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes), boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). `PREDEPLOY_0099_OK`. Card not accessed. 0099 not installed. Cabin FAIL stands. Do not repeat 0098. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0099-offline.md`.
# TEST_HISTORY.md

**0098 offline replay and menu repair** Both 48000-frame drains followed full Aux channel ACKs with PE2 mux 7. Both after-playback snapshots precede first non-clock RX at 00:01:59. Host TX and electrical amplifier state cannot be inferred. FM reception PASS, hearing skipped. Abe reports silence. Source fix 7afce10 captures current player output before archiving. Four simulated verdict cases and 10 amp tests passed. No image change, SD access or transmission. Do not repeat 0098.

**0098 return 2026-12-27** Read-only return. Disk 0 and Disk 1 confirmed. p2 unchanged `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`. p3 `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F`. Boot magic unread. AUDIO twice, both 48000 frames and `drain=OK`. Menu AUDIO FAIL from empty `play.log`; no HEARD tap. Abe reported still no sound. FM reception PASS rssi=99 stereo=1, hearing skip. MCU 2446 frames, AUDIO window clock-only. PE2 observe-only. FINISH and SD SAVE OK. Card not written. Repeat: no.

**0098 install 2026-12-27** Abe approved the verified repaired 0098 Disk 1 write. Disk 0 `SDDPTQD-1T00-1124-WD` NVMe 1024209543168 boot. Disk 1 Realtek PCIE Card Reader SCSI 127865454592. Precheck p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`, p3 `A86A03FFD2E8E7C28C46B49401152D4826A71C0801EE35DB30282ABB8940FD46`. Wrote p2 offset 8912896 size 536870912 and FAT boot script. Readback and live p2 `1C732AE8766FACA18BC69F1514BCEE661EBC382559C54773F755E908B6C8C4EC`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Flag `ZCD7106-20261227-0098`. FAT script `CD47AE8EBF8B1ACC931769E68BDCBE0C054EABE6A9A3C0FA41B7E605566CF32D`. Card ejected. `D:` gone. SPI hash unchanged. Radio test not run. Gain unchanged. Repeat 0097: no.

**0098 boot logo review 2026-12-27** Offline only. `LOGO_MUTE_OK`, `LOGO_MUTE_INDEPENDENT_OK`, `AMP_LIFECYCLE_OK`, `RESTORE_COPY_OK`, `AMP_LIFECYCLE_INDEPENDENT_OK`, `SOURCE_AUDIT_OK`, `INDEPENDENT_0098_OK`, 10 amp tests, playback fixtures, 14 drain fixtures, FM tests and `PREDEPLOY_0098_OK` passed. Restored omitted Codex audits and four regression tests. Repaired 0098 hashes unchanged. SPI hashes unchanged. No card write, rebuild, transmit or car observation. Repeat 0097: no. See `linux-zcd/docs/0098-logo-mute.md`.

**0098 amplifier lifecycle review 2026-12-27** Offline only. Independent audit `AMP_LIFECYCLE_INDEPENDENT_OK`. Existing `INDEPENDENT_0098_OK` and `SOURCE_AUDIT_OK` still passed. Codex comparison audits also passed and were not treated as proof. Repaired 0098 hashes unchanged. SPI hashes unchanged. No SD access, rebuild, deployment or car observation. Repeat 0097: no. See `linux-zcd/docs/0098-amp-lifecycle.md`.

**0098 drain repair 2026-12-27** Offline only. Independent firmware audits `INDEPENDENT_0098_OK` and `SOURCE_AUDIT_OK`. Mute, PE2, V7.33 and shared-mute audits passed. Player fixtures 7, drain fixtures 14, FM 3, return-reader 6. ARM compile PASS. Repaired initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes), player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Previous archive preserved. `PREDEPLOY_0098_OK`, unpacked 10861216. SPI hashes unchanged. No card access or car observation. Repeat 0097: no.

**0098 shared path review** Offline ARM compile, seven player tests, eleven simulated target drain cases and the saved 0097 source audit passed. Both SPI backup hashes unchanged. No image rebuild, installation, boot magic read or car test. Do not repeat 0097. See linux-zcd/docs/0098-shared-path-review.md.

**0098 offline playback and FM repair 2026-12-27** Offline only. Independent 0097 replay: two NOT HEARD taps, separate PID watches, both `regression=1`, drain UNKNOWN. FM first window SYSTEM1 `0x11` RSSI 101; after standby SYSTEM1 `0x21` and `0x4A=0x30`; gain 7 did not restore RX. MCU 0097 replay 2339 clock frames. 0096 replay 4955 mixed frames. 0095 replay 33 clock frames. Player fixtures 7, FM 3, return-reader 6, 0096/0097 menu and playback suites, AuxDevice, factory and PE2 audits passed. `PREDEPLOY_0098_OK`, unpacked 10852808. No card access or car observation. Repeat 0097: no.


**0097 owner confirmation and log review** ZCD7106-20261226-0097 installed archive C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B (5006366 bytes). Boot magic not rechecked on return. AUDIO twice NOT HEARD. WLTW 106.7 RSSI 101 stereo PASS, Linux FM silent per Abe, factory speakers work. Second FM window invalid after standby. SD PASS and results saved. No repeat. Offline 31 menu/playback, 6 reader and 3 FM tests passed. Staging fragment checked. No full rebuild.

**0097 return 2026-12-27** Read-only return. Disk 0 and Disk 1 confirmed. p2 unchanged. p3 `A86A03FFD2E8E7C28C46B49401152D4826A71C0801EE35DB30282ABB8940FD46`. Boot magic unread. AUDIO twice, both NOT HEARD. Native watcher RUNNING progress, incomplete frame counts. MCU 2339 `0x12` only. FM reception PASS, Linux FM cabin FAIL. SD PASS. FINISH and SD SAVE OK. Card not written. Repeat: no.

**0097 independent MCU history verification 2026-12-27** Offline only. Independent 0096 reconstruction: 4955 frames, 0 bad checksums, 1540/1540 0x13 matches. Codex history fixtures passed. Save-child mock, RAM host tests, finish SAFE TO REMOVE and factory reboot hold passed. ARM compile with warnings as errors passed. Offline save-repair candidate `PREDEPLOY_0097_OK`, unpacked 10820805, initramfs `4D3F6B04BC9FD4DBCCBF4CCF601AD3C710DF332D51E7319B7C6521BF9730A3E7`. Installed and previous repair hashes unchanged. No card access or car observation. Repeat: no. Last car result 0096 NOT HEARD.

**0097 pre-trip receive review** Host only. 0096 replay 4955 frames, 1540/1540 testable 0x13 predecessor matches. Three Python tests passed. Mock save-child failures, retry and success passed. ARM object compiled with warnings as errors. No new package. Last car result 0096 NOT HEARD.

**0097 independent Cursor verification 2026-12-27** Offline only. Speaker audit and independent DTB decode passed on saved p2. Five return-reader tests passed. 0096 replay: NOT HEARD, exit 0, no native capture, PE2 7/0/0. Playback/menu tests 49. MCU replay 8. Audio unit suites and firmware audits passed with the SPI backup mounted. Repair `PREDEPLOY_0097_OK`, unpacked 10820805. Tracked logs: 316 PE_DAT bit-2-clear records. No card access or car observation. Repeat: no.

**0097 public hardware comparison** No physical test or rebuild. Host AuxDevice protocol tests, five return-reader tests and whole-tree saved-image GPIO audit passed. No repeat of 0096.

**0097 GPIO ownership review** PC only. Whole-tree GPIO audit passed against the saved 0097 p2. Five return-reader tests passed. Saved 0096 replay recovered NOT HEARD, exit 0, no native capture, PE2 7/0/0. 0073 logged DAC 63 and HP 58 before a silent beep without the later restore evidence. No repeat or gain increase.

**0097 independent Codex review 2026-12-27** Offline only. Original mute/enable files matched `89f9a51`. Mute-enable tests 8. Factory-Linux enable tests 7. Unpatched helper failed both new observer fixtures; repaired helper passed them. Independent kernel/DTB inspection matched the installed hashes and the claimed offsets. Playback/menu tests 31: 0096 playback 15, 0097 playback 11, 0097 menu 5. Audio tests 51 with the SPI backup mounted. `PREDEPLOY_0097_OK` on the repaired package, unpacked 10820805. Installed initramfs remains `C61A6789…7884B`. Offline candidate initramfs `079545A6…CE711` (5006073 bytes). No card access, transmit, GPIO write, gain change or car observation. Repeat: no.

**0097 saved image review 2026-12-27** Offline PC review only. ZCD7106-20261226-0097 saved p2 536870912 bytes SHA256 8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C, initramfs 5006366 bytes C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B. Boot magic eGON.BT0 from installation log. No new build or car observation. Two fixtures failed before repair. All 31 playback/menu and 51 audio tests passed after repair plus saved kernel/DT audit. No hardware access. Do not repeat 0096.

**0097 install 2026-12-27** Abe approved the verified 0097 Disk 1 write. Disk 0 `SDDPTQD-1T00-1124-WD` NVMe 1024209543168 boot. Disk 1 Realtek PCIE Card Reader SCSI 127865454592. Precheck p2 `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`, p3 `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Wrote p2 offset 8912896 size 536870912 and FAT boot script. Readback and live p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B`. Live helper `4DF00E6328B4E7C36C796025038504359B5915529B51488B8994731627D311F5`. Live PCM watcher `75D352C0A3AE4CE82C5C76FDF87D68CA05F441DE6C46AFD8E4EA4DD669E3CAD6`. Flag `ZCD7106-20261226-0097`. FAT script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B`. Card ejected. `D:` gone. SPI hash unchanged. Radio test not run. Gain unchanged. Repeat: no identical 0096 AUDIO rerun. Do not raise gain. Do not send MCU commands.

**0097 predeploy recheck 2026-12-27** `host-0097-ram.sh` against `output/0097-staging` printed `PASS host_0097_ram unpacked=10820199` and `PREDEPLOY_0097_OK`. Staging hashes unchanged: initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes), boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). Original 0097 archive still `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989`. Both SPI backups remained `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No physical radio test, card access, transmit, GPIO write, gain change or new hearing result. Repeat: no.

**Factory versus Linux enable checklist 2026-12-27** `audit_factory_linux_enable.py` passed against the extracted firmware, SPI backup, V7.33 ELF, and saved 0093/0096 logs. Factory-Linux enable tests 7. Mute-enable tests 8. Confirmed first-open ioctl 1, record-10 source store, LINE IN `0x96`/`0x97`, V7.33 `0x9F` update path, 0093 menu ACKs, and 0096 RX with no host mute/enable frames. 0093 and 0096 remain NOT HEARD. No SD access, transmit, GPIO write, gain change or new hearing result. Repeat: no.

**Mute and enable decode 2026-12-27** `audit_mute_enable.py` passed against the extracted firmware and SPI backup. Mute-enable tests 8. Confirmed 73 app mute immediates, record-10 lookup, AuxDevice ioctl 2 stub, UI 0 byte `0x3F`, speaker max-attenuation bytes, LINE IN `0x96`/`0x97`, and `SelMuteflag=1`. No SD access, transmit, GPIO write, gain change or new hearing result. Repeat: no.

**Audio finish review 2026-12-27** `audit_audio_finish.py` passed against the SPI backup, `audio.drv`, the suniv codec source and the saved 0096 logs. Audio-finish tests 4. Factory audio tests 4. Power-pair tests 4. Confirmed `audio_para.method=1`, switch On equals bits 26/27 set, and 0096 `lmute=1` with switch On. 0084 silent second tone remains the held-`0xCC068614` counterexample. No SD access, transmit, GPIO write, gain change or new hearing result. Repeat: no.

**Power-pair review 2026-12-26** Independent disassembly confirmed the PE2 and `0x99`/`0x9A` order, the source `0x43` wake skip, and the `0x19` phone-name path. The 1024 wake combinations matched. `audit_power_pair.py` passed. Power-pair tests 4, including 14 instruction mutations. Amp-trace tests 6. Volume cases 640. Standby tests 5. Factory audio tests 4. Display tests 4. Gain tests 4. The saved 0096 capture was recounted: 4955 frames, two `0x19`, no `0x99` or `0x9A`. The claimed total of 27 unit tests was not a single suite in these commits. 0097 was not rebuilt. No SD access, transmit, GPIO write or gain change. Repeat: no.

**Offline 0x99 and 0x9A review** 27 unit tests passed including 14 negative instruction mutations in the new power-pair suite. The two wake comparisons matched 1024 synthetic combinations, PE2 replay matched 37 seeds in four phases, and 640 volume cases passed. Saved 0096 audio/FM and normal-gain audits passed. No new image or car test. No SD access, TX or hardware changes.

**Amplifier trace review 2026-12-26** Independent disassembly and a separate 640-case walk matched the volume-step traces. `audit_volume_edges.py` reported 640 cases. `audit_shared_mute.py` passed against the SPI backup and the saved 0096 folder. Amp-trace tests 6, including a changed compare and the init enable request. Factory audio, standby, display, gain, MCU frame and replay checks passed. 0097 playback tests 9, menu tests 5, gain tests 4, mock player tests 5. The tail audit still passed. 0097 was not rebuilt. Current offline hashes remain initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes) and boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). No SD access, transmit, gain change or hearing result. Repeat: no.

**Factory volume and standby trace** Offline replay of 640 volume cases passed. All nine in-memory changes to relevant instructions were rejected. Thirteen audio, standby and display tests passed. PE2 matched 37 seeds in each of four phases. Saved 0096 AuxDevice restore evidence rechecked. No SD access, transmit, image build, gain change or new hearing result.

**0097 drain review 2026-12-26** Preserved 0096 `AE00B179…B795` and original 0097 `FD12F0ED…F989` passed the tail audit before the rebuild. Both live settings chains, the restore gate, desktop enable init and the separate `0xC270` write passed `audit_normal_gain.py`. Host mock player tests 5. Playback tests 9. Menu tests 5. Gain tests 4, including saved restore gate 0. MCU replay 1. 0096 menu 8, playback 15, aux-restore 10. Factory audio, standby, display, UART, startup, V7.33, D0 and 9B/A4 audits passed. `PREDEPLOY_0097_OK`. Rebuilt initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes). Boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). Packaged `tinyplay` unchanged. No physical radio test. Do not repeat 0096. Gain unchanged. Repeat: no.

**Offline amplifier review** Offline shared-mute audit passed against original SPI and saved 0096 audio/FM logs. Four in-memory instruction mutations rejected across desktop, app_root, FM and V7.33. Nine factory audio and standby unit tests passed. PE2 replay matched all four phases for 37 seeds each. No new build, SD access, hardware test or transmission.

**Offline playback review after 0097** Original 0096 AE00B179… and 0097 FD12F0ED… archives passed the offline tail audit. Both live settings chains and initialized desktop DATA passed audit_normal_gain.py. Updated watcher compiled for host and static ARM with warnings as errors. 7 playback and 5 menu tests passed, including wrong PID, malformed appl_ptr and transient XRUN through close. No new image, boot, hearing result, SD access or hardware commands. Original 0097 hashes and 0096 NOT HEARD stand.

**0097 offline 2026-12-26** Independent settings, ARM mapping, MCU replay and diagnostic tests passed. 0096 menu tests 8, playback tests 15, aux-restore tests 10. 0097 menu tests 5, playback tests 5, gain tests 4 including six negative settings corruptions, MCU replay 1. Factory audio, codec startup, standby, display, UART, V7.33, D0 and 9B/A4 audits passed. `PREDEPLOY_0097_OK`. Initramfs `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` (5005539 bytes). Boot script `9D9292E3A672F3C68C17FB771DCD6DC3ABE5DD3A2AFC7704234CFAB6D7F5581C` (19434 bytes). No physical radio test. Do not repeat the 0096 AUDIO test. Gain unchanged.


**0096 return and factory gain audit** 0096 saved return only. menu.log lines 572-575 recorded functional PASS for the diagnostic and FAIL for hearing. Lines 18395-18398 later replaced it with OBSERVE/UNKNOWN. Five SETUP polls then one RUNNING pointer 292 and exit 0. The register interval was closed to closed. Local b45e7c7 passed 35 host tests including simulated 292 to 391, stalled, closed, wrong owner, and preservation of both hearing answers. 14a3aec passed on both settings copies, all 61 default inputs and six in-memory corruptions of the FAT copy, directory and header. Unchanged local initramfs AE00B17917CA6AEFB5F681AC78F78D477E9142961B1AA73BA00B56512081B795 and boot script B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B. No new build or physical test.

**0096 return 2026-12-26** Read-only card return after the 0096 radio boot. Abe marked AUDIO NOT HEARD. Cabin sound FAIL stands. p2 unchanged. p3 `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Do not repeat this same AUDIO test. Do not raise gain.

**0096 playback and gain review 2026-12-26** Independently reproduced the stale ACTIVE defect on helper `B4748163`: closed PCM plus cached `ACTIVE 200` reported `pcm_playback=ACTIVE`. The repaired helper reported `UNCONFIRMED`. Playback tests 15, menu tests 8, aux-restore tests 10. Factory audio audit, codec startup audit, standby, display, UART, startup, V7.33, D0 and 9B/A4 audits passed. `PREDEPLOY_0096_OK`. Initramfs `AE00B17917CA6AEFB5F681AC78F78D477E9142961B1AA73BA00B56512081B795` (4728997 bytes). Boot script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B` (19434 bytes). No physical radio test. Gain unchanged.

**Offline review 2026-12-26** Independent D0/9B/A4 audit passed, including three negative checks. 0096 hashes are unchanged. No hardware test and no requested repeat.

Engineering test history for this 7023B radio. Times are America/New_York (ET). Logs stay at the paths named here. Do not repeat a finished test unless this file says the experiment may be repeated.

A register write or a matching framebuffer checksum is not a glass, cabin, or wiring result. Abe's observation is the physical result when it was recorded.

## How to read this file

- **Repeat: no** means the result is already in hand.
- **Repeat: only if a new fact changes the test** means a later approved image may reuse the same hardware, with a different question.
- Checksums are SHA-256 unless the entry names an eGON checksum.

## Workspace and identity

The Cursor workspace is `C:\Users\School\Documents\Android-auto`. That folder is not itself a git repository. It holds several worktrees. See `AI_ENGINEERING_HANDOFF.md`.

This unit: faceplate 7023B, platform `ZCD7106-6925C-V2.0`, MCU string `V129.49`, firmware timestamp `2021.10.22 19:35:21`. Nearby 7012B/7018B/7023B dumps are different units.

## USB, menus, and passwords

### USB-00

- Purpose: decide whether the front USB-A can be joined to the PC.
- Expected: a safe cable and a mode Windows can see.
- Actual: no such cable. The socket is a USB-A host and sources 5 V. An A-to-A cable joins two 5 V rails. FEL VBUS is unmeasured.
- Repeat: no. Leave the port unplugged from the PC.
- Evidence: `wt-drm29-da59/7023B-AndroidAuto/TEST_RESULTS.md`, `RESEARCH.md`.

### USB-01 and USB-02

- Laptop USB baseline on 14 Dec 2026. No `1F3A:EFE8`. `Watch-UsbDevices.ps1` first run failed on a missing `Data` property.
- Evidence: `usb-baseline/baseline-20261214-160533.json`.
- Repeat: no, unless a later FEL session is separately approved.

### PW-01

- 1234 opens logo selection. 1617, 8800, and 3368 close the dialog. Product Info hold does nothing. Factory Default is a reset confirmation and was not confirmed.
- Repeat: no. Stop password guessing.
- Evidence: `DEVICE_PROFILE.md`.

## RAW, DMP, and early DRAM

### RAW01-20261214A

- SHA-256 `bb44ba150682b72f8b4da3cba35f35e0aeb341fbaa596a09a0c47057a7bc06c4`, eGON `5E3B833B`, 16384 bytes.
- Purpose: SRAM SD boot and raw sector writes.
- Actual: front slot is BootROM SDC0. Sector 1600 held the RAW01 record. Sector 1601 stayed empty.
- Repeat: no.

### RAW02-20261214A

- SHA-256 `c9b5c22bb35736ff39d74675f7a3d2158eef39ceedb4d1d447bd1a27397badf8`, eGON `CE6A2D7F`, 4608 bytes.
- Actual: sectors 1700 and 1701 both `STAGE_07` pass. Second SRAM baseline.
- Repeat: no.

### RAW03

- eGON `2CE01DCC`, 6656 bytes.
- Actual: MIDR `0x41069265`. SPI JEDEC `1C 70 17`, 8 MB. DRAM was entered and did not return.
- Repeat: no.

### DMP01

- eGON `36E99CF9`. Read SPI twice into FAT files `SPI-A.BIN` and `SPI-B.BIN`.
- First incomplete read SHA-256 `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84`. Tail from `0x786400` was still `0xA5`. That file is not the recovery image.
- Completed pair later hashed to `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.
- Repeat: no. Do not re-read SPI unless Abe approves a named read.

### DRM01, DRM02, DRM03

- DRM01 stopped at the DDR/SDR type scan.
- DRM02 moved DDLYR from `0x00090900` to `0x00090901`. Bit 0 stayed set on all 8 pipes.
- DRM03 completed factory clocks: CPU 408 MHz, AHB 204 MHz, APB 102 MHz, peripheral 816 MHz. SD writes survived. Timer counted. DDLYR bit 0 still stuck.
- Repeat: no.

### DRM04-20261215A

- eGON `F1EDCA8A`, length 12288.
- DRAM initialized: 64 MB, DDR, column 10, row 13, 0 mismatches. Clocks stayed at the factory values.
- Glass: backlight on. Programmed white backcolor was not a confirmed scanned color.
- Repeat: no. DRAM bring-up is finished.

## SRAM display series DRM05 through DRM33

Published notes: `wt-gh-findings-e179/7023B-AndroidAuto/TEST_RESULTS.md`. Later car reads: `internal/drm29-car-read.md` through `internal/drm33-drm10-replay.md`.

Locked clock after DRM10: video PLL `0x81002C03`, read back `0x91002C03`, divider 8, vertical `0x042A0021`. DRM10 held steady color bars. That is the last SRAM image whose glass matched the intended bars.

| Build | What Abe / the glass showed | Log result | Repeat |
|---|---|---|---|
| DRM05 | Backlight | Bars in memory `0xF800F800` | no |
| DRM06 | On-screen log not seen | TCON clock still 1× PLL | no |
| DRM07 | Black, no backlight | Program never reached the lamp | no |
| DRM08 | Rolling color bars | 525-line field, about 33.75 MHz | no |
| DRM09 | Picture still rolled | 533-line field, 3.00 MHz dot clock | no |
| DRM10 | Steady bars | PLL locked, FIFO clear | no |
| DRM11 | Not run | Replaced before the car | no |
| DRM12 | Glass kept picture 1 | SCREEN 1–8 logged | no |
| DRM13 | Glass kept the earlier console | Eight pictures logged | no |
| DRM14 | Glass kept the first picture | Eight numbers logged | no |
| DRM15 | Blue flash, then the earlier picture | Eight stages logged | no |
| DRM16 | Blue and half white | FIFO underflow after engine restart | no |
| DRM17 | Blue and white | Memory changed; FIFO clear | no |
| DRM18 | Blue and white | Write-back did not capture a frame | no |
| DRM19 | No separate visit | Byte-address trial counted with DRM18 | no |
| DRM20 | Cyan and pink bands, no letters | Text frame correct in memory | no |
| DRM21 | Same bands | Text frame correct in memory | no |
| DRM22 | Blue and white | Four frames correct, FIFO clear | no |
| DRM23 | Not run | Replaced before a car visit | no |
| DRM24 | Black, backlight on | Second stage entered 2036 bytes early | no |
| DRM25 | Black, solid white, flicker, solid white | Picture 4 clean white; later FIFO stuck `0x91370000` | no |
| DRM26 | Not written | Pack stores ELF entry | no |
| DRM27 | Not run | Replaced before a car visit | no |
| DRM28 | Brief white, then vertical split: pale pink left, blue right. No letters, no bars | Entry `0x80000000`. FIFO set after the first sample | no |
| DRM29 | Vertical split: pink/purple left, blue right. No letters, no bars | DRAM gate held. Framebuffers differed | no |
| DRM30 | Blue field, darker horizontal band, purple top. Not red, not bars | Red and bars frames differed in memory | no |
| DRM31 | Same blue field and band | Cache off. Frames still differed | no |
| DRM32 | Same blue field and band | DRM10 register order copied. Glass did not follow DRAM | no |
| DRM33 | DRM10 replay, id patched | Six bytes differ from DRM10. Car glass result for this replay is not restated here beyond the log that DRM10 sequence ran | no, unless a later note records a new glass result |

Display discrepancy to keep: after DRM10, several images put the intended pixels in DRAM while Abe saw a different picture on the LCD. Linux later showed a usable console. Do not reopen the SRAM glass series.

## FEL, Bluetooth listen, and SPI recovery

### FEL stub and FEL34-20261216A

- Public stub `fel-sdboot.sunxi` SHA-256 `2ccec08a026840571f3804671ba72afae840db27112a43f2b1f122075bc808bc`.
- FEL34 eGON `3F3EB057`, length 3584. Card record LBA 1560: SCTLR `0x00052078`, entry `0xFFFF0020`.
- PC never saw `1F3A:EFE8`. Front USB-A stayed unplugged.
- Repeat: no, until VBUS is measured and Abe approves a named FEL cable plan.
- Evidence: `wt-drm29-da59/7023B-AndroidAuto/sdcard/diag/fel34-read.txt`, `internal/spi-password-usb-fel.md`.

### BT35-20261216A

- SHA-256 `F500DFFB5A91D0A6284AADC5FC35981BBE8C1F5C15F166DD866F2147D4356A48`, eGON `C703F5ED`, length 5120.
- Written after FEL34. A later Bluetooth HCI result from this SRAM image is not in the Linux 0081 logs. Treat the BT35 car outcome as UNKNOWN unless a later note records it.
- Repeat: no. Linux 0081 already observed no Bluetooth controller.

### SPIREC-20261216A

- Purpose: restore the original 8 MB SPI image after an interrupted update left a black screen.
- Original hash `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.
- Abe said the recovery worked. Sector 2000 stage 15 matched that hash. Radio came back.
- Repeat: only if the SPI chip is damaged again and Abe approves that named recovery. Do not write SPI for development.
- Evidence: `wt-gh-linux-da59/7023B-AndroidAuto/SPI_RECOVERY.md`, `internal/spirec-20261216.md`.

### MP5-CUSTOM-0001

- 16-byte version-string patch. Payload SHA-256 `7C1FA936B8EC7142ECA313DFA58F4B6CBE274386A9F929654C54490F679FCADA`.
- An `ePDKv100.img` package was prepared. This is not the running SPI image. Current recovery image remains the original hash.
- Repeat: no. Do not flash a custom MP5 package unless Abe asks.

## Linux bring-up, 19–21 Dec 2026

Images are 612893184 bytes. Kernel command line uses `root=/dev/mmcblk0p2`. SD stays 400 kHz, 1-bit. Patch `0064` kept that clock after 25 MHz / 4-bit failed partition scan.

Write logs: `f1c200s-linux-zcd/output/write-sdcard-00xx.log`. Card extracts: `f1c200s-linux-zcd/output/card-read/extract-00xx`. Published 0072–0074 logs: `wt-gh-linux-da59/7023B-AndroidAuto/linux-zcd/logs/`.

| Build | SHA-256 | Purpose and result | Repeat |
|---|---|---|---|
| 0065 `ZCD7106-20261219-0065` | `B6C2B89C74D9F16923D4A0A6419E0EE898C76288E30A5529FB895F9A0E325AF6` | Early ZCD Linux image. Write log exists. Detailed Abe notes for this build are not restated in the later diagnostic reports. | no |
| 0066 `ZCD7106-20261219-0066` | `F111014C3F64DE89A9EB0C9F77DDC3DC8B16FBF224CCDCEE895542E862A0F9E6` | Early Linux boot. Extract `extract-0066` exists. | no |
| 0068 `ZCD7106-20261220-0068` | `D630532380F06CC72677B6FF9ACD2D1D3256528061CF295394F124ECF9CD2796` | Linux booted. `extract-0068/messages` shows ARM926 and kernel 6.18.42. Device-tree model string still said Lctech Pi. | no |
| 0069 | `7A4B7BBB29AE30936CCAD0EFA717A9C5288EA927817747D41D5D64FACA7AA1A9` | Resistive-touch bring-up series. | no |
| 0070 | `0546EEFE4DC7FB052B12580B1D6C473DA986275CB757AA08340B2E08FD615023` | Touch IRQ after open. | no |
| 0071 | `43E3D26EDC6D35AD844A6845239D64A687B3293555CDEE83188DCE9998F3465E` | RTP device present. `TP_EN` left clear. Touch did not work yet. I2C scan saw address `0x10`. | no |
| 0072 | `47004C90ABE9BE55A44E531716CA354375B19E1893D0340D0283E9BCD2F1D1E6` | Set `TP_EN`. Touch worked and stayed slow. | no |
| 0073 | `D972CBB471F8E02DFDF5464B34EFA4790B698871D2484BEB85D0ADA1B0D0BED3` | Tone played in the log. Cabin silent. Neither knob registered because pinctrl already claimed the pins. UART2 streamed `e3 64`. | no |
| 0074 `ZCD7106-20261221-0074` | `7580E60F12668E6D2247320CB445F269B22F0B73ED884D3B187CFF2B7F71C4EE` | Last full LEHU image. Abe: system on, no sound, touch very slow, Settings 1–2 minutes. Codec headphone path powered (`OM_DACA=0xCCE0803A`). Cabin silent. LEHU started at 569 s. Phone USB connected, then babble. | no |
| 0075 `ZCD7106-20261221-0075` | `763CBC1A367D905A075CCB8F3D2900A3971FA4EA2AD75275B76618D5812E31A4` | Listen-only pin diagnostic. DIAG DONE 246 s. Volume knob PF4/PF5 worked, 147 `REL_WHEEL` steps. Touch captured. PE9/PE10 silent. Buttons silent. PE11 stayed 0. UART2 1234 bytes, mostly `e3`. | no |
| 0076 | `A4EEEDBC1AD033E3D97D53034105D9EF2F4E11585C91446B3615D13944E6409C` | Abe saw the prompt list twice. DIAG DONE never appeared. Log stopped at `TP_DATA=0x00000E3E`. Hang before event lookup finished. | no |
| 0077 | `71C10948AF4D98F0B8B624BDA7E33F4177B10B7A8BB5D7A4D7E358E4074BDD9F` | Built, never written. Same broken lookup as 0076. | no |
| 0078 | `754FABC3FE65D97E840F1ABF8B1DE44EB127F9D389E6638E0E972B2EC2281E11` | Built, not written. Direct event opens, countdown prompts. | no |
| 0079 | `1ED5CE56F4F0F5071A5F9EEA79F62145EF7BD1F9E42C3770471A368F2A10D17E` | DIAG DONE 539 s. Buttons, second knob, PE11 silent. Camera: no hsync lock. UART2 26197 timestamped bytes, mostly `e3 66`. | no |
| 0080 | `0DCBBB5B892788DE622D77859443FFF6DC7ADF3399309C9EA917DC54DF94C931` | DIAG DONE 397 s. Abe saw a camera image. Log still said no hsync lock. PE11 stayed 0. Second-knob steps moved the volume knob. UART2 3531 bytes, 0 `55 AA` frames. | no. Do not send Abe to rerun 0080. |
| 0081 `ZCD7106-20261221-0081` | `6C5B1FCB3A773019FE04AF8F0CAC68F73DCD3F8C43FAAB3ADD9997A847A874AD` | Reusable runner. Loads `D:\zcd-tests.conf`. DIAG DONE 555 s. Buttons, second knob, wheel, reverse PE11 silent. Tone played in the log. Abe heard no tone. Mixer headphone path stayed off and `OM_DACA` stayed 0. That audio result is inconclusive. It is not an amplifier or MCU failure. CAR-KIT Bluetooth was available. Linux saw only USB host and no HCI. Camera 5 frames, still no hsync lock. UART2 7956 bytes, 0 `55 AA`. | no. Do not send Abe to rerun 0081. |

Kernel and DTB from 0076 onward: `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`, DTB `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`.

## 0081 step marks

From `extract-0081/diag-marks.log`:

- Wait 166–182 s
- Forward 183–197 s
- Back 198–213 s
- Light 214–228 s
- Knob button 229–243 s
- Second knob right 244–258 s
- Second knob left 260–274 s
- Other front button 275–289 s
- Tone 290–336 s
- Bluetooth 338–353 s
- Wheel left 354–368 s
- Wheel right 369–427 s
- Reverse 428–443 s
- Camera 501–538 s

Tone, right-wheel, and the gap before camera ran longer than 5 seconds. DIAG DONE was still reached.

## Display discrepancies to keep

- DRM04 programmed a white backcolor. Abe saw backlight, not a confirmed scanned white.
- DRM12–DRM15 logged later pictures. The glass kept an earlier picture.
- DRM16–DRM22 put correct frames in DRAM. Abe saw blue, white, cyan, or pink bands, not the drawn frame.
- DRM25 picture 4 was a clean white. Later pictures underflowed.
- DRM28–DRM32 logged red, bars, or white in DRAM. Abe saw splits or a blue field with a band.
- 0080: log said no hsync lock. Abe saw a camera picture.
- 0081: camera preview ran. Abe's cabin observation for that camera step is not separately recorded beyond the log.

## Failed approaches

- Front USB-A to the PC.
- Password guessing.
- Incomplete SPI-A as a recovery image.
- Writing Lctech `sdcard.img` to this radio.
- Installing forum or seller MP5/MCU files. Offline analysis of a relevant file is allowed. Installation of unverified firmware is not.
- SRAM display experiments after DRM10 as a way to get a matching glass picture.
- 0076 event lookup that hung the diagnostic.
- Repeating GPIO/KEYADC/PE9/PE10/PE11 watches after 0075, 0079, 0080, and 0081.
- Treating FW Update MCU as a backup tool.
- Treating `READ` in the MCU update protocol as a flash dump.
- Writing an ext4 root with `debugfs` and trusting a readback of the unreplayed image. The post-install boot replayed the old journal and truncated the runner.
- Treating USB VID `05D6` as JieLi.
- ESP32 `bt on` on this radio.

## Current card

Checked 2026-12-22 2:29 PM ET. Card is in the Realtek reader. `D:` mounted. Kernel and boot DTB still match 0081. Diagnostic revision is `ZCD7106-20261222-0082`. FAT runner still `1BABE0A5FA551BDBF5C53B8EED7B9BDF02F1DBD9BD6C06E15A5E7CCFABA1BF94`. Live p2 after the boot `880653085CDB57561F24B2E2F14BAF80A72E82BE2689315B55BF08CE25585934`. Card was not rewritten. Card is not ejected. Safe to remove: no. See `PROJECT_STATE.md`.

## Offline MCU decode, 22 Dec 2026

### OFFLINE-MCU-20261222

- Purpose: decode saved UART2 logs against factory `uart_com.drv` and `key_ic.drv`, and name factory commands for keys, reverse, mute, FM, and wheel.
- Actual: zero `55 AA` frames. `e3 66` is not that protocol under invert, bit-reverse, nibble swap, or XOR `0x55`/`0xAA`. 0081 mode bytes stay `06`/`86` through button windows, then switch to `26`/`A6` at 323.48 s during the tone window. Keys arrive as MCU receive `0x13` / event `0x1A`. Volume code sends host `0x83` and `0x84`. FM is TWI0. Reverse and wheel have no named MCU UART command. No bytes were sent. Card was not written.
- Repeat: only if a new extract or a new saved capture appears.
- Evidence: `MCU_REVERSE_ENGINEERING.md`, `internal/zcd7106-mcu-offline-decode.md`, `extract-0081/uart2-ts.log`.

### OFFLINE-MCU-20261222B

- Purpose: continue factory protocol decode, independent Bluetooth processor path, and read-only MCU extraction research after Abe's 1:03 AM ET corrections.
- Actual: `uart_com` `MOpen` selects UART0/1/2 from the port argument. Factory open constant still unrecovered. GET_SYS_STATE uses callback `+0x704` on `0xE1F00000`. Factory Bluetooth opens `UART_COM` and uses ioctl 9/10/11. `usb_host0` `HSNPLK` I2C check reconfirmed. Saved UART2 logs still have 0 `55 AA` and 0 `AA 55`. Listen-only classifier written. No bytes were sent. Card was not written. No donor firmware was installed.
- Repeat: only if a new extract or a new saved capture appears.
- Evidence: `MCU_REVERSE_ENGINEERING.md`, `internal/zcd7106-mcu-offline-decode.md`, `f1c200s-linux-zcd/tools/uart-listen-decode.py`.

### OFFLINE-MCU-20261222C

- Purpose: reclassify 0081 audio, trace `UART_COM` `MOpen` callers, GET_SYS_STATE `+0x704`, Bluetooth ioctl 9/10/11, and factory audio init. Prepare a passive capture plan and a corrected audio diagnostic for review.
- Actual: 0081 audio is inconclusive. Userspace `UART_COM` opens do not pass the UART index. Default baud is 115200. GET_SYS_STATE ioctl is still unnamed. Bluetooth ioctl 9 returns the receive `0x14` mode byte. Factory `init` opens `b:\AUDIO\CTRL` after loading `audio.drv`. A FAT-only change cannot enable the 0081 mixer. Nothing was deployed. Card was not written. No bytes were sent.
- Repeat: only if a new extract appears, or after Abe reviews the capture plan and the corrected diagnostic.
- Evidence: `MCU_REVERSE_ENGINEERING.md`, `internal/zcd7106-mcu-offline-decode.md`, `internal/zcd7106-passive-capture-plan.md`, `internal/zcd7106-corrected-audio-diag.md`.

### OFFLINE-AUDIO-20261222

- Purpose: complete the factory audio architecture investigation before any new SD image. IIS enable and use, PD7–PD11 versus LCD, `audio.drv` ioctls `0x2D`/`0x29`/`0x5C`, signal path, debug console, bench capture equipment.
- Actual: IIS is in the driver and pin table and is requested only if CHANGE_IF selects IIS. `MInit` stores codec interface 1. PD7–PD11 are LCD mux 2 while the panel is on. Ioctl `0x2D` is `CLOSE_DEV`, `0x29` is `CHANGE_IF`, `0x5C` is `GET_INTERFACE`. Play volume is PLAY ioctl `0x19`. `dsk_audio_if` ioctl 6 opens HDMI. `debugenable=0`. PF4 is debug TX and the volume knob. Bench procedure and equipment list written. 0074 was not repeated. No SD image was prepared. Card was not written. No bytes were sent.
- Repeat: only if a new extract appears. The architecture investigation is accepted.
- Evidence: `internal/zcd7106-factory-audio-architecture.md`, `HARDWARE_MAP.md`, `internal/zcd7106-passive-capture-plan.md`.

### BENCH-HOLD-20261222

- Purpose: prepare one original-firmware bench session after the accepted audio architecture investigation. Pause speculative research and SD image development.
- Actual: No motherboard photograph is on file. Equipment list, connection diagrams, and exact capture procedure were not written. Session hold records required captures, photograph shot list, electrical checks before any connection, and the MCU extraction hold. Card hashes rechecked 1:32 AM ET and still match 0081. SPI backups unchanged. Card was not written. No bytes were sent. No SD image was prepared.
- Repeat: after motherboard photographs arrive. Then verify levels and pins before connecting equipment.
- Evidence: `docs/zcd7106-original-firmware-bench-session.md`, `internal/zcd7106-bench-session-hold.md`.

### HOST-0081-EXT-20261222

- Purpose: resume software development and extend the existing 0081 diagnostic application. Do not create a new diagnostic framework.
- Actual: Listen-only MCU parser and host tests passed. Saved 0081 UART2 still has 0 `55 AA` frames and 819 `e3 66` pairs. 0081 USB observe has no AOAP id. Card DTB caps mmc0 at 400 kHz and 1-bit. Runner source now accepts usb, uart, mcu, audio, fm, mmc, and mem steps and can load helpers from FAT after that runner is installed. FAT staging is in `output/diag-fat/`. Card was not written. No bytes were sent. No car trip.
- Repeat: host tests after parser or runner changes. Do not rerun 0081.
- Evidence: `f1c200s-linux-zcd/tools/host-tests.py`, `f1c200s-linux-zcd/tools/mcu/`, `docs/zcd7106-0081-diagnostic-extension.md`.

### INSTALL-0081-RUNNER-20261222

- Purpose: install the approved extended 0081 runner without rewriting the whole SD image. Preserve previous results. Do not schedule a car test only because the runner changed.
- Actual: Abe approved the write at 1:44 AM ET. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader. Precheck p2 hash matched the original dump `3C44BB5F3A8EB3F4A34E6D5E007CF25C07196741C1F2BC80E70A302BFEC485BE`. Only p2 was written, then FAT files `zcd-tests.conf`, `zcd-runner.sh`, `usb-observe`, and `zcd-mcu-parse`. Readback p2 `9B273F832971AA8D95334F6F5C424C63CCFFDFA366DF474A14481F4229639897`. Independent live p2 hash matched at 2:03 AM ET. Boot magic `eGON.BT0`. `zImage` and DTB hashes unchanged. p3 hash `AB907107737DC9A0E5373004EBC777CDF399465261EBBB7DDBA003A25C1FBF79` still matches the 0081 log dump. SPI backups unchanged. No bytes were sent. No car trip.
- Repeat: no. Do not rerun 0081. Do not start a new car test only because this runner is installed.
- Evidence: `f1c200s-linux-zcd/output/install-0081-runner.log`, `f1c200s-linux-zcd/output/verify-0081-runner-install.log`.

### RUN-0081-EXT-20261222

- Purpose: read the card after Abe's physical test of the installed 0081 runner. Preserve results. Do not rewrite the card.
- Actual: 0081 kernel `#16` and OSTree `d1b98793…` booted. p2 journal recovery finished at 65 s. FAT helpers still match the install. Journal replay truncated p2 `S47board-probe` to the first 10931 bytes of the installed runner. `sh -n` fails with `Missing '))'`. The extended steps did not run. No `DIAG DONE`, no `diag-report.txt`, no new UART capture. `board-probe.log`, `diag-marks.log`, and UART files still match 0081. USB host enumerated high-speed device 2 at 242 s and device 3 at 283 s, then both disconnected. No VID/PID. No babble line in the saved log. Last kernel line is 302 s. SPI hash unchanged. Card was not written.
- Repeat: no for this failed runner boot. Do not rerun 0080 or 0081. A later approved install must commit the ext4 journal and syntax-check the runner before any car trip.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0081-ext/ANALYSIS.md`, `p3-0081-ext.ext4`, `p2-0081-ext-run.ext4`.

### REPAIR-0081R1-20261222

- Purpose: repair the 0081 deployment failure with a clean ext4 journal, a FAT launcher, and computer-side validation. Preserve the test list and previous results. Do not write SPI or MCU.
- Actual: Abe approved the repair at 2:30 AM ET. Pre-repair p2 hash `7ADDE53188A6C3224115BB7ABE640F2CA9539E57EF249575C10FAA6F638EB4FC`. Offline repair used `e2fsck`, a real mount, unmount, and a second check. Installed revision `ZCD7106-20261222-0081R1`. Live p2 hash `0B2E8389301795ED3BEC47556F56C78942F3259D7934157CAFAA899269918E3B`. Launcher 1157 bytes, hash `946F82D2BD1AB6B782B1C17D533A5EE8F4FD4FDF7F6AF14D30D281C9039F4391`. FAT runner hash `14AE71D426DA0060DD587A85D0D664F3657E620574759263496691C4F60DD8F6`. Test list hash unchanged `F13191F618B4ABED1F677BF258D8788C09C64708038FF6CFA3F39D9F6C04D717`. p3 hash unchanged `F068A7BA2ECF6EA2FBBDB6F70ED26BD885BD3B3CFF72A09FF05A723A55965D13`. `zImage` and DTB unchanged. Forced journal replay kept the launcher. Host flow, timeout, and isolation tests passed. SPI hash unchanged. No bytes were sent. Radio has not booted 0081R1.
- Repeat: no for this install. Do not rerun 0080 or 0081.
- Evidence: `f1c200s-linux-zcd/output/install-0081r1.log`, `p2-0081r1-live.ext4`, `p3-0081r1-live.ext4`, `tools/host-diag-flow.sh`, `tools/host-diag-timeout.sh`.

### RUN-0081R1-20261222

- Purpose: read the card after the 0081R1 radio boot. Preserve results. Do not rewrite the card.
- Actual: Kernel `#16` and OSTree `d1b98793…` booted. p2 mounted at 6.83 s. Launcher started at 154 s and executed the FAT runner. All 11 observe steps recorded `STEP OK`. `DIAG DONE ZCD7106-20261222-0081R1` at 326 s. Launcher still 1157 bytes and syntax-clean. Original 0081 logs unchanged. UART2 1811 bytes, 0 `55 AA`, 390 `e3 66`. UART0 two zero bytes. USB only root hub `1d6b:0002`. I2C bus 0 saw `0x10` and `0x44`. Headphone path still off, `OM_DACA=0`. `mmc0 ios missing`. No Linux HCI class. SPI hash unchanged. Card was not written. Abe's screen observation was not separately recorded.
- Repeat: no. Do not rerun 0080, 0081, or 0081R1. 0081R1 is the known-working diagnostic baseline.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0081r1-return/ANALYSIS.md`, `p2-0081r1-return.ext4`, `p3-0081r1-return.ext4`.

### OFFLINE-0081R1-DECODE-20261222

- Purpose: decode factory audio and FM I2C from extracted firmware, split the 326 s startup timeline, correct the missing SD clock diagnostic in source, and continue MCU offline analysis. Do not rewrite the card. Do not send I2C commands.
- Actual: No `PT2313`, `TM2313`, `TDA7313`, `RDA5807`, or `QN8035` strings in SPI or the extracted drivers. `AuxDevice.drv` opens `b:\BUS\TWI0` and writes 7-bit slave `0x44`. Bit-bang helper writes address byte `0x88` and has no callers. Command bytes match PT2313/TDA7313. `fm.drv` uses slave `0x10` with random 8-bit registers that match a QN8035-style map, not RDA5807 sequential access. 0081R1 timeline: kernel 0 s, p2 mount 6.83 s, p2 remount 114.31 s, p3 mount 121.55 s, launcher 154 s, tests 181–319 s, `DIAG DONE` 326 s. `mmc0 ios missing` because `CONFIG_DEBUG_FS` is off. Source observe now reads `mmc@1c0f000` bus-width and max-frequency. Host syntax, flow, timeout, and host-tests passed. UART2 still 1811 bytes, 0 `55 AA`, 390 `e3 66`, 389 aligned frames, 44 unique. SPI hash unchanged. Card hashes unchanged. Phone was not connected, so Android Auto was not tested.
- Repeat: no for 0081R1. Do not request another physical visit until a later approved image has a meaningful technical change.
- Evidence: extracted `AuxDevice.drv`, `fm.drv`, `app_config.fex`, `extract-0081r1-return/`, source `zcd-runner.sh` and `zcd-hw-observe`.

### HOST-0082-20261222

- Purpose: implement the Linux AuxDevice replacement, recover factory init bytes, prepare a controlled low-volume cabin test, stage SD clock work, remove diagnostic countdowns, and prepare source revision 0082. Do not write the card. Do not send I2C, codec, UART, SPI, or MCU bytes.
- Actual: Packed `AuxDevice.drv` defaults are volume 20, balance 15, fader 15, and the 40-byte volume table. Factory init writes `0x49 0x49 0x80 0xC0 0xA0 0xE0 0x67 0x77 0x13 0x67 0x77`. Low-volume test plan uses UI volume 5, chip `0x31`, after mute bytes `0x3F 0x9F 0xBF 0xDF 0xFF`. `zcd-aux` host tests passed. `--execute` refused without `ZCD_AUX_EXECUTE=1`. ARM helper built as ELF32 ARM. 0082 runner host flow and timeout tests passed. Countdown is 0. Baud windows are not repeated. Card hashes rechecked 1:56 PM ET and still match 0081R1. SPI hash unchanged. No bytes were sent. No car trip.
- Repeat: host tests after driver or runner changes. Abe later approved the verified 0082 bytes at 2:01 PM ET. Do not rerun 0081R1.
- Evidence: `f1c200s-linux-zcd/tools/audio/`, `f1c200s-linux-zcd/docs/zcd7106-0082-audio-playback.md`, `f1c200s-linux-zcd/patches/linux-lctech/0082-zcd7106-mmc0-1bit-clock-stages.md`.

### INSTALL-0082-20261222

- Purpose: build, validate, and install diagnostic revision 0082 after Abe approved the factory-derived audio bytes at 2:01 PM ET. Preserve 0081R1. Do not write SPI or MCU. Do not select the 1 MHz DTB.
- Actual: Factory volume table, init order, mute bytes, and this radio's mixer names were rechecked. Host proto, flow, timeout, and host-tests passed. Pre-install p2 hash `D6718C89D47FFF922DC8D0827546AAEC2601C4140F41BCEE910214A4AD8939C0`. Installed p2 hash `74DDC3A727267991294B671C8BD583A7BC75FF9A517EBD95802B92ECBF0B5500`. FAT runner `1BABE0A5FA551BDBF5C53B8EED7B9BDF02F1DBD9BD6C06E15A5E7CCFABA1BF94`. Boot `zImage` and 400 kHz DTB unchanged. Boot magic `eGON.BT0`. SPI hash unchanged. 0081R1 FAT files preserved. `D:` ejected at 2:22 PM ET. Radio has not booted 0082.
- Repeat: no for this install. Do not rerun 0081R1.
- Evidence: `f1c200s-linux-zcd/output/install-0082.log`, `p2-0082.ext4`, `p2-0082-pre.ext4`, `0081r1-fat-preserve/`.

### BOOT-0082-20261222

- Purpose: run the installed 0082 diagnostic once. Controlled cabin playback, FM identify reads, startup and SD observe. Listen-only UART. No SPI or MCU writes.
- Actual: Card returned 2:27 PM ET. 0082 executed. All 10 steps `STEP OK`. `DIAG DONE` at 208 s. AuxDevice bytes ACKed. Both tones played through ALSA. Codec path was on during playback and muted afterward. FM register `0x06` read `0x84` and `0x07` read `0x30`, matching QN8035 defaults. UART2 1063 bytes, 0 `55 AA`, 234 `e3 66`. Timed busybox read was 0 s and is not SD throughput. Abe reported at 2:32 PM ET that neither tone was audible. AuxDevice PASS, codec PASS, ALSA PASS, cabin sound FAIL.
- Repeat: no. Do not replay the 0082 tones. Do not raise volume.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0082-return/ANALYSIS.md`.

### OFFLINE-0082-CABIN-FAIL-20261222

- Purpose: record the 0082 cabin FAIL, trace factory source switching, compare Linux analog init with `audio.drv`, verify the tone offline, prepare a factory FM plan, correct the cached SD benchmark, and stage 0083. Do not write the card. Do not send I2C, codec, UART, SPI, or MCU bytes.
- Actual: Music and movie select `0x49`. FM selects `0x42` and restores `0x49`. AUX/LINE IN select `0x41` and restore `0x49`. Bluetooth region selects `0x50` and restores `0x49`. `0x49` is stereo 2 and is the factory MP3/default source. No PA GPIO. MCU `0x83`/`0x84` remain unsent. Tone WAV is valid stereo 1 kHz peak 4000. Factory method=1 HPCOM/mixer bits differ from 0082. 1 MHz DTB validated. 0083 host flow, timeout, and host-tests passed. Card hashes still match 0082. SPI hash unchanged. No car trip.
- Repeat: host tests after runner changes. Abe later approved the 0083 Disk 1 write at 2:52 PM ET.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0083-audio-path.md`, `f1c200s-linux-zcd/output/diag-fat/`.

### INSTALL-0083-20261222

- Purpose: install diagnostic revision 0083 after Abe approved that Disk 1 write at 2:52 PM ET. Observe analog registers, print the factory FM plan, time a read of `/dev/mmcblk0p2`, and select the validated 1 MHz / 1-bit boot DTB. Keep the 400 kHz rollback. Preserve 0082 and 0081R1. Do not write SPI or MCU. Do not replay 0082 tones.
- Actual: Disk 0 and Disk 1 confirmed. Pre-install p2 hash `880653085CDB57561F24B2E2F14BAF80A72E82BE2689315B55BF08CE25585934`. Installed p2 hash `60B86E95B95350CFB5DE2BECC56D3EA3C4106FD23A37FAB759AB0EF9071B42BC`. FAT runner `C409D9616FF8665BB9299F70BCD265135B641EE93C4A866FA070846960475493`. Test list `23C8EB74719C9D35C3717D9B4263FAF602A7E2683E64CBC7C8FD12C13C2C3DBE`. Boot DTB `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`. 400 kHz rollback `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. `zImage` unchanged. Boot magic `eGON.BT0` re-read 3:07 PM ET. SPI hash unchanged. 0082 FAT preserved. `D:` ejected at 3:08 PM ET. Radio has not booted 0083.
- Repeat: no for this install. Do not rerun 0081R1 or 0082. Do not replay 0082 tones.
- Evidence: `f1c200s-linux-zcd/output/install-0083.log`, `p2-0083.ext4`, `p2-0083-pre.ext4`, `0082-fat-preserve-pre-0083/`.

### BOOT-0083-20261222

- Purpose: run the installed 0083 diagnostic once. Analog observe, FM identify and factory plan, SD device throughput, 1 MHz boot. Listen-only UART. No SPI or MCU writes. Do not replay 0082 tones.
- Actual: Card returned 3:22 PM ET. 0083 executed. All 10 steps `STEP OK`. `DONE` at 321 s. Live device tree `max-frequency=400000`. p2 OSTree DTB still `E385CBD3…`. FAT 1 MHz DTB unused. Timed `/dev/mmcblk0p2` reads about 47 KB/s. Codec stayed off. FM CID2 `0x84` repeated. UART2 2792 bytes, 0 `55 AA`, 0 `e3 66`. OnePlus 12 enumerated. Android Auto was not tested. Cabin sound was not retested.
- Repeat: no. Do not rerun 0083. Do not replay 0082 tones.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0083-return/ANALYSIS.md`.

### INSTALL-0084-20261222

- Purpose: install diagnostic revision 0084 after Abe approved development and deployment at 3:31 PM ET. Put the 1 MHz DTB on the p2 OSTree boot path, restore controlled tone playback with factory analog init, keep HPVOL 20, and preserve the 400 kHz rollback. Do not write SPI or MCU. Do not send MCU `0x83`/`0x84` or tuner writes.
- Actual: Host flow, timeout, and host-tests passed. Pre-install p2 hash `AC23D36C4E43FCB7B4985472CF368F24AB7A613A1C642E145B17061DB6FBA1C2`. Installed p2 hash `5DE7806A1F32F7F3DAF33862C221DAB8A002A4ADE3E0C49728EE3C12CB5EFE16`. Live dump matched. `uEnv.txt` `fdt_file` still names p2 `devicetree-6.18.42`. That file is now `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`, `bus-width=1`, `max-frequency=1000000`. FAT runner `46A041FD90546E5F5A009E19A53B827C2506E0D86F544C4FB750B180841D087A`. Audio test `D7100FC6EF224B8185365E2D28D72B6F7F37A7927B08FC32B435A736637B1F1C`. Test list `A389E8BB34A1A83CFBF50C5E1E3BAF4B31A6A7E5A1115FD4FA39F7BAD4D1C07E`. 400 kHz rollback `E385CBD3…` remains on FAT and off-card. `zImage` unchanged. Boot magic `eGON.BT0`. SPI hash unchanged. `D:` ejected at 3:45 PM ET. Radio has not booted 0084.
- Repeat: no for this install. Do not rerun 0081R1, 0082, or 0083. Do not raise volume. Do not advance SD clocks until 1 MHz is verified.
- Evidence: `f1c200s-linux-zcd/output/install-0084.log`, `p2-0084.ext4`, `p2-0084-live.ext4`, `docs/zcd7106-0084-audio-sd.md`.

### BOOT-0084-20261222

- Purpose: run the installed 0084 diagnostic once. Factory analog playback, OSTree 1 MHz DTB, uncached SD throughput. Listen-only. No SPI or MCU writes. Do not raise volume.
- Actual: Card returned 3:58 PM ET. 0084 executed. All 7 steps `STEP OK`. `DONE` at 139 s. `DIAG DONE` at 141 s. Live DTB `max-frequency=1000000`. Uncached `/dev/mmcblk0p2` reads 119156 bytes/s. Factory analog init wrote `OM_DACA=0xCC068614`. First tone playback left `0xCCE68614`. Second tone held `0xCC068614`. AuxDevice ACKs and ALSA `rc=0`. Mute restored. OnePlus 12 enumerated. Android Auto was not tested. Abe reported at 4:12 PM ET that neither tone was audible. Complete cabin silence. Recorded results: 1 MHz SD performance PASS, corrected codec initialization PASS, external audio processor communication PASS, ALSA playback PASS, cabin sound FAIL.
- Repeat: no. Do not rerun 0084. Do not replay the 0084 tones with only a minor codec adjustment. Do not raise volume. Do not rewrite the card until Abe approves deployment.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0084-return/ANALYSIS.md`.

### DEV-0085-20261222

- Purpose: develop 0085 after Abe approved development at 4:12 PM ET. Activate a 4 MHz / 1-bit DTB on the p2 OSTree boot path in an offline image, preserve the verified 1 MHz and 400 kHz rollbacks, and prepare a factory QN8035 FM reception and cabin listen test. Document tuner writes before any execution. Do not transmit MCU `0x83`/`0x84`. Do not write the card.
- Actual: Host validation passed. 4 MHz DTB `EECE0CF4742A26172D7411834765759B62931A5D54A1204C1967D8304FD28167`, `bus-width=1`, `max-frequency=4000000`. Offline p2 copy `p2-0085.ext4` hash `08A6228A4FAAFDBFD3F019BB504127AB5FEF447596F8810F6D61AB4D0AB48FFB` holds that DTB on the OSTree boot path. FAT on the live card is still 0084. No tuner write, MCU command, SPI write, or SD write was executed.
- Repeat: no for this host development. Abe later approved 0085 deployment at 4:22 PM ET.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0085-fm-sd.md`, `output/card-read/p2-0085.ext4`.

### INSTALL-0085-20261222

- Purpose: install diagnostic revision 0085 after Abe approved deployment at 4:22 PM ET. Put the 4 MHz DTB on the p2 OSTree boot path, install the volatile-register FM listen test for WLTW 106.7 MHz, keep 1 MHz and 400 kHz recovery DTBs, and preserve 0084 results. Do not write SPI or MCU. Do not send MCU `0x83`/`0x84`. Do not replay 0084 tones.
- Actual: Host validation passed after the tuner helper was limited to registers `0x00`, `0x07`, `0x0A`, and `0x14`. Pre-install p2 hash `7AAC75EF715C91985E40F7F1DBA91E44A4B2C348096A881CAF660BA514F17194`. Installed p2 hash `0D97EF9C5717BC5E4C4DE246DA3FE46DAA64B0CB9024801C963F814F1707066E`. Live dump matched. `uEnv.txt` `fdt_file` still names p2 `devicetree-6.18.42`. That file is now `EECE0CF4742A26172D7411834765759B62931A5D54A1204C1967D8304FD28167`, `bus-width=1`, `max-frequency=4000000`. FAT runner `09B7AD7D49BAD241A562A876974FAC445DE89ADDC5DC981A43829A82804AAFB5`. FM test `AAB4FAAC5694C940049BCE47C728AC77F5FF189D283CF6482EB8323193171EA8`. Test list `876492CCDA73D506F94C9A8C0737A8D419DF9B77577F0E1A3E5E26DC57CA6C24`. FAT 1 MHz recovery `A32A5B2F…` and 400 kHz rollback `E385CBD3…` remain. `zImage` unchanged. Boot magic `eGON.BT0`. SPI hash unchanged. Radio has not booted 0085.
- Repeat: no for this install. Do not rerun 0084. Do not replay 0084 tones. Do not send MCU `0x83`/`0x84`. Do not advance beyond 4 MHz.
- Evidence: `f1c200s-linux-zcd/output/install-0085.log`, `p2-0085.ext4`, `p2-0085-live.ext4`, `docs/zcd7106-0085-fm-sd.md`.

### BOOT-0085-20261222

- Purpose: run the installed 0085 diagnostic once. Factory FM reception and cabin listen, OSTree 4 MHz DTB, uncached SD throughput and storage integrity. Listen-only UART. No SPI or MCU writes. Do not replay 0084 tones. Do not send MCU `0x83`/`0x84`.
- Actual: Card returned and was read at 4:42 PM ET. 0085 executed. All 7 steps `STEP OK`. `DONE` at 86 s. `DIAG DONE` at 87 s. Live DTB `max-frequency=4000000`. Uncached `/dev/mmcblk0p2` reads 468114 bytes/s. Repeated reads matched. FM tune and receive ACKed. RSSI stayed 0. STATUS1 FSM stayed RESET. Reception was not established. Factory FM analog held `OM_DACA=0x3F048414`. AuxDevice `0x42` ACKed. Mute restored. Abe reported no sound. Cabin silence is not a confirmed amplifier failure. Crystal registers read `0x15=0x01`, `0x16=0x08`, `0x17=0x5C` and were not written. OnePlus 12 enumerated. Android Auto was not tested.
- Repeat: no. Do not rerun 0085. Do not raise volume. Do not rewrite the card until Abe approves another revision.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0085-return/ANALYSIS.md`.

### DEV-0086-20261222

- Purpose: develop 0086 after Abe approved development at 4:50 PM ET. Prepare a 12 MHz / 1-bit SD experiment with 4 MHz, 1 MHz, and 400 kHz fallbacks. Implement the factory QN8035 user-register init, including reset, clock source, approved clock writes `0x15=0xDC` `0x16=0x02` `0x17=0x54`, calibration wait, and receive-mode transition. Identify manufacturing-register writes for review. Apply cabin FM audio only after reception. Integrate verified 4 MHz into production source. Do not write the card.
- Actual: Host validation passed. 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`, `bus-width=1`, `max-frequency=12000000`. Offline p2 copy `p2-0086.ext4` hash `075A0FAFA2545AA52D8A1BF4EE8A1BBBCF5F6B7706E3E29D6925EF38C62CB66C` holds that DTB on the OSTree boot path. FAT on the live card is still 0085. Manufacturing writes `0x54=0x47`, `0x19=0x40`, `0x2D=0xD6`, `0x43=0x10`, conditional `0x47`, tune `0x46`, and the later RX helper registers are identified and not sent. No tuner write, MCU command, SPI write, or SD write was executed.
- Repeat: no for this host development. Do not deploy until Abe approves. Do not request a car visit yet.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0086-fm-sd.md`, `output/card-read/p2-0086.ext4`.

### DEV-0086-REMAINING-20261222

- Purpose: after Abe approved `0x54=0x47`, `0x2D=0xD6`, and `0x43=0x10` at 5:05 PM ET, recover every remaining factory `fm.drv` operation from this radio, table exact values, masks, order, delays, and CID1 branches, and prepare 0086 without deploying an incomplete tuner test.
- Actual: Factory firmware was decoded again. All recovered tuner operations are volatile I2C runtime accesses. No OTP or permanent calibration write was found. Approved writes `0x54=0x47`, `0x2D=0xD6`, and `0x43=0x10` are now in the 0086 helper. Remaining operations stay unsent. Host validation passed. Offline p2 hash `20723F8A8AF2F3D2BBDCD13ED9B456387B1D5ABC788CEFCF053A5F8C7AD9F921`. Live FAT is still 0085. No card write.
- Repeat: no. Abe later approved the remaining documented factory runtime operations and 0086 deployment at 5:12 PM ET.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0086-fm-sd.md`.

### INSTALL-0086-20261222

- Purpose: install diagnostic revision 0086 after Abe approved completion and deployment at 5:12 PM ET. Put the 12 MHz DTB on the p2 OSTree boot path, install the approved three-phase QN8035 FM test for WLTW 106.7 MHz, keep 4 MHz, 1 MHz, and 400 kHz recovery DTBs, and preserve 0085 results. Do not write SPI or MCU. Do not send MCU `0x83`/`0x84`. Do not replay 0084 tones. Do not run seek helpers.
- Actual: Host validation passed. Pre-install p2 hash `E87763FDD15310CBD3E907BA036043875721957186DEB4423018285089BF8347`. Installed p2 hash `16EC5B446C39590AE153D10AB2A049C469648A101132B29E7AB3D50864A48A17`. Live dump matched. Filesystem state clean. `uEnv.txt` `fdt_file` still names p2 `devicetree-6.18.42`. That file is now `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`, `bus-width=1`, `max-frequency=12000000`. FAT runner `00CD68A43C72D900CAFF17F663B9446CEF40D3CF398E5027BE1764597D9C7285`. FM test `4BAB503821FB003B5256481F6F82F589D5CB1AB0D37EEAA1438D2BE1783A54C8`. Test list `F8291A4BC7AD0E577CE674B5E43B9CD42B9B3ED6D21E9ACC0BD824D839F8816C`. FM helper `708B8759DBF61347CD78DD824B8590DAE22519851A6E7063678F8DC59DFA487A`. FAT 4 MHz recovery `EECE0CF4…`, 1 MHz recovery `A32A5B2F…`, and 400 kHz rollback `E385CBD3…` remain. `zImage` unchanged. Boot magic `eGON.BT0`. SPI hash unchanged. The radio later booted 0086. See RETURN-0086.
- Repeat: no for this install. The one installed 0086 physical test has run. Do not rewrite the card again for this revision.
- Evidence: `f1c200s-linux-zcd/output/install-0086.log`, `p2-0086.ext4`, `p2-0086-live.ext4`, `docs/zcd7106-0086-fm-sd.md`.

### RETURN-0086-20261222

- Purpose: read the returned 0086 card without writing. Preserve results, analyze the boot, and report. Do not classify cabin sound until Abe reports what he heard.
- Actual: Disk 0 and Disk 1 confirmed. This read did not write the card. FAT hashes still match the 0086 install. SPI hash unchanged. Boot magic `eGON.BT0`. Return p2 hash `5905221C5200FA58197F40DEA9ACA3F703F7EA034A71A44FADEA00EC6C2C3410`. Return p3 hash `73F9B6DACD7199E503B590968195E72AFCF1AEADE2E692834589141B3AF27F1B`. Journal replay was done only on copies. Revision `ZCD7106-20261222-0086`. All 7 steps `STEP OK`. `STARTED` 7 s. `DONE` 76 s. `DIAG DONE` 76 s. Live DTB `5363CB7E…`, `bus-width=1`, `max-frequency=12000000`. Uncached p2 reads 1139757 bytes/s. Storage integrity passed. Phase 1 factory init established WLTW 106.7 reception: RSSI 104, SNR 35, FSM RECEIVING, stereo locked. Phase 2 did not run. Both cabin listen windows ran at UI volume 5, first analog gain 3, then gain 7. Mute restored. The later status RSSI 0 / FSM STBY is after standby restore, not the reception result. Cabin sound is UNKNOWN. Abe has not yet reported what he heard. MCU `0x83`/`0x84` were not sent. 0084 tones were not replayed. `D:` remains mounted.
- Repeat: no. Do not rerun 0086. Do not rewrite the card until a later named approval.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0086-return/ANALYSIS.md`, `dump-0086-return.log`, `p2-0086-return.ext4`, `p3-0086-return.ext4`.

### BASELINE-0086-20261222

- Purpose: record Abe's 5:53 PM ET classification and start the next hardware-integration work without writing the card.
- Actual: Abe classified 0086 as successfully establishing 12 MHz SD performance, storage integrity, FM reception, and stereo lock. 0086 is preserved as a verified hardware baseline. Cabin sound remains UNKNOWN. A RAM-resident finish helper was written and host-validated. It uses `pivot_root`, not `switch_root`. Factory Bluetooth decode recovered payload-0 frames, desktop export slots, host `0x95` as the name send, and host `0x8C` as the keypad send. No UART bytes were transmitted. Live card still holds 0086. `D:` remains mounted.
- Repeat: no. Do not deploy the finish helper until Abe approves that write.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0087-safe-reboot.md`, `docs/zcd7106-bluetooth-command-table.md`, `tools/ram/zcd-ram-finish.c`.

### FOLLOWUP-0087-20261222

- Purpose: merge the late read-only Bluetooth and RAM-finish investigations, correct published errors, and keep the live 0086 card unchanged.
- Actual: Receive `0x14` sends host `0x94` when stored source becomes 3, not when mode is 3. Ioctl 8 is desktop slot `0x67c` and returns source. Ioctl 9 is slot `0x6f4` and returns mode. Host `0x88` is gated on ioctl 8 source 5. Host `0x8C` sends one keypad character because helper `0x12720` clears buffer `0xd3250` after each send. The RAM helper now unmounts OSTree `/sysroot` and remaining `mmcblk` mounts before the old root. No UART bytes were transmitted. The live card was not written.
- Repeat: no. Do not deploy the finish helper until Abe approves that write.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-bluetooth-command-table.md`, `tools/ram/zcd-ram-finish.c`, `MCU_REVERSE_ENGINEERING.md`.

### DEV-0087-20261222

- Purpose: continue offline 0087 development after Abe's 7:14 PM ET update. Keep 0086 as the working baseline. Do not rewrite the card.
- Actual: UART_COM `MInit` zeros state and does not hardcode a port. `MOpen` setup programs baud, starts the receive thread, and does not send a `55 AA` handshake. Factory UART index remains UNKNOWN. Saved UART2 captures remain `e3 66` four-byte frames, except 0083 which used `e3 24`. Listen-only helper `zcd-uart-listen` classifies captures and refuses transmit. RAM finish now detects card removal and ignores reboot hold while the card is present. Interactive menu host test ran FM, Bluetooth, audio, controls, touch, camera, and USB/MCU in one host boot. No UART bytes were transmitted. Live card was not written. `D:` remains mounted.
- Repeat: no. Do not deploy 0087 until the combined revision is ready and Abe approves that write.
- Evidence: `docs/zcd7106-0087-uart-com.md`, `docs/zcd7106-0087-e366.md`, `docs/zcd7106-0087-diag-menu.md`, `docs/zcd7106-0087-safe-reboot.md`, `tools/host-0087.sh`.

### FOLLOWUP-0087-AMP-E366-20261222

- Purpose: merge the late read-only cabin-amp and `e3 66` investigations, keep only rechecked facts, and leave the live 0086 card unchanged.
- Actual: Desktop setter `0x8330` accepts source bytes `0x41`, `0x42`, `0x43`, `0x49`, and `0x50`. `app_root` uses `0x42` for FM, `0x41` for AUX, and `0x50` for the Bluetooth region. Desktop `0xD8FC` sends host `0x83` when the caller argument is 0. Those MCU frames remain unsent. 0081 `e3 66` frames have trailer `f8`–`ff` on 765 of 819 aligned frames. Median pair interval is about 0.30 to 0.34 s. Mapping 0081 frames with `byte1 XOR 0x42` and `byte2 XOR 0x04` matches 581 of 819 frames to 0083 `e3 24` quartets. `uart_com.drv` contains no `e3 66` literal. No UART bytes were transmitted. The live card was not written.
- Repeat: no. Do not deploy 0087 until the combined revision is ready and Abe approves that write.
- Evidence: `docs/zcd7106-0087-cabin-amp.md`, `docs/zcd7106-0087-e366.md`.

### FOLLOWUP-0087-UART-STARTUP-20261222

- Purpose: merge the late read-only `UART_COM` startup investigation, keep only rechecked facts, and leave the live 0086 card unchanged.
- Actual: `sys_config` value base `0x607C` confirms `uart_para0` used=1 port=0 type=2 and `uart_para2` used=1 port=2 type=2. UART0 pins are PE0/PE1 mux 5. UART2 pins are PE7/PE8 mux 3. Ramdisk `startup.esh` runs `update` then `startx`. `init` does not name `uart_com.drv`. `app_root` `0x9F4` opens `UART_COM` with mode `r+` and uses ioctl 16, which builds host `0xA8`. Receive `0x12` can send host `0x0F`. `init` `0x8CAC` points at an error string, not a recovered open. Factory UART index remains UNKNOWN. No UART bytes were transmitted. The live card was not written.
- Repeat: no. Do not deploy 0087 until the combined revision is ready and Abe approves that write.
- Evidence: `docs/zcd7106-0087-uart-com.md`, `docs/zcd7106-bluetooth-command-table.md`.

### UARTCOM-0087-20261222

- Purpose: continue UART_COM reverse engineering with static decode and offline Unicorn emulation. Keep 0086 unchanged.
- Actual: `uart.drv` plugin registers `BUS` `UART0`, `UART1`, and `UART2`. Device open requires `uart_used`. Ports 0 and 2 open on this board. `uart_com` `0xE2800F24` is `MIoctrl`. Plugin `r2` selects the UART. Plugin `r3` is baud; 0 becomes 115200. Unicorn recorded those opens and `DevReg` of `USER` `UART_COM`. The `startx` plugin caller remains UNKNOWN. Saved UART2 captures remain `e3 66` or `e3 24` with almost no `0x55`/`0xAA` bytes. Listen-only helper and menu now watch `ttyS1` and `ttyS2`. No UART bytes were transmitted. The live card was not written.
- Repeat: no. Do not deploy 0087 until the combined revision is ready and Abe approves that write.
- Evidence: `docs/zcd7106-0087-uart-com.md`, `docs/zcd7106-0087-e366.md`, `tools/mcu/zcd-uart-listen.c`, `tools/diag/zcd-menu.sh`.

### DIAG-0087-20261222

- Purpose: continue toward a complete interactive 0087 diagnostic environment. Verify Linux UART mapping, complete per-test screens, keep RAM safe-reboot work moving, and leave the live 0086 card unchanged.
- Actual: 0086 DTB aliases map `serial1` to UART0 and `serial2` to UART2. 0086 dmesg registered `ttyS1` at `0x1c25000` and `ttyS2` at `0x1c25800`. UART1/`ttyS0` stayed disabled. UART parent clock is APB. Kernel `base_baud=6250000` implies uartclk 100 MHz and expected 115200 divisor 54. Live DLL and serial error counters stayed unread. Saved 0081 pinmux matched PE0/PE1 mux 5 and PE7/PE8 mux 3. The menu now has nine test screens plus finish, with START/STOP/REPEAT/BACK and a saved result file for every test. Unsupported operations are marked. RAM finish host test reports touch after detach and factory reboot. `PASS host_0087`. No UART bytes were transmitted. The live card was not written.
- Repeat: no. Do not deploy 0087 until the combined revision is ready for review and Abe approves that write.
- Evidence: `docs/zcd7106-0087-uart-map.md`, `docs/zcd7106-0087-diag-menu.md`, `docs/zcd7106-0087-safe-reboot.md`, `tools/diag/zcd-uart-map.c`, `tools/host-0087.sh`.

### INSTALL-0087-20261222

- Purpose: install diagnostic revision 0087 after Abe approved final validation and deployment at 7:55 PM ET. Keep the verified 12 MHz OSTree DTB. Install the interactive nine-screen menu, listen-only Bluetooth CAR-KIT session, and RAM safe-removal helper. Preserve 0086 dumps and firmware backups. Do not write SPI or MCU. Do not send unverified UART, MCU, or Bluetooth commands.
- Actual: Host validation `PASS host_0087`. Disk 0 and Disk 1 confirmed. Pre-install live p2 hash `51502C2A5EB4A6DF690D3876DDFFE7D92E7F48A50CB042DCEBB806173D4DA6D9`. After journal replay on a copy, that dump still held 0086 launcher files and the 12 MHz DTB. Installed p2 hash `2793A9B5B67BF18C6464C6132BA312DC497CCD0C9D60A609BFFB604E31BE6114`. Live dump matched. Filesystem state clean. `uEnv.txt` still names p2 `devicetree-6.18.42`. That file remains `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`, `bus-width=1`, `max-frequency=12000000`. FAT runner `21AC07A1F64C088FADAA7416F7ABF6602BADA42FE5F8145E6618AC85FAAFF650`. Menu `EF3D25C956C669CA992651FB27C6D851101B39B1D1E5BEE87751C5D23A2E8B4D`. Test list `FBA25DE540A0D1BA9B38471F4CC282D490A40E8656C63FB475EF7F5A912CB109`. FM test and FM helper hashes unchanged from 0086. FAT 4 MHz recovery, 1 MHz recovery, and 400 kHz rollback remain. `zImage` unchanged. Boot magic `eGON.BT0`. SPI hash unchanged. The radio has not yet booted 0087.
- Repeat: no for this install. The one installed 0087 physical test has run. Do not rewrite the card again for this revision.
- Evidence: `f1c200s-linux-zcd/output/install-0087.log`, `p2-0087.ext4`, `p2-0087-live.ext4`, `p2-0087-pre.ext4`.

### RETURN-0087-20261222

- Purpose: read the returned 0087 card without writing. Preserve results, identify the safe-detach failure, and prepare 0088 offline. Do not rewrite the card.
- Actual: Disk 0 and Disk 1 confirmed. This read did not write the card. FAT hashes still match the 0087 install. SPI hash unchanged. Boot magic `eGON.BT0`. Return p2 hash `CB9BFAC9BB4EF546CC50D6FB1CED77204E98D2127458F9FBC9ECFC10F09487C0`. Return p3 hash `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144`. Journal replay was done only on copies. Revision `ZCD7106-20261222-0087`. Launcher 6 s. `STARTED` 7 s. `menu.log` is only `MENU FINISH`. No FM, audio, Bluetooth, MCU, controls, touch, camera, USB, or SD result file was written. `zcd-ram-finish.log` is only `ram finish start`. Abe saw `SAFE DETACH FAILED`, `POWER OFF THE RADIO`, and `DO NOT REMOVE THE SD CARD`. The radio did not save the failing errno. Raw p2 still needs journal recovery. Raw p3 `e2fsck -n` is clean. Host experiment: pid 1 started from an SD-like root, `pivot_root` succeeded, `umount /oldroot` failed errno 16. pid 1 started from RAM unmounted a data disk successfully. 0087 touch mapping treated raw ABS_Y as 0..479, so 0075 Y 853 and 1429 both selected FINISH. Cabin sound remains UNKNOWN. MCU `0x83`/`0x84` were not sent. `D:` remains mounted.
- Repeat: no. Do not rerun 0087. Do not rewrite the card until 0088 is ready for approval.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0087-return/ANALYSIS.md`, `dump-0087-return.log`, `p2-0087-return.ext4`, `p3-0087-return.ext4`, `sdroot-pin-experiment.txt`.

### DEV-0088-20261222

- Purpose: prepare 0088 after the 0087 return. Fix touch mapping, persist shutdown errno, show the failing operation on screen, and validate a RAM-started detach path. Do not write the card.
- Actual: `PASS host_0088` and `HOST_0088_OK`. Touch host mapping of Y 853 and 1429 now returns rows 3 and 4. Finish helper host fail path prints `FAIL umount /oldroot errno=16`. RAM init host test states that pid 1 must start from RAM. The current boot script still loads no initramfs, so 0088 is not ready for a card write or another car visit. No UART bytes were transmitted. Live card was not written. `D:` remains mounted.
- Repeat: no. Do not deploy 0088 until the RAM pid 1 boot path is integrated, validated, and Abe approves that write.
- Evidence: `docs/zcd7106-0088-safe-reboot.md`, `tools/host-0088.sh`, `tools/diag/zcd-touch-choice.c`, `tools/ram/zcd-ram-finish.c`, `tools/ram/zcd-ram-init.c`.

### DEV-0088-RAM-20261222

- Purpose: develop 0088 as a RAM-first standalone diagnostic. Start pid 1 from an initramfs, keep the SD card as storage, fix touch scaling, require FINISH confirmation, and validate save and detach on the host. Do not write the card.
- Actual: Kernel image contains `Unpacking initramfs` and `rdinit=`. Built initramfs unpacked 8395903 bytes and compressed to 4155642 bytes, inside the 26696K available RAM and the 6 MB load slot. `/init` is static ARM. Boot script loads the initramfs at `0x81000000` and calls `bootz` with that initrd. Production OSTree boot remains when the p2 flag is absent. Touch helper reads both axis ranges and maps X and Y onto 800x480. FINISH requires confirmation. `RUN ALL` runs the independent tests. Host workflow mounted a data disk, saved a result, unmounted, and printed `SAFE TO REMOVE SD CARD`. `PASS host_0088_ram` and `HOST_0088_RAM_OK`. The radio has not booted this initramfs. Live card was not written. No SPI or MCU write. No UART transmit.
- Repeat: no. Wait for Abe's deployment approval. Do not request a car visit before that approval.
- Evidence: `docs/zcd7106-0088-safe-reboot.md`, `output/0088/memory.txt`, `output/0088/workflow.txt`, `tools/build-0088-initramfs.sh`, `tools/host-0088-ram.sh`.

### INSTALL-0088-20261222

- Purpose: install diagnostic revision 0088 after Abe approved final validation and deployment at 10:22 PM ET. Keep the verified 12 MHz OSTree DTB, production OSTree files, and recovery DTBs. Install the RAM initramfs, boot script, corner calibration, and confirmed FINISH path. Preserve 0086 and 0087 dumps and firmware backups. Do not write SPI or MCU.
- Actual: Pre-deploy validation `PREDEPLOY_0088_OK`. Load addresses do not overlap. Peak estimate 16877471 bytes is inside 27336704 available bytes. All dynamic libraries are in the initramfs. Disk 0 and Disk 1 confirmed. Pre-install p2 `CB9BFAC9BB4EF546CC50D6FB1CED77204E98D2127458F9FBC9ECFC10F09487C0`. Pre-install p3 `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144`. Installed p2 `3E289DCE36FE60CEB9255A04857DE0BB55959B7728B22B3C0A6A309244108012`. Live dump matched. Filesystem clean. Initramfs `27CFFC7ABF1838D068CC120017804AD351422EB0646621AE43DBF594F70B58FA`. Boot script `67271EEF3C04E59BFBF2791C6F4B3C4784A493B475478F87B7EDC33F359AA954` loads `/boot/zcd-0088.cpio.gz` and keeps the OSTree fallback. `uEnv.txt` still names the 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. Recovery DTBs and `zImage` unchanged. p3 unchanged. Boot magic `eGON.BT0`. SPI hash unchanged. The radio has not yet booted 0088.
- Repeat: no for this install. The one installed 0088 physical test may run. Do not rewrite the card again for this revision.
- Evidence: `f1c200s-linux-zcd/output/install-0088.log`, `p2-0088.ext4`, `p2-0088-live.ext4`, `p2-0088-pre.ext4`, `p3-0088-pre.ext4`.

### RETURN-0088-20261223

- Purpose: read the returned 0088 card without writing. Abe reported the radio reboots and does not turn on.
- Actual: Disk 0 and Disk 1 confirmed. Boot magic `eGON.BT0`. Return p2 `3E289DCE36FE60CEB9255A04857DE0BB55959B7728B22B3C0A6A309244108012` and return p3 `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144` match the pre-boot install state. Both filesystems are clean. No `ZCD7106-20261222-0088` log directory exists. Last saved Linux boot is still 0087. The card has no record that 0088 userspace started. The card was not written.
- Repeat: no. Do not reinsert this 0088 card until the radio can start with the card removed. Do not rewrite the card.
- Evidence: `f1c200s-linux-zcd/output/card-read/extract-0088-return/ANALYSIS.md`, `dump-0088-return.log`, `p2-0088-return.ext4`, `p3-0088-return.ext4`.

### PANIC-0088-20261223

- Purpose: read Abe's radio photo against the 0088 boot path. Do not write the card, SPI, or MCU.
- Actual: The photo shows Linux 6.18.42, SD partitions, and `Kernel panic - not syncing: VFS: Unable to mount root fs on unknown-block(0,0)`, then `Rebooting in 30 seconds`. The call trace ends in `mount_root_generic`. This is the 0088 path. The 0088 command line has `rdinit=/init` and no `root=`. The OSTree path uses `root=/dev/mmcblk0p2` and would not panic on block `0,0`. The kernel started and 0088 `/init` did not. The missing 0088 log matches that panic. The photo does not show whether U-Boot failed to hand over the initramfs or the kernel failed to use it. Factory boot with the card removed is still UNKNOWN.
- Repeat: no. Leave the card in the PC. Do not put it back in the radio until the cause is known.
- Evidence: `internal/0088-kernel-panic.jpg`, `f1c200s-linux-zcd/output/card-read/extract-0088-return/PANIC.md`.

### PREP-0089-20261223

- Purpose: repair the 0088 RAM-first boot failure offline. Keep safe SD removal and the touchscreen factory reboot. Do not add an SD root. Do not write the card, SPI, or MCU.
- Actual: The deployed 0088 boot script matches its source. `filesize` is hexadecimal and is not overwritten between the initramfs load and `bootz`. The kernel supports an external gzip initramfs. U-Boot supports raw initramfs handoff. `/init` is a static ARM executable. 0088 set `initrd_high` to the same ceiling as `fdt_high`, so U-Boot relocates the initramfs before the device tree. 0089 saves the size, keeps the initramfs at `0x81000000`, uses `panic=0`, and halts if `bootz` returns. Host result `PASS host_0089_ram`. Initramfs `18947A07EFA093D402559A5B8B9534541100A38C310A82CF1C91865D03A3C830`. Boot script `00FFED5DADD71D8304451EF1EB5DD80E78E5C0EF3AA9B3EA8C9049FDE4F94A7E`. The live card was not written. 0086 was not rerun. SPI was not extracted again.
- Repeat: no. Abe approved the 0089 card write at 2:41 PM ET.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0089-ram-boot.md`, `tools/build-0089-initramfs.sh`, `tools/host-0089-ram.sh`.

### INSTALL-0089-20261223

- Purpose: install diagnostic revision 0089 after Abe approved installation and physical testing at 2:41 PM ET. Keep the verified 12 MHz OSTree DTB, production OSTree files, recovery DTBs, p3 logs, 0086 dumps, and firmware backups. Do not write SPI or MCU.
- Actual: Memory map `MEMORY_0089_OK`. In-place initramfs `0x81000000-0x81401861` stays below the relocated DTB at `0x817fa000` and above the decompressor end `0x80d162d0`. Disk 0 and Disk 1 confirmed. Pre-install p2 `3E289DCE36FE60CEB9255A04857DE0BB55959B7728B22B3C0A6A309244108012`. Pre-install p3 `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144`. Installed p2 `5B0C9F5AD59DBF72B7774C7079945ACC1898B913569EA9602B2D8EDBC1172213`. Live dump matched. Filesystem clean. Initramfs `18947A07EFA093D402559A5B8B9534541100A38C310A82CF1C91865D03A3C830`. Boot script `00FFED5DADD71D8304451EF1EB5DD80E78E5C0EF3AA9B3EA8C9049FDE4F94A7E` loads `/boot/zcd-0089.cpio.gz`, keeps the initramfs in place, uses `panic=0`, and halts if `bootz` returns. The 0089 boot line has no `root=` and no `quiet`. `uEnv.txt` still names the 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. Recovery DTBs and `zImage` unchanged. p3 unchanged. Boot magic `eGON.BT0`. SPI hash unchanged. The card was ejected. The radio has not yet booted 0089.
- Repeat: no for this install. The one installed 0089 physical test may run. Do not rewrite the card again for this revision.
- Evidence: `f1c200s-linux-zcd/output/install-0089.log`, `p2-0089.ext4`, `p2-0089-live.ext4`, `hash-0089-pre.log`, `eject-0089.log`.

### BOOT-0089-20261223

- Purpose: record the 0089 radio boot from Abe's photo and message. Do not write the card, SPI, or MCU.
- Actual: The photo shows `ZCD7106 MENU ZCD7106-20261223-0089`, then `1 FM`, `2 AUDIO`, `3 BLUETOOTH`, `4 MCU/UART`, `5 CONTROLS`, `6 TOUCH`, `7 CAMERA`, `8 USB`, `9 SD`, `10 RUN ALL`, and `12 FINISH`. RAM `/init` started and the menu is on screen. That is the 0089 repair result: Linux no longer panics on `unknown-block(0,0)` before the menu. Abe said the menu rows are too small and he presses the wrong ones. He wants a display he can click, larger targets, a readable calibration result, and a pause so he can read that result. The current menu draws 12 text lines and maps the full 480-pixel height into 12 bands of 40 pixels. After the center tap, the calibration result is shown and then immediately replaced by the menu. No diagnostic test result from this boot is recorded yet. The card was not in the PC reader. The card was not written.
- Repeat: no for the boot observation. Do not rewrite the card until Abe approves a later image with larger targets and a calibration pause.
- Evidence: `internal/0089-menu.jpg`.

### PREP-0090-20261223

- Purpose: prepare the next diagnostic image offline after Abe asked for a graphical menu with larger side-by-side buttons. Keep RAM-first boot, safe SD removal, and the touchscreen factory reboot. Keep the calibration result readable until CONTINUE. Do not write the card, SPI, or MCU. Do not deploy.
- Actual: 0090 draws an 800×480 framebuffer menu with four columns and three rows. Each menu button is 187 by 132 pixels. A tap selects the rectangle under the finger. The calibration result stays on screen until CONTINUE. Host result `PASS host_0090_ram`. Memory map `MEMORY_0090_OK`. Initramfs `B5AB5F24C18466CFEC9017EBC8356C0962C668EC2218756F1B77FED42277AF80`. Boot script `24863A163389935C723A4E7C65BE6717B45DA22F10F2FE58EBD746A6EE4980A0`. In-place initramfs `0x81000000-0x81445647` stays below the relocated DTB at `0x817fa000`. Listen-only Bluetooth and MCU paths are unchanged. The card was not written. SPI hash stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.
- Repeat: no. The offline image is ready for Abe's review. Do not write the card until he approves that write.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0090-graphical-menu.md`, `tools/diag/zcd-fb-menu.c`, `output/0090/menu.png`, `output/0090/cal-result.png`.

### RETURN-0089-20261223

- Purpose: read the returned 0089 card after Abe said it is in the PC. Check for an 0089 diagnostic record and whether FINISH and safe removal ran. Do not write the card, SPI, or MCU. Do not deploy 0090.
- Actual: Disk 0 and Disk 1 confirmed. Boot magic `eGON.BT0`. Return p2 `5B0C9F5AD59DBF72B7774C7079945ACC1898B913569EA9602B2D8EDBC1172213` matches installed 0089. Return p3 `CF0DBDAD83B4E71E23436353EFBB552A8FFD3916A975809FD7A8154E962961A8` differs from pre-boot p3 `CF2A39B53C4D95C60120B06DE59A614BE40E80EAA617CD5EA0765C8033B0B144`. FAT boot script, `zImage`, 12 MHz DTB, and recovery DTBs unchanged. p3 has `ZCD7106-20261223-0089` with calibration, 17 FM starts, 121 AUDIO starts, and a Bluetooth listen that stopped during the pause window. `menu.log` has no FINISH. `ram-init.log` has no `SAFE TO REMOVE SD CARD`. Return p3 needed journal recovery on a copy. 0086 logs remain. SPI hash unchanged. 0090 was not written.
- Repeat: no. Leave the card in the PC. Do not deploy 0090 until Abe approves that write.
- Evidence: `f1c200s-linux-zcd/output/dump-0089-return.log`, `hash-0089-return-fat.log`, `card-read/extract-0089-return/ANALYSIS.md`.

### INSTALL-0090-20261223

- Purpose: finalize 0090 from the 0089 return, then install it after Abe approved deployment at 3:27 PM ET. Keep RAM-first boot, the 12 MHz SD configuration, p3 0089 results, SPI, and MCU. Do not write SPI or MCU. Do not send unverified hardware commands.
- Actual: 0089 AUDIO started 121 times and FM 17 times because after each finished run the next tap was near `y=25`, and 0089 mapped `y` 0–119 to START. 0090 requires one press-and-release, waits for idle, and uses large START, STOP, REPEAT, BACK, and HOME buttons. A tap at `y=25` on a test or result screen selects nothing. Results stay on screen until REPEAT or HOME. Calibration stays until CONTINUE. DIAGNOSTIC and HARDWARE are shown separately as PASS, FAIL, UNKNOWN, or NOT TESTED. Host result `PASS host_0090_ram`. Memory map `MEMORY_0090_OK`. Disk 0 and Disk 1 confirmed. Pre-install p2 `5B0C9F5AD59DBF72B7774C7079945ACC1898B913569EA9602B2D8EDBC1172213`. Pre-install p3 `CF0DBDAD83B4E71E23436353EFBB552A8FFD3916A975809FD7A8154E962961A8`. Installed p2 `C6EB4076C3A36E23294DA516ED77BE4D550021A4D055383D20E3DEA8D37598B4`. Live dump matched. Filesystem clean. Initramfs `7A7A3DCFE820722E06632CCAF5AC6FFFFC51DF0256F777DA3DB667B1F31FC6AC`. Boot script `1260649B70CF51777D579F48CD72F9097911007B5B200D9636C16B528F8F20BA`. `uEnv.txt` still names the 12 MHz DTB. Recovery DTBs and `zImage` unchanged. p3 unchanged. Boot magic `eGON.BT0`. SPI hash unchanged. The card was ejected. The radio later booted 0090; see RETURN-0090-20261223.
- Repeat: no for this install. The one installed 0090 physical test has now run. Do not rewrite the card again for this revision.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0090-graphical-menu.md`, `output/install-0090.log`, `output/verify-0090-live.log`, `output/eject-0090.log`, `card-read/p2-0090-live.ext4`.

### RETURN-0090-20261223

- Purpose: read the returned 0090 card after Abe said it is in the PC. Watch `0090-boot.mp4` and `0090-boot-2.mp4`. Check which tests ran, whether FINISH and safe removal ran, p2/p3 hashes versus installed 0090, and whether 0089 results were preserved. Do not write the card, SPI, or MCU. Do not write a new image. Leave the card in the reader.
- Actual: Disk 0 and Disk 1 confirmed. Boot magic `eGON.BT0`. Return p2 `C6EB4076C3A36E23294DA516ED77BE4D550021A4D055383D20E3DEA8D37598B4` matches installed 0090. Return p3 `9B6D74ADC47EA247ECFF36CB1ABE46973B4ED5D6C5861D63B2B296642BF95FB6` differs from pre-boot p3 `CF0DBDAD83B4E71E23436353EFBB552A8FFD3916A975809FD7A8154E962961A8`. FAT boot script, `zImage`, 12 MHz DTB, and recovery DTBs unchanged. Calibration completed: `swap=0 invert_x=1 invert_y=0`, center `raw_x=2113 raw_y=1978 x=387 y=231`. CONTINUE ran. 23 later menu taps hit named buttons and were all ignored. Every 0090 test remains `NOT TESTED`. FINISH was tapped 7 times and ignored. `SAFE TO REMOVE SD CARD` did not run. The first video shows the menu staying on `TAP A BUTTON` while Abe taps buttons. The second video shows repeated `can't create /var/log/ZCD7106-20261223-0090/menu.log: Input/output error` at line 859. 0089 `menu.log` hash matches the 0089 return. FM 17 and AUDIO 121 records remain. Return p3 needed journal recovery on a copy. SPI hash unchanged. The card was not written and was not ejected.
- Repeat: no. Leave the card in the PC reader. Do not write a new image until Abe approves that write.
- Evidence: `f1c200s-linux-zcd/output/dump-0090-return.log`, `hash-0090-return-fat.log`, `card-read/extract-0090-return/ANALYSIS.md`, `internal/0090-boot.mp4`, `internal/0090-boot-2.mp4`.

### PREP-0091-20261223

- Purpose: prepare 0091 offline as a correction to 0090. Keep the graphical layout, RAM-first boot, 12 MHz configuration, and every existing hardware diagnostic. Separate diagnostic logging from button-selection output. Drive every graphical button through the production dispatch path. Keep results in RAM, then save and sync to SD. Do not write the card, SPI, or MCU. Do not deploy. Do not repeat previously verified hardware initialization tests. Do not extract SPI firmware again.
- Actual: `log()` writes only to the RAM log. `read_menu_choice` returns only the button identifier. Production dispatch host test ran FM, AUDIO, BLUETOOTH, MCU, CONTROLS, TOUCH, CAMERA, USB, SD, START, STOP, REPEAT, BACK, HOME, RUN ALL, FINISH, CONFIRM, and CANCEL from real button coordinates. Each named test executed before RUN ALL. Press-and-release replay produced one action. A blocked log directory did not flood stderr. Failed detach printed DO NOT REMOVE THE SD CARD and did not print SAFE TO REMOVE SD CARD. Host `PASS host_0091_ram`. Memory `MEMORY_0091_OK`. Predeploy `PREDEPLOY_0091_OK`. Initramfs `A6F0EFDC7F82F56C7AC528A487C12963C85F2B0C37351674EA1681A6A7691B0C`. Boot script `E41844BBAD0A540AFED2AC0BCCAFC98A0586EA1707F73B3ECC32028D8C35AA35`. In-place initramfs `0x81000000-0x81447075`. Saved UART2 parse: 0 `55 AA` frames, 819 `e3 66` frames. Listen helper refused transmit. The card was not written. SPI hash stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.
- Repeat: no. The offline image was later installed after Abe approved 0091 deployment. See INSTALL-0091-20261224.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0091-menu-dispatch.md`, `docs/zcd7106-0091-sd-io.md`, `docs/zcd7106-0091-offline-uart.md`, `output/0091/predeploy-0091.log`, `output/0091/memory-predeploy.txt`.

### INSTALL-0091-20261224

- Purpose: install diagnostic revision 0091 after Abe approved 0091 deployment at 7:46 PM ET. Keep the verified 12 MHz OSTree DTB, production OSTree files, recovery DTBs, p3 logs, 0086 dumps, and firmware backups. Do not write SPI or MCU. Do not send unverified hardware commands.
- Actual: Disk 0 and Disk 1 confirmed. Pre-install p2 `C6EB4076C3A36E23294DA516ED77BE4D550021A4D055383D20E3DEA8D37598B4`. Pre-install p3 `9B6D74ADC47EA247ECFF36CB1ABE46973B4ED5D6C5861D63B2B296642BF95FB6`. Installed p2 `4D2646B326E4EA0A65E0C28E05F9DC1A33F549C951E2497BC11BD7677C6DD368`. Live dump matched. Filesystem clean. Initramfs `A6F0EFDC7F82F56C7AC528A487C12963C85F2B0C37351674EA1681A6A7691B0C`. Boot script `E41844BBAD0A540AFED2AC0BCCAFC98A0586EA1707F73B3ECC32028D8C35AA35`. Flag `ZCD7106-20261223-0091`. `uEnv.txt` still names the 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. Recovery DTBs and `zImage` unchanged. p3 unchanged. Boot magic `eGON.BT0`. SPI hash `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` rechecked before the write. 0089 and 0090 files remain on p2. Live verify `VERIFY_0091_LIVE_OK`. The card was ejected. The radio has not yet booted 0091.
- Repeat: no for this install. The one installed 0091 physical test has now run. See RETURN-0091-20261224. Do not rewrite the card again for this revision.
- Evidence: `f1c200s-linux-zcd/output/hash-0091-pre.log`, `dump-0091-pre.log`, `patch-p2-0091.log`, `install-0091.log`, `dump-p2-0091-live.log`, `verify-0091-live.log`, `eject-0091.log`, `card-read/p2-0091-live.ext4`.

### RETURN-0091-20261224

- Purpose: read the returned 0091 card after Abe said it is back in the PC. Check which tests ran, whether FINISH and safe removal ran, p2/p3 hashes versus installed 0091, and whether 0089 and 0090 results were preserved. Do not write the card, SPI, or MCU. Do not write a new image. Leave the card in the reader.
- Actual: Disk 0 and Disk 1 confirmed. Return p2 `4D2646B326E4EA0A65E0C28E05F9DC1A33F549C951E2497BC11BD7677C6DD368` matches installed 0091. Return p3 `317103ADD38DB962478D498F86C28DF2893396065D595114157283BC61E5D664` differs from pre-boot p3 `9B6D74ADC47EA247ECFF36CB1ABE46973B4ED5D6C5861D63B2B296642BF95FB6`. FAT boot script, `zImage`, 12 MHz DTB, and recovery DTBs unchanged. Boot magic was not re-read because UAC for PhysicalDrive1 was canceled. Calibration completed: `swap=0 invert_x=1 invert_y=0`, center `raw_x=2006 raw_y=2060 x=408 y=241`. CONTINUE ran. Menu taps started FM, CONTROLS, CAMERA, BLUETOOTH, MCU, and AUDIO. AUDIO was repeated. FINISH was confirmed and saved results. TOUCH, USB, SD, and RUN ALL remain `NOT TESTED`. FM tuner reception on WLTW 106.7: RSSI 91, SNR 21, stereo 1. Analog `OM_DACA` write failed because `devmem` is missing. MCU listen: 36 ttyS2 bytes, 0 `55 AA`. 0089 and 0090 `menu.log` hashes match the 0090 return. Return p3 `e2fsck -n` was clean. `ram-init.log` records save and sync before detach, and does not contain `SAFE TO REMOVE SD CARD` because that line is written after p3 unmount. Abe later reported that he heard no cabin audio and saw no backup-camera picture. SPI hash unchanged. The card was not written and was not ejected.
- Repeat: no. Leave the card in the PC reader. Do not write a new image until Abe approves that write.
- Evidence: `f1c200s-linux-zcd/output/dump-0091-return.log`, `hash-0091-return-fat.log`, `extract-0091-return.log`, `card-read/extract-0091-return/ANALYSIS.md`.

### PREP-0092-20261224

- Purpose: prepare 0092 offline after Abe asked for UI volume 30 and an AUDIO START that sends a few verified sound paths, then asks after each path whether he heard it. Keep the graphical layout, RAM-first boot, and 12 MHz configuration. Do not write the card, SPI, or MCU. Do not send MCU `0x83`/`0x84`. Do not invent I2C bytes.
- Actual: AUDIO START sends codec tone, AuxDevice tone, and FM 106.7 listen at UI volume 30. After each path the screen asks DID YOU HEAR THAT? YES records HEARD. NO records SILENT and continues. UI 30 maps to AuxDevice chip byte `0x09`. The RAM image includes `tinyplay`, the tone file, `devmem`, and `zcd-reg`. Host `PASS audio_listen_host`. Production dispatch recorded NO, YES, and NO on the three listen prompts. Host `PASS host_0092_ram`. Memory `MEMORY_0092_OK`. Predeploy `PREDEPLOY_0092_OK`. The first offline 0092 image was later replaced after Abe approved the five-path list. The card was not written.
- Repeat: no. See PREP-0092B-20261224.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0092-audio-listen.md`, `output/0092/predeploy-0092.log`, `output/0092/memory-predeploy.txt`.

### PREP-0092B-20261224

- Purpose: rebuild 0092 offline after Abe approved the five-path AUDIO listen list at 9:42 PM ET. Include codec tone, AuxDevice `0x49`, FM `0x42`, Bluetooth `0x50`, and LINE IN `0x41`. Play the tone twice. Ask DID YOU HEAR THAT? after each path. Do not write the card, SPI, or MCU. Do not send MCU `0x83`/`0x84` or Bluetooth UART bytes.
- Actual: `zcd-aux` now accepts `plan-aux` source `0x41` and `plan-bt` source `0x50`. The tone plays twice, about 2 seconds. Bluetooth and LINE IN listen windows are 8 seconds. Host proto tests passed for sources `0x41`, `0x42`, and `0x50` at UI volume 30. Host `PASS audio_listen_host`. Production dispatch recorded five YES/NO answers. Host `PASS host_0092_ram`. Memory `MEMORY_0092_OK`. Predeploy `PREDEPLOY_0092_OK`. The first five-path image was later replaced after two truncated menu strings were restored. The card was not written.
- Repeat: no. See PREP-0092C-20261224.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0092-audio-listen.md`, `output/0092/predeploy-0092.log`, `output/0092/memory-predeploy.txt`.

### PREP-0092C-20261224

- Purpose: rebuild 0092 offline after restoring `helper.err` and `Tap the $_corner corner` in the menu script. Keep the five-path AUDIO listen list. Do not write the card, SPI, or MCU.
- Actual: Host `PASS audio_listen_host`. Production dispatch recorded five YES/NO answers. Host `PASS host_0092_ram`. Memory `MEMORY_0092_OK`. Predeploy `PREDEPLOY_0092_OK`. Initramfs `82065F03306592BA0F2B122717B4081B4B555E99B91FF2F8EA8C2883891347F7`. Boot script `93A1031B60C8DAC53359CE595D5489251EBB9D4C365BBCBA185A030BB88C0E56`. In-place initramfs `0x81000000-0x8148EFBF`. The card was not written.
- Repeat: no. See PREP-0092D-20261224.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0092-audio-listen.md`, `output/0092/predeploy-0092.log`, `output/0092/memory-predeploy.txt`.

### PREP-0092D-20261224

- Purpose: apply Abe's 9:56 PM ET 0092 deployment conditions. Confirm packaged `devmem` and hardware-control utilities. Start muted, ramp to UI volume 30, play a longer tone, wait for Bluetooth READY, offer HEARD / NOT HEARD / REPEAT / SKIP, keep SKIP from counting as a failed path, restore mute, report camera preview status, watch live knob and keys, and keep MCU/Bluetooth listen-only. Do not write SPI or MCU. Do not send unverified commands.
- Actual: Packaged gzip unpack found executable `devmem`, `i2cget`, `i2cset`, `i2cdump`, `i2cdetect`, `tinyplay`, `tinymix`, `zcd-aux.bin`, `zcd-fm.bin`, `zcd-reg`, and `zcd-input-watch`. AUDIO starts muted, ramps to UI volume 30, plays the 1 second tone four times, and asks HEARD / NOT HEARD / REPEAT / SKIP. Bluetooth and LINE IN wait for READY or SKIP. CAMERA records that reverse preview is not implemented. Host `PASS audio_listen_host`. Production dispatch recorded NOT HEARD, HEARD, NOT HEARD, READY then NOT HEARD, and LINE IN SKIP. Host `PASS host_0092_ram`. Memory `MEMORY_0092_OK`. Image `IMAGE_CHECK_OK`. Predeploy `PREDEPLOY_0092_OK`. Initramfs `447EF3CD4DD1CF51A5B3736FD961488FB8AFA9BEA18EA79679B67EB198F60633`. Boot script `89D035BC0CAB2F090BE8854638C087D84DBD2637F6C5216926E9319250F96D82`. In-place initramfs `0x81000000-0x813d7357`. The card was still unwritten at the end of this offline check.
- Repeat: no. See INSTALL-0092-20261224.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0092-audio-listen.md`, `output/0092/predeploy-0092.log`, `output/0092/memory-predeploy.txt`.

### INSTALL-0092-20261224

- Purpose: install the validated 0092 image after Abe's 9:56 PM ET approval. Write only p2 and the FAT boot script. Keep p3, SPI, MCU, kernel, and recovery DTBs. Verify live hashes, then eject.
- Actual: Pre-install p2 `4D2646B326E4EA0A65E0C28E05F9DC1A33F549C951E2497BC11BD7677C6DD368`. Pre-install p3 `317103ADD38DB962478D498F86C28DF2893396065D595114157283BC61E5D664`. Boot magic `eGON.BT0`. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader. Live p2 `84E8F2118BBFE5297E5D09DF20AFCC6D19E20E46EF618D6642A1F63694564086`. Live p3 unchanged. Live initramfs `447EF3CD4DD1CF51A5B3736FD961488FB8AFA9BEA18EA79679B67EB198F60633`. Live boot script `89D035BC0CAB2F090BE8854638C087D84DBD2637F6C5216926E9319250F96D82`. 12 MHz DTB, kernel, and recovery DTBs unchanged. SPI backup hash unchanged. `VERIFY_0092_LIVE_OK`. Card ejected.
- Repeat: no for this install. The one installed 0092 physical test has now run. See RETURN-0092-20261225. Do not rewrite the card again for this revision.
- Evidence: `output/install-0092.log`, `output/verify-0092-live.log`, `output/eject-0092.log`, `output/dump-p2-0092-live.log`.

### RETURN-0092-20261225

- Purpose: read the returned 0092 card after Abe said the card is back. Check AUDIO HEARD / NOT HEARD / SKIP results, command and register logs, FINISH, and reboot. Do not write the card, SPI, or MCU. Do not write a new image. Leave the card in the reader.
- Actual: Disk 0 and Disk 1 confirmed. Return p2 `84E8F2118BBFE5297E5D09DF20AFCC6D19E20E46EF618D6642A1F63694564086` matches installed 0092. Return p3 `1C8C3EBB2FA3C7534951C628F1F1D0635B8DAA2B159FE1A92C23A42A4C3C6646`. Calibration completed: `swap=0 invert_x=1 invert_y=0`, center `x=404 y=223`. AUDIO ran. Codec tone, AuxDevice `0x49`, FM `0x42`, and Bluetooth `0x50` were NOT HEARD. LINE IN was SKIP. `tinyplay` `rc=0`. AuxDevice `0x44` ACKed. Analog `OM_DACA=0xCC068614` read back. FM 106.7 RSSI 98 stereo 1. CONTROLS saw the knob. CAMERA preview is not implemented. FINISH saved results. Abe first reported that a 2-second hold did not reboot, then corrected at 1:30 PM ET that the reboot did work. Reboot-hold logs are written after SD detach, so they are not on p3. Cabin sound FAIL stands. The card was not written.
- Repeat: no. Leave the card in the PC reader. Do not write a new image until Abe approves that write.
- Evidence: `f1c200s-linux-zcd/output/dump-0092-return.log`, `extract-0092-return.log`, `card-read/extract-0092-return/ANALYSIS.md`.

### PREP-0093-20261225

- Purpose: prepare 0093 offline after Abe asked to use the 0092 results for actual hardware integration. Reverse-engineer factory audio startup, recover amplifier and mute operations, fix the codec-tone mute bug and the Bluetooth volume bug, continue UART decode, implement reverse-camera preview, and map knob and touch volume onto recovered AuxDevice bytes. Keep the graphical interface, RAM-first boot, result saving, and factory reboot. Do not repeat the five 0092 listen paths. Do not raise volume above 30. Do not write the card, SPI, or MCU. Do not send MCU `0x83`/`0x84` or guessed UART bytes. Do not deploy.
- Actual: Factory AuxDevice first-open order recovered: slave `0x44`, write `0x88`, `src src 0x80 0xC0 0xA0 0xE0 0x67 0x77 vol 0x67 0x77`. Mute `0x3F 0x9F 0xBF 0xDF 0xFF`. No factory PA GPIO. Desktop `0xD8FC` sends MCU `0x83`/`0x84`; those frames stay unsent. 0092 UART2 remains `e3 24`, 0 `55 AA`. AUDIO START is one FACTORY STARTUP test with HEARD / NOT HEARD / REPEAT / SKIP. Codec-tone now still sends AuxDevice `plan-vol`. Touch volume re-reads live `audio.vol`. CAMERA shows a TVD preview and asks SEEN / NOT SEEN / REPEAT / SKIP. CONTROLS maps the knob onto AuxDevice volume and restores mute. Packaged `touch`, `insmod`, `lsmod`, `rmmod`, `modprobe`, `devmem`, I2C applets, camera preview, and TVD modules are present and executable. Host `PASS audio_listen_host`. Production dispatch recorded FACTORY STARTUP NOT HEARD and CAMERA NOT SEEN. Host `PASS host_0093_ram`. Memory `MEMORY_0093_OK`. Image `IMAGE_CHECK_OK`. Predeploy `PREDEPLOY_0093_OK`. Initramfs `013C717299DD8F62BCEA6117FA2F3A120BD3CB020D100E7F48C1F960C076F76B`. Boot script `48B8F5F9A8CAC5CCB4C6DF158F78356C5D3BFC6A6631F91AE8689166AF2D6B26`. In-place initramfs `0x81000000-0x81428204`. The card was not written. SPI hash stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.
- Repeat: no. Leave the card in the PC reader. Do not write 0093 until Abe approves that write.
- Evidence: `f1c200s-linux-zcd/docs/zcd7106-0093-factory-startup.md`, `docs/zcd7106-0093-uart-mcu.md`, `output/0093/predeploy-0093.log`, `output/0093/memory-predeploy.txt`, `output/0093/factory-audio-deep.txt`.

### RETURN-0092-20261225-2

- Purpose: read the returned 0092 card after Abe said still no sound, controls worked, and the SD is in the PC. Check AUDIO HEARD / NOT HEARD / SKIP results, command and register logs, CONTROLS, and FINISH. Do not write the card, SPI, or MCU. Do not write a new image. Leave the card in the reader.
- Actual: The first 2:12 PM ET read saw only Disk 0. After Abe said try now, Disk 0 and Disk 1 were confirmed. Return p2 `84E8F2118BBFE5297E5D09DF20AFCC6D19E20E46EF618D6642A1F63694564086` matches installed 0092. Return p3 `733C99047E95EEF27354F654010DF029D7881B682670E0A6E1687A9FB946728A`. p2 has `zcd-0092.cpio.gz` `447EF3CD4DD1CF51A5B3736FD961488FB8AFA9BEA18EA79679B67EB198F60633` and no 0093 image or flag. p3 has no `ZCD7106-20261225-0093` directory. Calibration completed: `swap=0 invert_x=1 invert_y=0`, center `x=397 y=236`. AUDIO ran. Codec tone, FM `0x42`, and Bluetooth `0x50` were NOT HEARD. AuxDevice `0x49` and LINE IN were SKIP. `tinyplay` `rc=0`. AuxDevice `0x44` ACKed. Analog `OM_DACA=0xCC068614` read back. FM 106.7 RSSI 100 stereo 1. CONTROLS recorded 117 knob steps and hardware PASS. CAMERA preview is not implemented. FINISH saved results. Cabin sound FAIL stands. The card was not written.
- Repeat: no. Leave the card in the PC reader. Do not write a new image until Abe approves that write.
- Evidence: `f1c200s-linux-zcd/output/dump-return-now.log`, `check-return-now-p2.log`, `check-return-now-p3.log`, `card-read/extract-return-now/ANALYSIS.md`.

### HARNESS-LABEL-20261225

- Purpose: record Abe's harness-label photo. Name A3 KEY as the ignition wire and A5 as the labeled amplifier/antenna turn-on. Check whether factory firmware or Linux is known to drive A5. Do not write the card, SPI, or MCU. Do not drive any pin from this label alone.
- Actual: Photo `harness-label.jpg` shows A1 Parking Sensor Control Wires +12V, A2 Parking single check, A3 KEY, A4 B+, A5 Power Antenna/amplifier Turn On, A6 Head Lamp, A7 ACC, A8 GND, B1–B8 speaker pairs, 10A FUSE, and RCA A-OUT-R, A-OUT-L, V-OUT1, V-OUT2, V-IN, CAM-IN, ANT. SPI backup hash stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. `mute_para` count is 0. SPI has no `antenna`, `pa_ctrl`, or `pa_gpio` string. Factory firmware and Linux 0092/0093 are not known to drive A5. MCU drive of A5 stays UNKNOWN. The card was not written.
- Repeat: no. A3 KEY function was later recorded as unverified until wiring is confirmed.
- Evidence: `harness-label.jpg`, `HARDWARE_MAP.md`, `f1c200s-linux-zcd/output/check-harness-a5.txt`, `check-harness-sysconfig.txt`, `check-harness-mutepara.txt`.

### INSTALL-0093-20261225

- Purpose: after Abe approved 0093, verify the image, keep A5 amplifier activation open, record A3 KEY as unverified until wiring is confirmed, install 0093, verify, and eject. No SPI or MCU firmware writes. No guessed hardware commands. MCU `0x83`/`0x84` stay unsent.
- Actual: Pre-install review found that live 0092 `/dev/video0` is `sun4i-frontend-m2m`. 0093 camera preview was corrected to open only a TVD-named node. CONTROLS now shows live UI volume. Rebuilt initramfs `B0C66571B80ED41F58266954F3097288A19CB60E5B4C1A5126DDAB28D9A4E14B`. Boot script `85ED527370D4BA1B6E785DC769C9B16BF9681A4DACD4AB7C60B4A788C82D9E15`. Pre-install p2 `84E8F2118BBFE5297E5D09DF20AFCC6D19E20E46EF618D6642A1F63694564086`. Pre-install p3 `733C99047E95EEF27354F654010DF029D7881B682670E0A6E1687A9FB946728A`. Installed p2 `5841C1380C4E6325AC42BD7C2FAFCCA2B269265F96A9A0C6F28DB79350265F60`. p3 unchanged. Kernel, 12 MHz DTB, and recovery DTBs unchanged. SPI backup hash unchanged. `VERIFY_0093_LIVE_OK`. Card ejected at 2:45 PM ET. 0093 has not been booted on the radio.
- Repeat: no. 0093 was later booted on the radio. See RETURN-0093-20261225.
- Evidence: `f1c200s-linux-zcd/output/dump-0093-pre.log`, `install-0093.log`, `dump-0093-live.log`, `eject-0093.log`, `output/0093/predeploy-0093.log`, `output/0093/mcu-amp-offline.txt`.

### RETURN-0093-20261225

- Purpose: after Abe said the SD card is in the PC and there is still no sound, read the returned 0093 card without writing, explain the audio result, and record camera, controls, Bluetooth, and MCU results. Preserve backups. No SPI or MCU firmware writes. MCU `0x83`/`0x84` stay unsent. A5 stays undriven.
- Actual: Disk 1 is the Realtek reader. Return p2 `5841C1380C4E6325AC42BD7C2FAFCCA2B269265F96A9A0C6F28DB79350265F60` matches the installed 0093 image. Return p3 `D816128F8575232893F90C1376E64020DE41F4CCDCAD6B9EFA80AA662827F6C6` holds `ZCD7106-20261225-0093`. Calibration completed. AUDIO factory startup ran: mute, source `0x49`, ramp to UI 30, chip volume `0x09`, analog readback `0xCC068614`, `tinyplay` `rc=0` twice. Abe marked NOT HEARD. `audio.hw` is FAIL. Cabin sound FAIL stands. CONTROLS saw 109 knob steps, net delta `-41`, UI volume stayed 0, no front-panel key. CAMERA loaded TVD as `sun4i-tvd`, then failed because `basename` is missing. REPEAT failed on already-loaded `insmod`. Bluetooth listen ran. UART2 captures are `e3 24`, 0 `55 AA`. MCU test NOT TESTED. FINISH `SD SAVE OK`. SPI backup hash unchanged. Card not written. Card left in the reader.
- Repeat: no. Next is offline analysis of amplifier enable, standby, mute, and MCU `0x83`/`0x84`. Do not send those frames. Do not drive A5. Do not write a new image until Abe approves it.
- Evidence: `f1c200s-linux-zcd/output/dump-0093-return.log`, `output/card-read/extract-0093-return/ANALYSIS.md`, `extract-0093-return/ZCD7106-20261225-0093/`, GitHub `linux-zcd/logs/0093-return/`.

### OFFLINE-0093-UART-20261225

- Purpose: re-read 0093 UART captures and factory firmware after the return. Recover plugin caller, baud, and why UART2 shows `e3 24` instead of `55 AA`. Compare related-board listings. Do not transmit. Do not write the card, SPI, or MCU.
- Actual: SPI hash stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. 0093 UART2 still has 0 `55 AA`. Search window `rx=283 fe=153`. Disconnect window `rx=1654 fe=964`. About 58 percent framing errors. UART0 stayed almost silent. Unpacked `uart_com.drv` names `UART0`, `UART1`, and `UART2`. Plugin caller still unrecovered. Related ZCD7106 listings name TM2313 and TDA7388 or YD7388. Those listings are comparison only. XA-M628B FCC photo chip marks remain unread. Cabin sound FAIL stands. Card not written.
- Repeat: no for this offline read. A later approved listen-only image may compare UART2 receive at 115200 and 460800. See `NEXT_HARDWARE_TEST.md`.
- Evidence: `UART_INVESTIGATION.md`, `HARDWARE_COMPATIBILITY.md`, `f1c200s-linux-zcd/output/card-read/extract-0093-return/ZCD7106-20261225-0093/menu.log`.

### OFFLINE-UART-CADENCE-20261225

- Purpose: measure the 0093 UART2 arrival cadence, test whether a simple baud mismatch turns factory `55 AA` into `e3 24`, and list the factory driver paths that `epos` and `init` actually name. Do not transmit. Do not write the card, SPI, or MCU.
- Actual: SPI hash stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Search and pause stamps show 4-byte UART2 reads about every 0.301 s. Connect mixed 2-, 3-, and 4-byte reads at the 0.100 s poll, with one 19-byte read. A simplified 8N1 resampler of `55 AA 01 83 00 7C` at 460800, 230400, and 57600 sampled as 115200 did not produce `e3 24`. The reverse rates also missed it. `epos` and `init` driver tables do not name `uart_com.drv`. The ramdisk `drv` directory does contain that file. Plugin port index stays unrecovered. XA-M628B first FCC internal-photo page shows the chassis and board outline. Chip marks remain unread. A public 7023B note names silk `ZCD7106-C200S-MAIN-V2.2G`, F1C200S, and 25QH64DHIQ. That is a later board, not this unit. Card not written.
- Repeat: no for this offline read.
- Evidence: `UART_INVESTIGATION.md`, `HARDWARE_COMPATIBILITY.md`, `f1c200s-linux-zcd/output/card-read/extract-0093-return/ZCD7106-20261225-0093/bt-search-ttyS2.stamp`.

### PREP-0094-20261225

- Purpose: incorporate the 0093 return into the next hardware revision. Fix camera preview, add an independent reverse-trigger watch, implement real-time muted knob volume from UI 20, record the 0093 cabin FAIL without repeating factory startup or tone, validate the packaged RAM filesystem, and keep SPI, MCU, A5, and the SD card unwritten.
- Actual: Camera preview uses `${n##*/}` and treats already-loaded TVD `insmod` as success. Reverse watch reads PE11 only. CONTROLS starts at UI 20, logs each knob event, direction, and resulting volume, and stays muted. AUDIO records 0093 cabin FAIL and reads codec, I2C, and GPIO state. MCU listen accepts 115200 and 460800. Packaged check failed closed on missing files, then passed: `PACKAGED_LIBS_OK`, `PACKAGED_CAMERA_PATH_OK`, `IMAGE_CHECK_OK`, `MEMORY_0094_OK`, `PASS host_0094_ram`, `PREDEPLOY_0094_OK`. Initramfs `7B88AEAF78FFD8DDD08219BA4BF9C711ADC8111E05E5D6DC5E85773DF5FED6C3`. Boot script `DFF8CC4F82ED404B97D4B27978F165871CEE6A27E897E7CC3B1E7DCB2D0E3ED3`. In-place initramfs `0x81000000-0x81428c36`. `OM_DACA` playback change decoded as HPVOL 20 to 30 plus HPCOM_FC and COMPTEN. Card not written. SPI hash unchanged.
- Repeat: no. Do not write 0094 until Abe approves that write. Do not rerun 0093 factory startup or tone without a new technical finding.
- Evidence: `NEXT_HARDWARE_TEST.md`, `AUDIO_ARCHITECTURE.md`, `f1c200s-linux-zcd/output/0094/`, `tools/build-0094-initramfs.sh`, `output/check-0094-image.sh`.

### PREP-0095-20261225

- Purpose: correct inherited Lctech boot assumptions and the remaining camera, UART, and controls diagnostic defects after the independent review of `f0e0f7e`. Prepare one combined offline image. Do not write the card, SPI, or MCU.
- Actual: Installed 0093 boot script `85ED527370D4BA1B6E785DC769C9B16BF9681A4DACD4AB7C60B4A788C82D9E15` still runs `gpio clear PE4; sleep 0.1; gpio input PE4`. Factory decode names PE4 `led_b` and PE5 touch `int`. 0095 diagnostic boot skips the PE4 pulse and the inherited DRAM header rewrite. Camera preview stops on `VIDIOC_S_INPUT` failure, uses elapsed timeout and negotiated stride. UART compare covers UART0 and UART2 at 115200 and 460800. CONTROLS reports knob directions, touch, and panel keys separately. `PREDEPLOY_0095_OK`. Initramfs `F2E3DCBB41CDDE270776AB068AE283FC33DB33BA66FB03B3D6EDE0F444D4D98F`. Boot script `3A4858ED7D2215980AEE97AD627A2323E88B2D5BA25FA3912CD2ABC1514C77B5`. Card FAT hashes stayed at the installed 0093 values. SPI hash unchanged.
- Repeat: no. The first offline 0095 hashes were later superseded by the final-correction rebuild. Do not treat the PE4 skip as a proven audio or MCU fix.
- Evidence: `linux-zcd/docs/zcd7106-0095-hardware.md`, `NEXT_HARDWARE_TEST.md`, `output/0095/`.

### INSTALL-0095-20261225

- Purpose: after Abe approved 0095, apply the final corrections, install, verify, and eject. Increase UART capture to 10 seconds per port and baud. Record camera preview and UART capture failures as diagnostic FAIL. Do not classify cabin audio as newly tested if no sound was played. Preserve the graphical menu, RAM-first boot, safe SD removal, touchscreen reboot, and verified 12 MHz SD configuration. Preserve diagnostic records and firmware backups. No SPI or MCU firmware writes. No guessed MCU commands. Do not drive A5. Do not repeat unsuccessful audio sequences.
- Actual: UART default capture is 10 seconds. AUDIO records `cabin not newly tested` and hardware UNKNOWN. Camera and MCU/BT screens record FAIL when preview or capture fails. Rebuilt initramfs `F602C18A2ECDF8A4202AA542CE144D193843FE501837BC585CA724322C6C2F6C`. Boot script `73CDAB37FEC575E4C60DC4212E0DE6AC739349594B00AF79279BEF136C7236AE`. Init `5D2251FC09A83DE2A90057F7DC15DB0D41647C17FD2219B08CAA689B38AB7F90`. Pre-install p2 `5841C1380C4E6325AC42BD7C2FAFCCA2B269265F96A9A0C6F28DB79350265F60`. Pre-install p3 `D816128F8575232893F90C1376E64020DE41F4CCDCAD6B9EFA80AA662827F6C6`. Installed p2 `1157C1028BAD61D6B6F98604BD7EB827285BF98ED4D7F7EA79805DD9256E9C01`. p3 unchanged. Kernel, 12 MHz DTB, and recovery DTBs unchanged. SPI backup hash unchanged. `VERIFY_0095_LIVE_OK`. Card ejected after install. 0095 was later booted on the radio.
- Repeat: no. 0095 was later booted on the radio. See RETURN-0095-20261225.
- Evidence: `f1c200s-linux-zcd/output/dump-0095-pre.log`, `install-0095.log`, `dump-0095-live.log`, `verify-0095-live.log`, `eject-0095.log`.

### RETURN-0095-20261225

- Purpose: after Abe said the SD card is inside, read the returned 0095 card without writing, and record camera, reverse, controls, MCU/UART, Bluetooth, and finish results. Preserve backups. No SPI or MCU firmware writes. MCU `0x83`/`0x84` stay unsent. A5 stays undriven.
- Actual: Disk 1 is the Realtek reader. Return p2 `1157C1028BAD61D6B6F98604BD7EB827285BF98ED4D7F7EA79805DD9256E9C01` matches installed 0095. Return p3 `73051DB3FD608741C72AE43A6BD252EEFB371805C594AAE247488DE0CE53C36F` holds `ZCD7106-20261225-0095` plus the earlier records. Calibration completed. AUDIO recorded the 0093 cabin FAIL and played no sound. Cabin not newly tested. CONTROLS saw 56 clockwise and 55 counterclockwise knob steps, UI volume 20 to 29, no panel key. CAMERA preview opened `/dev/video3` `sun4i-tvd` and captured 52 then 53 frames. Abe did not mark SEEN or NOT SEEN. PE11 stayed 0. MCU UART2 at 460800 captured 33 factory `55 AA` command `0x12` frames, all checksum OK, 0 framing errors. UART2 at 115200 still has 0 `55 AA`. UART0 silent. Bluetooth listen at 115200 still has 0 `55 AA`. FINISH `SD SAVE OK`. SPI backup hash unchanged. Card not written.
- Repeat: no. Abe later confirmed the live reverse-camera picture works, the knob direction is reversed, cabin sound is still silent, and the volume diagnostic displayed MUTE.
- Evidence: `linux-zcd/logs/0095-return/ANALYSIS.md`, `linux-zcd/logs/0095-return/menu.log`, `linux-zcd/logs/0095-return/camera-preview.log`, `linux-zcd/logs/0095-return/mcu-ttyS2-460800.bin`.

### PREP-0096-20261225

- Purpose: prepare 0096 offline after Abe's 4:09 PM ET observations. Correct reversed knob direction, implement unmuted volume and mute, keep UART2 at 460800, add a persistent MCU service, preserve the 0095 camera preview, recover factory commands, and report proposed tests before any deploy. No SPI or MCU firmware writes. Do not transmit.
- Actual: Camera hardware PASS recorded. Knob invert implemented. Default unmuted volume 20. Touch MUTE/UNMUTE added. MCU service defaults to `/dev/ttyS2` 460800 with transmit gated. `0x12` decoded as a clock report. Desktop `0xD8FC` recovered as `0x83` at volume 0 and `0x84` otherwise. `PREDEPLOY_0096_OK`. Initramfs `3C4B282A0836D4FFB62E02F2BCAACD07A87FE0D507BF17C86DFDE58466FFB6EB`. Boot script `CEED4392D95B5F21345FFE493BE747003DF655131978E3C99BA654AB855D75C9`. Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`. Card not written. SPI hash unchanged.
- Repeat: no. Do not write 0096 until Abe reviews the recovered commands and proposed tests and approves that write. Do not send `0x83`/`0x84`/`0x0F`.
- Evidence: `NEXT_HARDWARE_TEST.md`, `linux-zcd/docs/zcd7106-0096-hardware.md`, `output/0096/`.

## 2026-12-25 independent MCU replay

Host build b4dd0db, zcd7106-build:24.04, temporary Linux zcd-mcu-svc 72664 bytes SHA-256 0990D041757274676CEFAB3B4B39BE9966FD48AB8164C7421C0E7E787F02D5E1. No boot image or boot magic. 23 C checks and five replay tests passed including saved 0095, chunk splits, truncation, corruption, evidence preservation and synthetic source/mode transitions. Return p2 and p3 hashes matched. Both SPI backups matched before and after. No new owner observation, hardware action or repeat trip. Rerun host tests on parser changes.

## 2026-12-25 independent 0096 review

0096 offline review. Original gzip and script hashes matched the deployment snapshot, memory and package checks passed. Temporary repaired ARM build from codex/mcu-rx-analysis 302fdc8, gzip 4664032 bytes SHA-256 C8F15CD47F116233DD18ECC77E05D427156136480CAD1AA567445D6C672A051D, script 19434 bytes SHA-256 83DB3089C3C972CE460F30BCF748C323AE0D309B33C13CA16F9080CE801EFD71. Disposable verification build only. No boot sectors or boot magic inspected. MEMORY_0096_OK, IMAGE_CHECK_OK, audio helper host-test, 23 C checks, 6 replay/PTY tests and 3 menu tests passed. Full predeploy including loopback workflow remains pending after integration. Both backup hashes matched. No new owner observations or repeat trip.

### REPAIR-0096-20261226

- Purpose: integrate Codex repairs `b4dd0db` and `302fdc8`, correct remaining issues, rebuild 0096, and rerun the full offline suite. No SD, SPI, or MCU write. No UART transmit.
- Actual: MCU replay now streams past 4096 bytes and does not append to raw evidence. UART capture flushes each read and drains remaining bytes on SIGTERM. Baud and 8N1 are verified. `0x14` source/mode and `0x15`/`0x19` status are logged. MCU and Bluetooth windows require fresh checksum-valid frames. Audio init, register readback, playback, protective mute, and shutdown failures are recorded. Volume zero silences output. Only Linux `KEY_MUTE` toggles panel mute. Volume state files use atomic replace. `PREDEPLOY_0096_OK`. Initramfs `5CDC0E3447ED671A39DEE1B44823D87448FBD7F19C06B20A6256516C32DE6535` (4664408 bytes). Boot script `BDCBA7694F6C5EA0DBC12E23A3A5D79986B587E261B4C366482706D2640248C4` (19434 bytes). Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`. 23 C checks, six replay tests, and three menu tests passed. Card not written. SPI hash unchanged.
- Repeat: no. Do not write repaired 0096 until Abe approves that write. Do not send `0x83`/`0x84`/`0x0F`.
- Evidence: `output/0096/`, `tools/mcu/test_replay.py`, `tools/diag/test_0096_menu.py`.

## 2026-12-26 offline audio and MCU findings

Offline audit 1c5a36f. No radio build, boot magic, SD operation, serial traffic or new owner observation. Four regression tests passed. Interpreter of desktop gate decisions matched 136 synthetic cases. Both SPI backups matched before and after. Both 0093 tone starts had all eleven expected AuxDevice ACKs. Same WAV SHA-256 7BEB68E4386A7D49AD73D9A73970FCF0450EEA6745C87A339025992A97A68613 in saved 0084 FAT and 0093 and rebuilt 0096 archives. No repeat trip.

### GAIN-0096-20261226

- Purpose: independently review Codex `1c5a36f`, separate the three gain stages, rebuild 0096, and publish the reviewed sources. No SD, SPI, or MCU write. No UART transmit.
- Actual: Factory interface 1 clears digital attenuation at startup. Ordinary PLAY volume and digital ioctl `0x3C` are distinct. AuxDevice ioctl 5 sets volume. Ioctl 9 modifies source. Desktop `0xD8FC` is a Boolean mute helper. 0096 now holds DAC Playback Volume at 20, applies headphone and AuxDevice volume from the UI, records before/during/after snapshots, and logs recovered app-state numbers from `0x14` without naming Bluetooth modes. `PREDEPLOY_0096_OK`. Initramfs `5CDC0E3447ED671A39DEE1B44823D87448FBD7F19C06B20A6256516C32DE6535` (4664408 bytes). Boot script `BDCBA7694F6C5EA0DBC12E23A3A5D79986B587E261B4C366482706D2640248C4` (19434 bytes). Init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`. 23 C checks, six replay tests, four menu tests, four factory-audio tests, and the factory audit passed. Card not written. SPI hash unchanged.
- Repeat: no. Do not write this 0096 until Abe approves that write. Do not send `0x83`/`0x84`/`0x0F`. Do not raise volume.
- Evidence: `linux-zcd/docs/zcd7106-audio-gate-audit.md`, `tools/audio/audit_factory_audio.py`, `output/0096/`.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.

## ZCD7106-20261225-0096 PE2 review

- Time: 2026-12-26 about 1:38 AM ET review, offline rebuild after validation.
- Image: repaired 0096 remains off-card. The card still holds 0095.
- Purpose: independently review Codex `47c3244`, verify the factory PE2 and standby findings, and add observe-only PE2 logging. No SD, SPI, or MCU write. No UART transmit. PE2 was not configured or driven.
- Actual: init `0x4B0` calls `0x6AC` and drives PE2 high. `app_root` `0x93A58` calls `0x418B8` and drives PE2 low. `0x93CF0` calls `0x4196C` and drives PE2 high unless source is `0x43`. Init shutdown `0x9D1C`–`0x9D50` drives PE2 low. Host `0x99` and `0x9A` sit beside the standby transitions. `0x82` and `0x98` are separate host requests. Mute `0x83`/`0x84` stay separate. Saved 0093 and 0095 `PE_CFG0` give PE2 mux 7. Electrical role remains a hypothesis. `PREDEPLOY_0096_OK`. Initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes). Boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Card not written. SPI hash unchanged.
- Repeat: no. Do not write this 0096 until Abe approves that write. Do not send MCU commands. Do not drive PE2 or A5.
- Evidence: `linux-zcd/docs/FACTORY_PE2.md`, `tools/audio/audit_standby.py`, `output/0096/`.

## ZCD7106-20261225-0096 display GPIO and snapshot-timing review

- Time: 2026-12-26 about 1:55 AM ET review, offline rebuild after validation.
- Image: repaired 0096 remains off-card. The card still holds 0095.
- Purpose: independently review Codex `47c3244` and `9579c6f`, verify factory display GPIO separation, repair the 0096 playback snapshot race, and publish the verified sources. No SD, SPI, or MCU write. No UART transmit. PE2 was not configured or driven.
- Actual: Factory `display.drv` direct GPIO calls use PE12 and PD pins. No recovered direct call uses PE2. Desktop slots `0x40`, `0x50` and `0x54` open `b:\DISP\DISPLAY`. Selected logs still show 12 `PE_CFG0` mux-7 records and 229 `PE_DAT` bit-2-clear records. The menu now waits for bounded ALSA PCM readiness before the during-playback snapshot. Confirmed active playback requires a live player, `RUNNING` state and an advancing hardware pointer. `PREDEPLOY_0096_OK`. Initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes). Boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. Card not written. SPI hash unchanged.
- Repeat: no. Do not write this 0096 until Abe approves that write. Do not send MCU commands. Do not drive PE2 or A5.
- Evidence: `linux-zcd/docs/FACTORY_PE2.md`, `linux-zcd/docs/PE2_DISPLAY_EVIDENCE.md`, `tools/audio/audit_display_gpio.py`, `tools/diag/test_0096_playback.py`, `output/0096/`.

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

## 2026-12-26 independent Codex aux restore, UART V7.33 and MCU status review

- Purpose: independently review Codex `1817df3`, `b5c0438`, `9f27352` and `54c9cc3`, repair 0096 mute restoration and factory balance/fade, integrate passive MCU decoding, rebuild 0096 offline, and publish verified sources. No SD, SPI, or MCU write. No UART transmit. PE2 and A5 were not driven.
- Actual: mute then unmute previously selected master-only restore. 0096 now invalidates AuxDevice init before mute and restores all speaker channels on the next positive unmuted request. Factory balance/fade matches 961 of 961 combinations. Direct UART_COM is V7.33. Shell startup requests UART2 at 460800. Passive parser logs raw version, BT state, call state and paired steering map. 10 aux-restore tests, 11 playback tests, 5 menu tests, 41 MCU parser checks, 6 replay tests, UART provenance audits and startup audits passed. `PREDEPLOY_0096_OK`. Initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0` (4723407 bytes). Boot script `40BE3A3D9C6AE50D1DC58D33AED44D8C65CDB948C1127CDEEFA9701775A36886` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. Card not written. SPI hash unchanged.
- Repeat: no. Do not write this 0096 until Abe approves that write. Do not send MCU commands. Do not drive PE2 or A5.
- Evidence: `linux-zcd/docs/UART_COM_VARIANTS.md`, `tools/diag/test_0096_aux_restore.py`, `tools/audio/audit_uart_variants.py`, `tools/audio/audit_factory_startup.py`, `output/0096/`.

## 2026-12-26 independent Codex V7.33 status, timestamp freshness and parser review

- Purpose: independently review Codex `b9c700e`, `7be7950` and `4eeadb7`, repair 0096 MCU freshness counting, integrate passive V7.33 decoding, rebuild 0096 offline, and publish verified sources. No SD, SPI, or MCU write. No UART transmit. PE2 and A5 were not driven.
- Actual: previous packaged menu counted 0 of 33 timestamped 0095 clock reports. The repaired menu counted 33. Native frame checks 59, replay tests 7, menu tests 8, playback tests 11, aux-restore tests 10. Nested fixture produced two outer frames in the service, file parser and listen-only helper. Direct V7.33 handlers were independently disassembled. `AUDIT_V733_EXTENDED_OK`. `PREDEPLOY_0096_OK`. Initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes). Boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. Card not written. SPI hash unchanged.
- Repeat: no. Do not write this 0096 until Abe approves that write. Do not send MCU commands. Do not drive PE2 or A5.
- Evidence: `tools/diag/test_0096_menu.py`, `tools/mcu/test_replay.py`, `tools/audio/audit_v733_extended.py`, `output/0096/`.

Same-day rebuild superseded initramfs `13FA1D9ABBA2FA27FA025F024F14462D07B751D4D65BEE098F06E45FDFBCB405` (4725445 bytes) and boot script `775B0AF7C62E84702B6BF5646698B74AB622C47346E88C73010F51270096417E` (19434 bytes). Those earlier hashes came from the first timestamp-repair package. The later rebuild kept the same repaired menu and MCU binaries.

## 2026-12-26 independent Codex D0, 0x9B, 0xA4 and FM ioctl review

- Purpose: independently review Codex `63c3f9a` and `d0b62f9`, verify factory `0xD0`/`0x50`, `0x9B`, `0xA4` and the AUDIO FM ioctl mismatch, and publish verified offline findings. No SD, SPI, or MCU write. No UART transmit. PE2 and A5 were not driven.
- Actual: Codex audit `AUDIT_D0_CONSUMERS_OK`. Integrated audit `AUDIT_D0_CONSUMERS_OK` and `AUDIT_9B_A4_OK`. Three negative checks rejected an altered command, a dynamic argument and a broken call. Existing audio, standby, display, UART, startup and V7.33 audits passed. MCU frame checks 59, replay tests 7, menu tests 8, playback tests 11, aux-restore tests 10. 0095 capture still 33 clock reports and no RX `0x50`. 0096 hashes unchanged. Card not written. SPI hash unchanged.
- Repeat: no. Do not write 0096 until Abe approves that write. Do not send `0x9B`, `0xA4`, `0xD0`, `0x83` or `0x84`. Do not drive PE2 or A5.
- Evidence: `tools/audio/audit_d0_consumers.py`, `linux-zcd/docs/FACTORY_D0_9B_A4.md`.

## 2026-12-26 independent Codex playback evidence and factory HPVOL review

- Purpose: independently review Codex `8169711`, `0ae921b` and `3718746`, verify the factory headphone-59 path and the -92.88 dB model, repair stale playback classification, rebuild 0096 offline, and publish verified sources. No gain increase. No MCU transmit. PE2 and A5 were not driven.
- Actual: helper `B4748163` reported a closed stream ACTIVE from cached `ACTIVE 200`. The repaired helper reported UNCONFIRMED. Independent disassembly confirmed the conditional HPVOL 59 writes and the later ordinary volume path. 0093 playback registers model to -71.28 dB and were NOT HEARD. 0084 already used -92.88 dB and was silent. Playback tests 15, menu tests 8, aux-restore tests 10. `PREDEPLOY_0096_OK`. Initramfs `AE00B17917CA6AEFB5F681AC78F78D477E9142961B1AA73BA00B56512081B795` (4728997 bytes). Boot script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B` (19434 bytes). Gain unchanged. SPI hash unchanged.
- Repeat: no physical test yet. Do not raise gain. Do not send MCU commands. Do not drive PE2 or A5.
- Evidence: `tools/diag/zcd-audio-func.sh`, `tools/audio/audit_codec_start.py`, `output/0096/`.

## 2026-12-26 authorized 0096 diagnostic install

- Purpose: install the verified 0096 diagnostic on the Realtek card after independent review, read back the write, and eject the card. No gain increase. No MCU transmit. PE2 and A5 were not driven. SPI and MCU firmware were not written.
- Actual: Disk 0 `SDDPTQD-1T00-1124-WD` NVMe 1024209543168 boot. Disk 1 Realtek PCIE Card Reader SCSI 127865454592. Precheck p2 `1157C1028BAD61D6B6F98604BD7EB827285BF98ED4D7F7EA79805DD9256E9C01`, p3 `73051DB3FD608741C72AE43A6BD252EEFB371805C594AAE247488DE0CE53C36F`. Wrote p2 offset 8912896 size 536870912 and FAT boot script. Readback p2 `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `AE00B17917CA6AEFB5F681AC78F78D477E9142961B1AA73BA00B56512081B795`. Live helper `0190F86B1126C07F0AA2248A39DB2E094869375C99B80A6C3D5986D11D2C25BA`. Flag `ZCD7106-20261226-0096`. FAT script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B`. Card ejected. `D:` gone. SPI hash unchanged. Radio test not run.
- Repeat: yes, one 0096 AUDIO boot. Do not use RUN ALL for the hearing result. Do not raise gain. Do not send MCU commands.
- Evidence: `output/install-0096.log`, `output/verify-0096-live.log`, `output/eject-0096.log`, `output/card-read/p2-0096-live.ext4`.

## 2026-12-26 0096 radio return

- Purpose: read the returned 0096 card after the car diagnostic. No card write. No MCU transmit. PE2 and A5 were not driven.
- Actual: p2 unchanged `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`. p3 `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Boot magic `eGON.BT0`. Interactive AUDIO started at volume 20. PCM reached RUNNING with hardware pointer 292. `tinyplay` exited 0. Wait-ready then classified FAILED because the player had already exited. Abe tapped NOT HEARD. After-playback `DAC_DPC=0x8002B000` `OM_DACA=0xCCE68614`. AuxDevice plan-vol 20 acknowledged. PE2 unchanged. MCU UART2 460800 received clock, key, `0x33`, `0x34`, `0x14` and `0x19` frames. Transmit stayed gated. CONTROLS PASS. FM reception PASS. SD integrity PASS. RUN ALL later overwrote `audio-result.txt` with the skip record. FINISH saved results. SPI hash unchanged.
- Repeat: no identical 0096 AUDIO rerun. Cabin sound FAIL stands. Do not raise gain. Do not send MCU commands.
- Evidence: `output/read-0096-return.log`, `output/card-read/extract-0096-return/ZCD7106-20261225-0096/`.


## 0103R2 evidence update

See [0103R2 verified results and next tests](../linux-zcd/docs/0103R2-verified-status.md). Bluetooth controls, metadata, seek, reconnect and FM passed. Calls were detected outside the telephone menu. Caller audio was reported silent after cleanup mute. Separate four repeat underruns from eleven clean player completions. Keep remote keys optional and test parking guidelines separately.


**Independent offline 0104 DAC review.** Branch codex/silent-dac-path commits ba0d7c0 and 2f84cd6. Both A2F18A6D and 5160D6DE helpers clear DAC inputs during FM mix restoration and request a split mixer enum. Check actual first-running OM_DACA with tools/audio/read_dac_return.py before interpreting hearing results. 0103R2 has 15 direct DAC samples and one split mux, all DVOL 43 and HPVOL 20. Extra DAC attenuation is a leading candidate. The branch changes mixer routing and validates it, with 59 passing host tests and targeted simulation. No package rebuild, SD access, hardware transmissions, gain increase or new physical result. See linux-zcd/docs/0104-dac-path-review.md.


**Independent 0104 return replay.** Local codex/pcm-write-repair 402da3b and c707423. All ten Linux attempts failed before confirmed RUNNING. Actual TinyALSA 2.0.0 source with simulated ARM kernel fallback reproduces 94/282/564/752 writes and a stale application pointer. One prepare and direct ALSA writes passed all four lengths offline. BACK now exits FULL after checkpoint. See linux-zcd/docs/0104-pcm-reproduction.md. Physical Linux audio unresolved. No image built, card access, hardware transmission or gain change. Do not repeat 0104.
