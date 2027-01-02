## 2027-01-01 authorized 0109 install

The card now holds `ZCD7106-20270101-0109`. Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6`. Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` at p2 `/boot/zcd-wifi-0108.tar.gz`. Live p2 `B38373DACEAD9BC2225BB3D98F283A2C0F4B7CEBECE53716FB75A295FD7D4A9E`. p3 stayed `0150C863C9F47201344EEF841745D617CD3134979A164C5BD3B7C94116BECED3`. Boot magic `eGON.BT0`. 0108 is kept as recovery. `/etc/zcd-aa/allow-wired` stayed absent. No private SSH key or Wi-Fi password was placed on the card. SPI hashes unchanged. Card safely ejected at 11:31 PM ET. The radio has not booted 0109. Do not send `0xB9`. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0109-live.md`.

## 2027-01-01 0109 final offline package

`ZCD7106-20270101-0109` is prepared offline. Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` (5815714 bytes). Wi-Fi stages from a private read-only `noload` mount and does not copy the kit onto `/tmp`. Android Auto waits while a live Wi-Fi worker still holds staging. Factory Audio Test stays at Settings → Sound. `/etc/zcd-aa/allow-wired` stays absent. This offline note is historical. 0109 was later installed. Do not send `0xB9`. See `linux-zcd/docs/zcd7106-0109-offline.md`.

## 2027-01-01 0108 return

0108 booted into the production UI. Read-only return. p2 unchanged `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A`. p3 `F0288F45A1AF2D11561406E8E486C4FE1BD000A1C02BDFCA391DA2961CD88138`. Wi-Fi package missing or invalid on screen while the returned archive still hashes. T3U present, no driver. LEHU check passed. Factory Audio Test ran; Linux cabin tone stays unconfirmed. This 0108 return note is historical. 0109 was later installed. Do not send `0xB9`. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0108-return.md` and `linux-zcd/docs/zcd7106-0109-live.md`.

## 2027-01-01 authorized 0108 install

The card now holds `ZCD7106-20261231-0108`. Initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5`. Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` at p2 `/boot/zcd-wifi-0108.tar.gz`. Live p2 `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A`. p3 stayed `91746B885A3B5A13BBD06793A10F7C4C7F4E3D40D8D0FA01289D89E6E8946654`. Boot magic `eGON.BT0`. 0107R3 is kept as recovery. `/etc/zcd-aa/allow-wired` stayed absent. No private SSH key or Wi-Fi password was placed on the card. SPI hashes unchanged. Card safely ejected at 12:34 PM ET. This install note is historical. The later radio boot is recorded in the 0108 return note above. Do not send `0xB9`. See `linux-zcd/docs/zcd7106-0108-live.md`.

## 2027-01-01 0108 finish offline package

`ZCD7106-20261231-0108` is finished offline. Initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes). `/etc/zcd-aa/allow-wired` stays absent. Extra KEY_IC types stay logged and unbound. Type 5 is `TYPE5_22A`. Test Mapping still refuses an action without a learned mapping. This finish note is historical. 0108 was later installed. Do not send `0xB9`. `Phase::Identified` and `/tmp/zcd-aa-connected` are not a first frame. Front USB-A stays unplugged until the four contact voltages are measured. See `linux-zcd/docs/zcd7106-0108-offline.md`.

## 2027-01-01 0108 Android Auto readiness combine

`ZCD7106-20261231-0108` is prepared offline. Initramfs `585A06560818F50247E5281AF245A77AFC034DFD238EEE33E9AE7381B836EE84` (5806943 bytes). The Android Auto check stays off the UI thread. `/etc/zcd-aa/allow-wired` stays absent. Extra KEY_IC types stay logged and unbound. Test Mapping still refuses an action without a learned mapping. Card not written. Do not merge. Do not send `0xB9`. `Phase::Identified` and `/tmp/zcd-aa-connected` are not a first frame. See `linux-zcd/docs/zcd7106-0108-offline.md`.

## 2027-01-01 0108 panel evidence and Test Mapping repair

`ZCD7106-20261231-0108` was prepared offline. Initramfs `23571B606C1A5C88A2D2990C39279BC899B260296CD7927881676D919B649E84` (5805645 bytes). Extra KEY_IC types are logged and unbound. Test Mapping refuses an action without a learned mapping. Card not written. Do not merge. Do not send `0xB9`. See `linux-zcd/docs/zcd7106-0108-offline.md`.

## 2026-12-31 0107R3 gain-recovery fault lock

`ZCD7106-20261230-0107R3` was rebuilt offline after Codex reviewed PR 41 at `c5645c7`. Initramfs `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` (5829876 bytes). Card not written. A failed gain restore keeps a hardware mute lock until production gain restoration succeeds.

## 2026-12-31 0107R3 telephone, failure and Android Auto discovery

`ZCD7106-20261230-0107R3` was rebuilt offline after Codex reviewed PR 41 at `82dd655`. Initramfs `ADE12B919F8562DF639C28AD68C269306DB4EAF1873E2417A637F5EE8130419D` (5829627 bytes). Card not written. Speaker cleanup now finishes before the telephone route. Player failures restore production gain, source and mute. Saved p2 LEHU 0.3.0 is discovered read-only. Projection stays disabled.

## 2026-12-31 0107R3 Codex speaker-test repair

`ZCD7106-20261230-0107R3` was rebuilt offline after Codex `4f75fbe`. Initramfs `A570F4364176C9F10CF24544904392E0C2EAC55275B3FB8CD2557834F8766109` (5820821 bytes). Card not written. Speaker-test ownership, hearing records and Code A–H profiles are repaired. Android Auto USB start remains blocked.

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

Independent review of Codex `95b8bb6` confirmed UART_COM V7.33 host `0xB9`: ioctl 17 builder `0x2908`, length 14, each unsigned byte at most 20, string `eq gain err@%d`. No recovered UART_COM ioctl 17 caller was found. Desktop ioctl 17 at `0x2AD0` is `dsk_radio_send.c`. orange.mod ioctl 17 opens `b:\DISP\DISPLAY`. Neutral and default 14-byte values remain unrecovered. Do not guess gains. Do not send `0xB9`. Six saved captures: 23265 valid frames, 0 skipped. Authoritative table: `linux-zcd/docs/MCU_UART_V733.md`. 0102 Bluetooth baseline stands. AUDIO blip FAIL stands. Offline only. Do not repeat 0102.

## 2026-12-27 0102 return

Read-only return after the 0102 radio boot. Disk 0 and Disk 1 confirmed. Card not written. p2 unchanged `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. p3 `20F7CB9A830048C1154B28D515887CDCFD1DA630FF6BEB0B78B35E33F7A81507`. Boot magic unread. FAT script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. SPI hashes unchanged.

Abe reported hearing music, and a small AUDIO blip with no real tone. Bluetooth: factory restore without `0x84` NOT HEARD; raw restore without `0x84` NOT HEARD; factory restore plus MCU `0x84` HEARD; winner `factory-mcu`. First confirmed Linux-boot cabin music. AUDIO tap HEARD is preserved separately from Abe’s later blip report. Player accepted 96000 frames and recorded `drain=OK`. Source `0x49` acknowledged. Volume 20. Sustained Linux AUDIO tone FAIL stands. FM reception PASS rssi=98 stereo=1. Abe tapped FM SKIP. Cabin UNKNOWN. MCU TX 14 complete allowlisted `0x83`/`0x84` writes. PE2 stayed mux 7 data 0. Gain stayed 20. FINISH and SD SAVE OK. Do not repeat 0102. Do not rewrite the card. Do not raise gain. See `linux-zcd/docs/zcd7106-0102-return.md`.

## 2026-12-27 authorized 0102 install

The card holds verified 0102 and was safely ejected. Build `ZCD7106-20261227-0102`. Live p2 `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. Live initramfs `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35`. FAT script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. p3 stayed `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Boot magic `eGON.BT0`. Live package is live-capable. Radio test not run. Do not rewrite the card. Do not repeat 0100. Parked test: confirm build `ZCD7106-20261227-0102`, calibrate if asked, then manually select AUDIO, FM and Bluetooth speaker. AUDIO is a two-second tone at volume 20 with MCU unmute. Bluetooth: connect CAR-KIT, confirm music, then the four speaker-restore stages. FM: WLTW 106.7 with MCU unmute. Mark HEARD, NOT HEARD, REPEAT, SKIP or STOP as offered. FINISH, wait for SAFE TO REMOVE SD CARD, then boot factory firmware with the card removed. Keep volume 20. Do not send `0x0F`, `0x82`, `0x98`, `0x99` or `0x9A`. PE2 and A5 stay undriven. Do not write SPI or MCU firmware. Cabin sound stays FAIL until Abe hears it.

## 2026-12-27 0102 live MCU and speaker diagnostic

Abe named authorization for the next controlled car test: live Bluetooth AuxDevice routing, four-channel speaker restoration, factory and raw Bluetooth source plans, factory MCU mute `0x83` `55 AA 01 83 00 7C` and unmute `0x84` `55 AA 01 84 00 7B`, Linux digital playback with MCU communication, and FM listening with MCU communication. Those frames match UART_COM V7.33 ioctl 2 generic builder serialization. Electrical amplifier enable is unproven and is the purpose of the experiment.

Hardware-test package `ZCD7106-20261227-0102` is live-capable. `/etc/zcd-live.conf` sets `ZCD_LIVE_PACKAGE=1`. Live execute flags are scoped to manually selected AUDIO, FM and Bluetooth speaker stages. Simulation config `/etc/zcd-live-sim.conf` keeps `ZCD_LIVE_PACKAGE=0`. Volume stays 20. UART2 TX is exclusive and allowlisted to `0x83`/`0x84` only. PE2 and A5 stay undriven. Do not send `0x0F`, `0x82`, `0x98`, `0x99` or `0x9A`. Do not modify MCU firmware, enter update mode, write SPI flash, raise gain, or transmit from the development computer.

Offline initramfs `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35` (5045945 bytes), boot script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE` (19434 bytes), boot command `D908574A4C2D04B7D17C0C8F162AAF2237607C85CCBD04066C7182546C5D601F`, init `C1BCBB091F89F373E13BCE64EC1DC035367FEEA1D15262D21F049F517D2CE00F`, menu `E4D0C60120A0956FCBC25BBD93BF5D5DDAE6239042881B0FB0A4D2C44010E843`. `PREDEPLOY_0102_OK`. `PACKAGED_RUNTIME_OK`. `RUN_0102_OFFLINE_OK`. Preserved 0101 initramfs `C3F0B912B7BEFF61ED3C5AFACC1C6075E4CEC98F8CEB937D2D63D54A916C0597`. Card not written. Cabin FAIL stands. Installation waits for a separate write approval. See `linux-zcd/docs/zcd7106-0102-live.md`.

## 2026-12-27 0101 Codex Bluetooth repair integration

Independent review of Codex `6772549`, `52b5dfb` and `a966ab1` confirmed the factory ioctl 4 / ioctl 9 path, the F20 conditional source writes, and the 0100 mute leftover. Codex skip returns omitted cleanup, and the Codex tests did not cover SKIP, STOP, REPEAT, connection skip or live classification. Those defects are repaired. Revised offline 0101 initramfs `C3F0B912B7BEFF61ED3C5AFACC1C6075E4CEC98F8CEB937D2D63D54A916C0597` (5043812 bytes), boot script `3D22FC42F8186CC25EA36AA328F6EFC9922A71AB89CAE05CD59094F1473764DF` (19434 bytes), menu `6FA8DA6D5FDC2A225F249CC05514038B1F9DE66E03661670D1F5D600B86F8A5C`. Previous package `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2` (5042966 bytes) is preserved. Default boot remains simulation. MCU `0x84` and PE2 stay disabled. `PREDEPLOY_0101_OK`. Card not written. Cabin FAIL stands. Do not repeat 0100.

## 2026-12-27 0101 Bluetooth speaker-routing revision

0100 Bluetooth left the processor muted. Factory Bluetooth switch-in requests ON, then desktop `0x8408` writes `0x50` and applies ioctl 9, which becomes `0x54` with saved flag 0. Keep packaged execute flags unset. The revised menu can simulate or, after named approval, apply `plan-bt-factory`. MCU `0x84`, PE2, PE11 and A5 stay off. Do not recommend a muted observe-only car trip. Revised package `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2`. Card not written. See `linux-zcd/docs/zcd7106-0101-bt-speaker.md`.


## 2026-12-27 0101 Bluetooth, MCU and amplifier isolation

Treat 0100 Bluetooth as a listen-only observer after full Aux mute. Do not classify Bluetooth hardware defective from that screen. Factory Bluetooth switch-in needs reverse software 1 from PE11, then source `0x50`. Keep live `plan-bt`, `0x50`, `0x84` and PE2 gated. 0101 observes mute acknowledgements, dry-runs `plan-bt`, redacts `0x15`/`0x19` payloads, and leaves MCU unmute and PE2 disabled. Offline package `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D`. Card not written. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0101-bt-isolation.md`.
## 2026-12-27 0100 MCU and Bluetooth architecture review

Independent offline review after Abe completed 0100 and reported still no sound. Abe also confirmed CAR-KIT Bluetooth starts even when a defective SD image prevents Linux from booting. That observation supports an independently operating MCU or Bluetooth subsystem. It does not prove Bluetooth audio reaches the speakers.

Codex `9eb0387` is confirmed against packaged 0100 menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Live AUDIO reused `_hit`, which also identifies the selected route. Codex renamed that live input to `_audio_touch_hit`. Independent review found the same collision on CONTROLS live volume and renamed it `_controls_touch_hit`. 0100 radio logs show no live mute or stop, so the collision did not trigger on that boot.

0100 START FULL TEST started and completed all ten AUDIO runs. Abe tapped NOT HEARD on every route and on the FAD30 repeat. Owner-reported silence is kept separate from those taps. Each run accepted 96000 frames and recorded `drain=OK`. AuxDevice acknowledged 231 writes. MOD9 wrote `0x4D`. Balance and fade plans matched factory arithmetic. PE2 stayed mux 7 data 0. MCU RX was 2798 mixed frames after AUDIO. First non-clock frame was `0x14` at 00:05:01 during FM.

`0x49 XOR 0x4D = 0x04`. The class map keeps the same input bits. Bit 2 is class loudness until the chip mark is read. Both routes were silent.

Working architecture is a combination: Allwinner headphone analog, AuxDevice source select, CAR-KIT UART status, and MCU mute/enable candidates. UART2 460800 cannot carry stereo PCM. `0x84` is not ready for a controlled test. PE2 remains a factory GPIO of unknown load. `6925C` / AC6925C remains a hypothesis. Offline repair initramfs `699C839521FECC46447306A6E52A5D0724A43197DB599799B25CA7D8E86E5E37` (5034704 bytes) is uninstalled. Card not written. No hardware transmit. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-bluetooth-mcu-audio.md`, `linux-zcd/docs/zcd7106-083-084-qualification.md` and `linux-zcd/docs/zcd7106-bt-audio-diagnostic.md`.
**0100 return 2026-12-27** Review copied logs under `f1c200s-linux-zcd/output/card-read/extract-0100-return/ZCD7106-20261227-0100`. Abe tapped NOT HEARD on every 0100 route and on the FAD30 repeat. Cabin FAIL stands. Ten AUDIO runs accepted 96000 frames and drained. The hearing prompt worked. Do not invent a HEARD result. Do not rewrite the card, raise gain, drive PE2 or A5, or transmit MCU commands. Do not repeat this AUDIO observation. Abe said the next run will change tactic.

**0100 install 2026-12-27** The card holds verified 0100 and is ready for Abe's parked speaker diagnostic. Build `ZCD7106-20261227-0100`. Live p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. Live initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72`. FAT script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5`. p3 stayed `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Boot magic `eGON.BT0`. Do not rewrite the card. Do not repeat 0099. Parked test: AUDIO FULL DIAGNOSTIC at volume 20. START FULL TEST or INDIVIDUAL TEST. For A0100-DAC2S, MIX2S, LEFT2S, RIGHT2S, MOD9, BAL0, BAL30, FAD0 and FAD30: START, leave knob and mute untouched, listen on the car speakers, mark HEARD, NOT HEARD or SKIP. SAVE RESULTS, FINISH, wait for SAFE TO REMOVE SD CARD, then boot factory firmware with the card removed. Keep listen-only UART, PE2 observe-only, no MCU, A5 or gain writes. FM listen stays omitted because 0099 FM NOT HEARD stands. Cabin sound stays FAIL until Abe hears it.

**0100 offline speaker investigation 2026-12-27** Codex `8b8460c` removed three `tail` uses. Independent replay accepted 9/9 saved 0099 verdicts. Codex 5/5 routing claim failed without host `zcd-aux`. Packaged BusyBox qemu replay accepted the nine 0099 logs through HEARD/NOT HEARD/SKIP. Offline 0100 initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes), boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0100 not installed. Cabin FAIL stands. Do not write the card. Do not send Abe until a later write is approved. See `linux-zcd/docs/zcd7106-0100-offline.md`.

**0100 route review** Host dry-run confirmed MOD9 0x4D retains the 0x49 input selector. BAL0/30 and FAD0/30 suppress complementary channel pairs. Factory media slot 0x600 selects 0x49 and Bluetooth selects 0x50. No evidence of raw audio streaming over UART2. PE2 and MCU enable remain unresolved. Branch codex/0100-route-review isolates live touch from route identity, host test passed. Existing archive unchanged. No card access or hardware actions.
**0099 owner confirmation 2026-12-27** Abe confirmed he still did not hear anything after 0099. Cabin FAIL stands. PCM drain and FM reception are recorded. The remaining silence is on the shared analog or enable path. MCU `0x84`, PE2 and A5 stay unproven and gated. Do not rewrite the card or send Abe to repeat 0099.

**0100 offline preparation** Abe confirmed all nine digital runs silent and FM NOT HEARD. Removed tail dependency from menu in codex/0100-proof. Restricted host replay passed 9 originals and rejected 45 altered cases. Five route tests passed with host zcd-aux. No packaged runtime test yet. No image, deployment or hardware action. Do not repeat 0099.

**0099 return 2026-12-27** Review copied logs under `f1c200s-linux-zcd/output/card-read/extract-0099-return/ZCD7106-20261227-0099`. Abe tapped FM NOT HEARD. Cabin FAIL stands. Nine AUDIO runs accepted 48000 frames and drained. Use `audio-run-*/play.log` for `ZCD_PLAY` proof; those files are populated. The menu still classified AUDIO FAIL because `tail` is missing from the initramfs applet list, so `_play_pid` was empty and HEARD/NOT HEARD never appeared. Do not invent an AUDIO hearing verdict. Do not rewrite the card, raise gain, drive PE2 or A5, or transmit MCU commands. Do not repeat this AUDIO observation.

**0099 install 2026-12-27** The card holds verified 0099 and is ready for Abe's parked routing observation. Build `ZCD7106-20261227-0099`. Live p2 `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. Live initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6`. FAT script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB`. p3 stayed `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F`. Boot magic `eGON.BT0`. Do not rewrite the card. Do not repeat 0098. Parked test: AUDIO routes DAC STEREO, MIXER PATH, LEFT ONLY, RIGHT ONLY, then FM LISTEN for WLTW 106.7. Mark HEARD, NOT HEARD or SKIP after each. Keep volume 20, listen-only UART, PE2 observe-only, no MCU, A5 or gain writes. Cabin sound stays FAIL until Abe hears it.

**0099 offline audio routing 2026-12-27** Codex `7afce10` and `46b29aa` were independently checked against the installed 0098 package and copied 0098 logs. Capture repair was incomplete until PID, drain, two-run isolation and hearing checks were added. Window audit now requires 0098 registers, pointers 48020/48026 and first non-clock RX at 00:01:59. Offline 0099 initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes), boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). `PREDEPLOY_0099_OK`. Card not accessed. 0099 not installed. Cabin FAIL stands. Do not repeat 0098. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0099-offline.md`.
# AI_ENGINEERING_HANDOFF.md

**0098 offline replay and menu repair** Both 48000-frame drains followed full Aux channel ACKs with PE2 mux 7. Both after-playback snapshots precede first non-clock RX at 00:01:59. Host TX and electrical amplifier state cannot be inferred. FM reception PASS, hearing skipped. Abe reports silence. Source fix 7afce10 captures current player output before archiving. Four simulated verdict cases and 10 amp tests passed. No image change, SD access or transmission. Do not repeat 0098.

**0098 return 2026-12-27** Review copied logs under `f1c200s-linux-zcd/output/card-read/extract-0098-return/ZCD7106-20261227-0098`. Abe reported still no sound. Cabin FAIL stands. Both AUDIO runs accepted 48000 frames and drained. Use `audio-commands.log` for `ZCD_PLAY` proof; saved `play.log` files are empty because `play` redirects the player there. The menu grepped those empty files, classified AUDIO FAIL, and skipped HEARD/NOT HEARD. FM reception PASS; Abe tapped skip. Do not rewrite the card, raise gain, drive PE2 or A5, or transmit MCU commands. Do not repeat this AUDIO observation.

**0098 install 2026-12-27** The card holds verified repaired 0098 and was safely ejected. Build `ZCD7106-20261227-0098`. Do not rewrite the card. Do not repeat 0097. Parked test: one interactive AUDIO listen and one valid FM listen for WLTW 106.7. Keep volume 20, listen-only UART, PE2 observe-only, no MCU, A5 or gain writes. Cabin sound stays FAIL until Abe hears it.

**0098 boot logo review 2026-12-27** Run `tools/audio/audit_logo_mute.py` and `tools/audio/audit_0098_logo_mute.py` on the SPI backup. Treat saved `logo_type` zero as a bypass of the logo ON and OFF requests only if that configuration is loaded. Do not infer factory `0x84` during startup-logo playback. Keep the restored Codex audits and the independent audits. Keep MCU TX gated, PE2 observe-only, A5 undriven, volume 20. Do not rebuild 0098 for this review. See `linux-zcd/docs/0098-logo-mute.md`.

**0098 amplifier lifecycle review 2026-12-27** Run `tools/audio/audit_0098_amp_lifecycle.py` on the SPI backup and extracted firmware. Treat init `0xA77C` as a boot mute request and `0x2A50` as a headbar event. Do not treat `0x2F08` as ordinary startup restore. Keep MCU TX gated, PE2 observe-only, A5 undriven, source bytes unchanged, volume 20. Do not rebuild 0098 for this review. Do not send Abe to the car. See `linux-zcd/docs/0098-amp-lifecycle.md`.

**0098 drain repair 2026-12-27** Use the repaired offline 0098 package only after Abe approves a write. Previous delay-poll archive `23509674...88F8` is preserved and must not be installed. Current offline archive is `99D67007...AF2A` (5014411 bytes). Repaired player uses nonblocking ALSA drain and terminal pointer checks. Do not change Linux source bytes to `0x46`/`0x4D` without a named approval. Do not transmit `0x83`/`0x84`. Keep volume 20, listen-only UART, PE2 observe-only, no A5 drive. Do not repeat 0097. See `linux-zcd/docs/0098-shared-path-review.md`.

**0098 shared path review** Review codex/0098-shared-audio before packaging. The previous delay poll can hit XRUN at empty. Integrate the bounded ALSA drain only after review and revalidate offline. Source modifier evidence is conditional. Keep MCU TX gated, PE2 and A5 undriven and gain unchanged. See linux-zcd/docs/0098-shared-path-review.md.

**0098 offline playback and FM repair 2026-12-27** Review copied 0097 logs only. Do not access the card. Treat `max_appl=1024` as a sampled pointer, not a proven submitted-frame count. The first FM listen was a valid silent cabin test. The second gain window was invalid after standby. 0098 is offline only: `zcd-play`, per-run AUDIO logs, one FM listen, FM hearing prompt. Keep volume 20, listen-only UART, PE2 observe-only, no MCU transmit, no A5 drive. Do not rewrite the card until Abe approves that write. Do not repeat 0097. See `linux-zcd/docs/zcd7106-0098-offline.md`.


**0097 owner confirmation and log review** Use codex/0097-return-evidence commits d577974 and bfbf94e. Reconcile with latest Cursor branch before building. Stage updated overlay helper into rootfs-overlay in the build workspace. Current card unchanged. Record actual write results, partial writes, prepares, XRUNs and a bounded drain outcome before another tone test. Check common audio routing and amplifier controls separately.

**0097 return 2026-12-27** Review copied logs under `f1c200s-linux-zcd/output/card-read/extract-0097-return/ZCD7106-20261226-0097`. Hearing is NOT HEARD twice. Use `audio-pcm-watch.log` for native RUNNING evidence; the 600 ms shell wait missed RUNNING. Do not treat player exit 0 or `max_appl=1024` as a completed one-second tone. 0097 MCU capture is clock-only. Ask whether FM WLTW was audible. Do not rewrite the card, raise gain, drive PE2 or A5, or transmit MCU commands. Do not repeat this AUDIO observation.

**0097 independent MCU history verification 2026-12-27** Keep installed 0097 for tomorrow's first observation. After the card returns, copy `mcu-svc-rx.bin` and run `python3 tools/mcu/review_rx_history.py`. Do not treat 0x13 `payload[2]` as independent telemetry. Keep `paired_key_map` as payload bytes 3 and 4. 0x33/0x34 look like media duration and position; the source is unverified and does not explain cabin silence by itself. The secondary save repair is in the separate offline candidate only. Do not rewrite the card for that repair. See `linux-zcd/docs/zcd7106-0097-mcu-history-independent.md`.

**0097 pre-trip receive review** Keep installed 0097 for the planned observation. Record the hearing result independently. Review aa6c423 on copied mcu-svc-rx.bin and cbb9edc before a future build. A rare failed second copy could previously go unreported. No evidence of this on 0096.

**0097 independent Cursor verification 2026-12-27** Recheck `e9d1abe` with independent DTB decode, `6100216` with the five reader fixtures and 0096 replay, and `6193a23`/`99bf98d` against 0073/0084/0093/0096 and the public sources. Installed 0097 already has the native watcher. Do not rewrite solely for that watcher. Keep device operations closed. See `linux-zcd/docs/zcd7106-0097-cursor-independent.md`.

**0097 public hardware comparison** See linux-zcd/docs/0097-cursor-brief.md and 0097-car-audio-handoff.md. The native watcher is already installed. Keep device operations closed.

**0097 GPIO ownership review** Check e9d1abe and 6100216. Use review_0097_return.py only on copied logs. Separate observed frame progress, driver errors, hearing, and external enable. No card or radio access. No need to rewrite only to get the native watcher.

**0097 independent Codex review 2026-12-27** Verify `89f9a51` by comparing the six preserved files with the original working copies, then rerun `audit_mute_enable.py` and `audit_factory_linux_enable.py`. Verify `ef8d998` by running the two new fixtures against the unpatched helper, then against the repaired helper. Verify `26ba44d` from the saved p2, not from the audit script alone. Keep the native 2 s watcher distinct from the 1200 ms shell budget. Installed 0097 still has helper `4DF00E63…11F5` and the 600 ms budget. The repaired offline candidate is `output/0097-offline-repair` and is not installed. Do not write the card, raise gain, drive PE2 or A5, or transmit MCU commands. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0097-speaker-review.md`.

**0097 saved image review 2026-12-27** Separate branch codex/0097-live-review preserves Cursor audits (89f9a51) and fixes two shell observer cases (ef8d998). Neither timing nor owner change is installed. Keep the existing native 2 s watcher distinct from shell readiness. Use its first-running registers, same-owner pointer history and hearing mark separately. No repeat of 0096, gain increase or control-line experiments.

**0097 install 2026-12-27** Abe approved the verified 0097 write. Installed p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. FAT boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B`. Live initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B`. p3 stayed `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Boot magic `eGON.BT0`. Flag `ZCD7106-20261226-0097`. The card was safely ejected. Gain stayed at volume 20. 0097 completed; do not repeat it. Do not repeat 0096. Do not raise gain, drive PE2 or A5, or transmit MCU commands.

**0097 predeploy recheck 2026-12-27** Run `tools/host-0097-ram.sh` with `ZCD_0097_OUT` set to `output/0097-staging`. Default `output/0097` still holds the preserved original archive. The staging recheck printed `PREDEPLOY_0097_OK`. Hashes stayed initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` and boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B`. Do not install 0097, raise gain, drive PE2 or A5, or transmit MCU commands. Do not write the card until Abe approves that write. Do not repeat 0096.

**Factory versus Linux enable checklist 2026-12-27** Run `tools/audio/audit_factory_linux_enable.py` on the extracted firmware, SPI backup, V7.33 archive ELF, and the saved 0093/0096 return folders, then `tools/audio/test_factory_linux_enable.py`. Score 0093 ACKs from `menu.log`; the 0093 `audio-commands.log` has `rc=0` and no ACK lines. Treat 0093 labels “ioctl 9” and “delay 10 ticks” as obsolete. Keep factory `MOpen`/ioctl 1 first-open, ioctl 4 source, ioctl 5 volume, MCU requests, PE2, PCM, and cabin hearing separate. Host `0x9F` is the update-start path and stays unsent. Do not rebuild 0097, raise gain, drive PE2 or A5, or transmit MCU commands. Do not repeat 0093 or 0096. See `linux-zcd/docs/zcd7106-factory-linux-enable.md`.

**Mute and enable decode 2026-12-27** Run `tools/audio/audit_mute_enable.py` on the extracted firmware and SPI backup, then `tools/audio/test_mute_enable.py`. Keep four mute stages separate: MCU `0x83`/`0x84`, AuxDevice volume `0x3F`, AuxDevice speaker max attenuation, and SoC headphone bits. Do not treat AuxDevice ioctl 2, `SelMuteflag`, or `paNotMuteBit` as cabin mute. LINE IN `0x96`/`0x97` and Bluetooth `0x88`/`0x8B` stay unsent and separate from mute. Do not rebuild 0097, raise gain, drive PE2 or A5, or transmit MCU commands. Do not repeat 0096. See `linux-zcd/docs/zcd7106-mute-enable.md`.

**Audio finish review 2026-12-27** Run `tools/audio/audit_audio_finish.py` on the SPI backup, extracted `audio.drv`, the suniv codec source and the saved 0096 logs, then `tools/audio/test_audio_finish.py`. Treat `lmute`/`rmute` as raw `OM_DACA` bits 26 and 27. Switch On sets those bits. Do not read a set bit as a muted headphone path. Keep method=1, HPCOM, PCM duration, MCU requests, PE2 and A5 separate. Do not rebuild 0097, raise gain, drive PE2 or A5, or transmit MCU commands. Do not repeat 0096. See `linux-zcd/docs/zcd7106-audio-finish.md`.

**Power-pair review 2026-12-26** Run `tools/audio/audit_power_pair.py` on the immutable SPI backup and `tools/audio/test_power_pair.py` with `ZCD_SPI_COPY` set to that backup. Keep cached source `0x43`, standby window `0x9700`, mute requests, PE2, and A5 separate. Application `0x99` then `0x82` is the allocation-success path. Do not treat saved source `0x43` as a live factory runtime value. Do not transmit `0x82`, `0x83`, `0x84`, `0x98`, `0x99` or `0x9A`. Do not drive PE2 or A5.

**Offline 0x99 and 0x9A review** Branch codex/power-pair from ac1c21f. Run tools/audio/audit_power_pair.py on the local original SPI backup. Set ZCD_SPI_COPY for test_power_pair.py. Keep the standby window ID, cached source, MCU mute, PE2 and harness A5 distinct. The paired transitions do not isolate which signal controls A5. A schematic, traced net or independent passive measurements would distinguish the hypotheses. No hardware action approved.

**Amplifier trace review 2026-12-26** Run `tools/audio/audit_volume_edges.py` and `tools/audio/audit_shared_mute.py` with the immutable SPI backup, then `tools/audio/test_amp_trace.py`. Treat slot `0x628` decisions as host software. Do not infer amplifier power, A5 switching, or a required `0x84` transmit from those decisions. Factory AuxDevice success and the 0096 I2C acknowledgements are separate records. Do not install 0097, raise gain, drive PE2 or A5, or transmit MCU commands without a later named approval. Do not repeat 0096.

**Factory volume and standby trace** Review codex/amp-trace 0499098 and 82dbff8 after ce7d99b. Run audit_volume_edges.py on the immutable backup and audit_shared_mute.py with the same backup and the saved 0096 folder. Distinguish volume steps from direct level selection, software mute requests from MCU output, and A5 from onboard speaker enable. No new deployment or hardware test is proposed.

**0097 drain review 2026-12-26** Independent review of `1788d2d`, `6ea1d98` and `8236943` is recorded in `zcd7106-0097-offline.md`. Run `tools/audio/audit_tinyplay_tail.py` against the preserved archives before any later rebuild. The rebuilt `zcd-pcm-snap` requires the player PID, pairs `appl_ptr` and `hw_ptr`, keeps XRUN across close, and ends with `drain=unknown`. The menu still records the last three watcher lines. A final sample is not drain proof. Do not install 0097, raise gain, change the packaged player, or transmit hardware commands without Abe's separate approval. Do not repeat 0096.

**Offline amplifier review** Run tools/audio/audit_shared_mute.py with the immutable SPI backup and local saved 0096 result directory. Cached ON is only a request. Trace the board connection separately from MCU command meaning. Do not drive PE2 or A5 or transmit commands. Work on codex/amp-trace is independent of the three 0097 review commits.

**Offline playback review after 0097** Review codex/drain-review against e563a5a. Run tools/audio/audit_tinyplay_tail.py with the local Buildroot output directory before rebuilding. It pins the original 0096 and 0097 archives. The revised zcd-pcm-snap requires the player PID and logs max_appl, last_appl, last_hw, queued_at_sample, regression and sticky XRUN. A last pair precedes close and cannot prove lost frames. Next isolate short writes and wait errors with per-write counts and explicit ALSA drain evidence in a separately reviewed player. Do not repeat unchanged 0096 or infer factory gain from PLAY 57.

**0097 offline 2026-12-26** Independent review confirmed both live factory settings copies and the default 30-to-59 headphone mapping. PLAY 57 is a saved value. Ordinary playback use of that value is not proven. 0096 recorded one RUNNING pointer, 292, then a closed register snapshot. `tinyplay` exit 0 does not prove the WAV drained. RUN ALL overwrote the saved hearing summary. 0097 repairs those diagnostic defects and keeps gain experiments disabled. Do not install 0097, raise gain, or transmit hardware commands without Abe's separate approval. See `zcd7106-0097-offline.md`.


**0096 return and factory gain audit** Branch codex/normal-gain based on 500bbc9. Review b45e7c7 (preserve hearing files, first RUNNING gain snapshot, distinguish raw RX bytes from log bytes) and 14a3aec (audit_normal_gain.py). Merge the 0096 return documentation from the current workspace. Do not repeat 0096 or increase gain. Confirm actual PCM duration and output before attributing silence to A5.

**0096 return 2026-12-26** Abe ran interactive AUDIO and marked NOT HEARD. PCM reached RUNNING at hardware pointer 292, then the player exited 0 before the diagnostic captured a second advancing pointer. After-playback `DAC_DPC=0x8002B000`, `OM_DACA=0xCCE68614`, HPVOL 20, DVOL 43. AuxDevice volume 20 byte `0x13` was acknowledged. PE2 stayed mux 7, data bit 0. MCU receive continued. No UART transmit. Cabin sound FAIL stands. Do not treat the RUN ALL `audio-result.txt` overwrite as the hearing result.

**0096 install 2026-12-26** The verified 0096 diagnostic was installed. p2 `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`. FAT boot script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B`. p3 then `73051DB3FD608741C72AE43A6BD252EEFB371805C594AAE247488DE0CE53C36F`. The card was safely ejected after that install. Gain stayed at volume 20. The later 0096 radio boot is recorded in the return note above.

**0096 playback and gain review 2026-12-26** Independent disassembly confirmed the Codex HPVOL 59 sites. The setting is conditional and is not the later factory playback volume. Saved 0093 playback used headphone volume 30 and digital field 33, nominal codec model -71.28 dB, and Abe marked NOT HEARD. 0084 already used the same -92.88 dB requested fields as 0096 and was silent. Do not raise gain from the factory startup constants. The rebuilt 0096 package rejects stale ACTIVE. AUDIO is one second: tap AUDIO, tap START, leave controls alone, then mark HEARD or NOT HEARD. RUN ALL skips that hearing prompt. MCU transmit stays gated. PE2 stays observe-only.

**Offline review 2026-12-26** Codex `63c3f9a` and `d0b62f9` were independently disassembled. `0xD0` is not classified as an amplifier command. `0x9B` and `0xA4` stay unsent. Do not deploy. Do not transmit.

Complete technical handover for the 7023B / `ZCD7106-6925C-V2.0` radio.

Verified against files, hashes, the 0090 photos and videos, the 0090 return read, the offline 0091 validation, the approved 0091 install, the 0091 return read, the approved 0092 install, the 0092 return read, the offline 0093 preparation, the second 0092 return read, Abe's harness-label photo, the approved 0093 install, the 0093 return read, the approved 0095 install, and the 0095 return read on 2026-12-25. 0088 started Linux and panicked before `/init`. 0089 booted to the RAM diagnostic menu and left a p3 record. 0090 booted, completed calibration, and ignored every later menu tap. 0091 booted, completed calibration, started named tests from menu taps, and saved results at FINISH. 0092 booted, ran AUDIO at UI volume 30, and saved results at FINISH. 0093 booted, ran factory audio startup at UI volume 30, and saved results at FINISH. Abe marked FACTORY STARTUP NOT HEARD. Cabin sound FAIL stands. CONTROLS recorded 109 volume-knob steps. CAMERA loaded TVD and then failed because `basename` is missing. 0095 booted and saved results. UART2 at 460800 captured factory `55 AA` frames. Abe confirmed the live reverse-camera picture works, the knob direction is reversed, cabin sound is still silent, and the volume diagnostic displayed MUTE. 0096 is prepared offline and is not installed. The card is in the PC reader. A3 KEY function stays unverified until its wiring is confirmed. A5 amplifier activation stays an open investigation. Do not drive unknown pins. Do not rely on a conversation summary alone. The 12:31 AM handover is a starting point. Abe's 1:03 AM, 1:11 AM, 1:19 AM, 1:32 AM, 1:36 AM, 1:44 AM, 2:19 AM, 2:30 AM, 1:19 PM, 1:34 PM, 1:46 PM, and 2:01 PM instructions stand. Software development has resumed. Motherboard inspection is postponed. The 0081 diagnostic application is the standalone hardware diagnostic track. The 2:19 AM ET return showed a deployment failure: the 1:58 AM ET `debugfs` p2 write did not survive journal replay. Abe approved the journal-safe repair at 2:30 AM ET. That repair is installed as `ZCD7106-20261222-0081R1`. The 1:19 PM ET return showed that 0081R1 completed `DIAG DONE`. Abe named 0081R1 the known-working diagnostic baseline at 1:34 PM ET.

Read `AGENTS.md` and `PROJECT_STATE.md` with this file. MCU detail is in `MCU_REVERSE_ENGINEERING.md`. Test detail is in `TEST_HISTORY.md`. Pins are in `HARDWARE_MAP.md`. Priorities are in `DEVELOPMENT_ROADMAP.md`.

## Project objective

Build a fast, reliable custom operating system for this head unit, with genuine Android Auto and the original hardware functions: display, touch, buttons, knobs, audio, Bluetooth, FM, reverse, camera, and steering-wheel controls.

Keep the original SPI firmware and MCU V129.49 recoverable. Boot custom software from the front microSD slot. Do not use the SPI chip as the development target.

## Architecture

- Faceplate 7023B. Platform `ZCD7106-6925C-V2.0`. MCU string `V129.49`.
- Main processor: Allwinner F1C200S class, ARM926 MIDR `0x41069265`, 64 MB DDR. Package mark unread.
- Factory software: Melis/ePDK on the 8 MB SPI NOR, JEDEC `1C 70 17`.
- Secondary processor: separate MCU. Chip marking unread. JieLi AC6925C / BR21 is a hypothesis.
- Boot order: SD `eGON.BT0` at card offset 8192, then SPI, then FEL.
- Custom Linux: Buildroot image in `f1c200s-linux-zcd`, SD boot, original SPI left in place.
- Candidate Android Auto receiver: LEHU / FastCarPlay. Not a factory checkbox. P-Link is mirror screen.

## Current deployment state

Checked after the 0097 return and the offline 0098 repair on 2026-12-27. The card still holds 0097. This session did not access the card. 0098 is offline only.

| Item | State |
|---|---|
| SD image | Kernel remains 0081. Diagnostic revision `ZCD7106-20261226-0097`. `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. Installed p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. Initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B`. Boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B`. 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. |
| Card location | Safely ejected after the 0097 install. `D:` is gone. |
| Safe to remove | Yes. Live verify matched, then the card was ejected. |
| Latest physical test | 0097 return. AUDIO twice NOT HEARD. Linux FM cabin FAIL. Factory speakers PASS. Do not repeat 0097. |
| Prepared next revision | Offline 0098 initramfs `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` is not installed. Do not write the card until Abe approves that write. Do not raise gain. |
| Latest diagnostic records | p3 `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E` holds `ZCD7106-20261225-0096` plus the earlier records. The 0097 install left p3 unchanged. |
| Operations running | No SD write, no SPI write, no MCU operation. |
| Raw boot-magic re-read this session | `eGON.BT0` before and after the 0097 write. |
| MP5 backup | Present. Rechecked after the 0097 install. Hash `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. |
| MCU backup | Does not exist. |

Disk 0 is the NVMe boot drive `SDDPTQD-1T00-1124-WD`. Never write it.

## Git state

The workspace root is not a git repository. Worktrees:

| Path | Branch | HEAD | Notes |
|---|---|---|---|
| `wt-drm29-da59` | `cursor/mp5-custom-0001-da59` | `bbe8466` | Many untracked diagnostic scripts and binaries. Remote `https://github.com/Abe-Telo/7023B-AndroidAuto.git`. |
| `wt-gh-linux-da59` | `cursor/linux-diag-images-da59` | `6b7665a` | Tracks origin after the complete 0093 return docs. Untracked `SHA256SUMS.txt`, `release-id.txt`, `upload-0074.json`. Local `main` is `2ac6a8f`. `origin/main` is `135644c`. |
| `f1c200s-linux-zcd` | `cursor/zcd7106-wired-104c` | `6f4ee12` | Large uncommitted modifications plus untracked ZCD patches 0067–0076 and diagnostic overlay. Remote `https://github.com/mbt28/f1c200s-linux.git`. |
| `wt-gh-findings-e179` | `cursor/drm04-drm28-findings-e179` | `e6f5b49` | Published DRM04–DRM28 notes. |
| `wt-spi-104c` | `cursor/spi-recovery-104c` | `2ac6a8f` | SPI recovery docs. |

Other local branches in `wt-drm29-da59`: `cursor/drm29-dram-gate-da59` `1ca1eeb`, `main` `271df3c`.

Abe asked at 2:19 AM ET to commit and push relevant source, diagnostic results, and documentation to GitHub. Do not publish proprietary firmware binaries or sensitive information.

## Uncommitted work

- Workspace-root handover documents live at `C:\Users\School\Documents\Android-auto`. Copies were published to `Abe-Telo/7023B-AndroidAuto` under `7023B-AndroidAuto/handover/` in commit `1faf306`.
- `f1c200s-linux-zcd` has the live Linux port and 0081 runner sources, mostly uncommitted.
- `wt-drm29-da59` has untracked SRAM diagnostic scripts, FEL/BT/DRM leftovers, and listen scripts.

## Relevant source files

- Factory backup: `wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin` and `wt-gh-linux-da59/7023B-AndroidAuto/backups/spi-original.bin`
- Extracted MP5: `wt-drm29-da59/7023B-AndroidAuto/firmware/extracted/`
- Factory pins: `tmp-5885e7e95db641bf/7023B-AndroidAuto/sdcard/diag/factory-script-pins.txt`
- Linux tree: `f1c200s-linux-zcd/`
- 0081 runner: `f1c200s-linux-zcd/rootfs-overlay/etc/init.d/S47board-probe`, `rootfs-overlay/etc/zcd-tests.conf`, `rootfs-overlay/usr/bin/uart-ts`, `uart-55aa`, `cam-preview`
- MCU unpack: `f1c200s-linux-zcd/output/mcu-re/`
- Images: `f1c200s-linux-zcd/output/images/sdcard-0074.img` through `sdcard-0081.img`
- Older project notes: `DEVICE_PROFILE.md`, `RESEARCH.md`, `COMPATIBILITY.md`, `TEST_RESULTS.md` in the 7023B worktrees. Those notes lag the Linux and MCU work. Prefer this handover set for current state.

`f1c200s-linux-zcd/docs/display.md` and `docs/audio.md` describe the Lctech Pi, not this radio.

## Verified so far

- Front microSD is BootROM SDC0. SRAM and Linux both boot from the card.
- CPU id, factory clocks, 64 MB DRAM.
- SPI backup and 16 Dec 2026 recovery.
- Factory panel 800×480 and PWM backlight PE12. Linux console is usable.
- Resistive touch works and is slow.
- Volume knob PF4/PF5 works.
- 0080: Abe saw a camera image.
- Factory MCU protocol format `55 AA | length | command | payload | checksum`.
- FW Update MCU is a UART file server for `f:\hsn_6905.bfu`. It is not a flash dump.
- 0081 reusable listen-only runner works from FAT `zcd-tests.conf`. The 1:58 AM ET extended runner install did not survive journal recovery. The 0081R1 repair installed a FAT launcher on a clean p2 journal.
- MCU receive `0x13` is the factory key report. `key_ic` posts those keys as event `0x1A` and can send host `0x9D`.
- Factory FM path is `fm.drv` on TWI0, not the MCU UART.
- Steering-wheel setup opens `b:\INPUT\KEY_IC`. No separate MCU wheel command was found.
- Factory Bluetooth UI opens `b:\USER\UART_COM`. CAR-KIT stayed available during SD boot. Linux HCI absence does not mean Bluetooth is off.
- `usb_host0.drv` reads 6 I2C bytes from slave `0x58` after command `0xAA` and compares them with ASCII `HSNPLK`.
- 0081 tone was inaudible. Abe heard no tone. Mixer headphone path stayed off and `OM_DACA` stayed 0. That audio result is inconclusive. It is not an external amplifier or MCU failure.
- Listen-only classifier `f1c200s-linux-zcd/tools/uart-listen-decode.py` reports 0 `55 AA` and 0 `AA 55` in saved UART2 captures.
- Listen-only parser `f1c200s-linux-zcd/tools/mcu/zcd-mcu-parse` rechecked 0081 UART2 at 1:40 AM ET: 0 factory frames, 819 `e3 66` pairs.
- Userspace `UART_COM` opens pass name and mode `r+` only. `MOpen` takes port in `r2` and baud in `r3`. Default baud is 115200. The factory UART index is still unrecovered. `MOpen` setup starts the receive thread and does not send a `55 AA` handshake. `app_root` ioctl 16 sends host `0xA8`. Receive `0x12` can send host `0x0F`.
- Bluetooth ioctl 8 returns the receive `0x14` source byte. Ioctl 9 returns the mode byte. Ioctl 10 and 11 use the 30-byte buffers filled by receive `0x15` and `0x19`. Host `0x95` sends the Bluetooth name. Host `0x8C` sends one keypad character. Host `0x94` is sent when receive source becomes 3. Other Bluetooth host payloads are recovered. Their meanings stay UNKNOWN. Do not transmit them.
- Factory `init` loads `audio.drv`, opens `b:\AUDIO\CTRL`, and uses ioctl `0x2D` `CLOSE_DEV`.
- Factory playback default is codec interface 1. Ioctl `0x29` is `CHANGE_IF`. Ioctl `0x5C` is `GET_INTERFACE`.
- PD7–PD11 are LCD_D11–D15 mux 2 while the panel is on. IIS mux 3 on those pins conflicts with the LCD. IIS pin request runs only if CHANGE_IF selects IIS.
- `debugenable=0`. Debug TX is PF4 mux 3, which is also the volume knob. A live MCU debug console is not shown.
- Factory source setter `desktop.mod` `0x8330` accepts `0x41`, `0x42`, `0x43`, `0x49`, and `0x50`. FM uses `0x42`. AUX uses `0x41`. Bluetooth region uses `0x50`. Music default is `0x49`.
- Factory `AuxDevice.drv` opens `b:\BUS\TWI0`. The live write helper uses 7-bit slave `0x44`. A bit-bang helper writes address byte `0x88` and has no callers. Command bytes match PT2313/TDA7313: volume clamp `0x27`, bass OR `0x60`, treble OR `0x70`, speakers OR `0x80`/`0xA0`/`0xC0`/`0xE0`, audio switch OR `0x40` or `0x44`. `desktop.mod` opens `b:\USER\AUX`. Chip mark unread. No `PT2313`, `TM2313`, or `TDA7313` string is in the extracted firmware.
- `app_config` `audio_id=0`, comment `0 NO 1;YES`. That flag does not erase `AuxDevice.drv` or the live `0x44` ACK.
- Factory `fm.drv` uses TWI0 slave `0x10` with random 8-bit register access. That matches QN8035-style registers and does not match RDA5807 sequential writes from `0x02` / reads from `0x0A`. No `RDA5807` or `QN8035` string is in the extracted firmware.
- Linux never initializes AuxDevice. Do not send guessed I2C commands.
- Harness A3 KEY label text is KEY. Its function stays unverified until the wiring is confirmed. Harness A5 is labeled Power Antenna/amplifier Turn On. Amplifier activation stays an open investigation. Factory `mute_para` count is 0. Factory firmware and Linux are not known to drive A5. MCU drive of A5 stays UNKNOWN. Do not drive unknown pins.

## Currently being developed

Nothing is running on the radio. 0086 is the verified hardware baseline. The second 0092 boot left cabin sound FAIL. 0093 is installed: recovered factory AuxDevice startup, listen-only UART parse, TVD-only camera preview, and knob/touch volume mapped onto recovered AuxDevice bytes. MCU `0x83`/`0x84` stay unsent. 0081R1 remains the known-working fallback. Direct PC communication remains blocked by front USB-A. Do not require another Android Auto test yet. Next physical test priorities: reverse-camera preview, volume knob, front-panel buttons, factory audio startup, Bluetooth and MCU communication.

## Outstanding technical problems

1. No MCU firmware backup.
2. UART2 at 460800 yielded 33 valid factory clock reports on 0095. Earlier 115200 captures with `e3 66` and `e3 24` do not establish button IDs. Bluetooth and audio state transitions remain unverified.
3. Front buttons, second knob, reverse PE11, and steering-wheel movement did not appear on watched SoC pins.
4. Cabin audio stayed silent on 0074, 0082, 0084, and 0085. 0086 established FM reception on WLTW 106.7 and ran both cabin listen windows. MCU `0x83`/`0x84` were not sent. Cabin sound is UNKNOWN until Abe reports what he heard. Do not classify 0086 cabin sound from the logs alone.
5. Linux saw no HCI Bluetooth controller. CAR-KIT was still available during SD boot.
6. Camera hsync-lock status disagrees with the visible 0080 picture.
7. 0086 verified 12 MHz diagnostic DTB limit, 1-bit. Uncached p2 reads were 1139757 bytes/s. Storage integrity passed. Production source uses the verified 4 MHz limit.
8. Front USB-A cannot be joined to the PC. VBUS unmeasured.
9. Saved Linux logs still show no completed AOAP session. Abe stated at 2:19 AM ET that Android Auto, Waze, and touch previously worked. Remaining goals are performance, hardware integration, and reliability.
10. SoC package, MCU chip, amplifier chips, and board silk are unphotographed. The harness label is photographed. A5 drive remains UNKNOWN.
11. The 1:58 AM ET p2 `debugfs` write did not survive ext4 journal replay. The 0081R1 repair corrected that deployment failure. The 0081R1 radio boot completed.

## Current tasks and status

| Task | Status |
|---|---|
| Permanent handover documents | Updated 2026-12-22 1:45 PM ET after the 0081R1 offline decode. |
| MCU update-handler investigation | Finished. No backup produced. |
| 0081 car test | Finished. Do not rerun. |
| 0080 car test | Finished. Do not rerun. |
| Reusable diagnostic runner | 0081R1 radio boot completed 1:19 PM ET. Launcher survived. All observe steps `STEP OK`. `DIAG DONE` at 326 s. |
| Offline UART2 / `key_ic` decode | Continued 2026-12-22 1:17 AM ET. No `55 AA` or `AA 55` recovered. UART index still unrecovered. |
| Factory audio architecture | Accepted 2026-12-22 1:32 AM ET. Codec path, LCD/IIS pin conflict, ioctls `0x2D`/`0x29`/`0x5C`, debug console. AuxDevice `0x44` decode continued 1:45 PM ET. Chip unconfirmed. |
| Corrected audio diagnostic | Prepared earlier. Not deployed. Do not repeat 0074. |
| Original-firmware bench session | Postponed. Motherboard photographs are not available. |
| MCU protocol parser | Listen-only `zcd-mcu-parse` written and host-tested 1:40 AM ET. Saved 0081 UART2 still has 0 factory frames. |
| Motherboard photo | Not on file. Not a prerequisite for software work. |
| LEHU / Android Auto on this board | 0074 started LEHU. Saved logs show no completed AOAP session. Abe reports earlier Android Auto, Waze, and touch. Production track. Source now refuses ESP32 `bt on`/`wifi on`, adds LEHU USB udev rules, and records USB ids at LEHU start. Not deployed. |

## Exact next engineering steps

1. Read the seven root documents. Recheck SPI hash and card state if a write is later proposed.
2. 0093 return is recorded. Cabin sound FAIL stands. Factory AuxDevice startup ran and Abe marked NOT HEARD. Camera preview failed on missing `basename`. CONTROLS saw the knob. MCU test was not run. A3 KEY function stays unverified until wiring is confirmed. A5 amplifier activation stays open. Do not drive unknown pins. Do not send MCU `0x83`/`0x84`. 0095 is installed. Do not write another image until Abe approves it. Do not rerun 0086.
3. Continue host-side development on both tracks. Do not create another diagnostic framework.
4. 0081R1 remains the known-working fallback. Do not rerun 0081R1, 0082, 0083, 0084, 0085, or 0086.
5. 0093 uses UI volume 30, inside the factory 0–39 table. Do not send MCU `0x83`/`0x84`. Do not add undocumented tuner writes. Do not transmit guessed UART bytes.
6. Validate drivers on the diagnostic track before putting them in the production image.
7. Software MCU extraction remains open. Motherboard extraction stays postponed.
8. Preserve original firmware and all existing diagnostics. Update `PROJECT_STATE.md`, this file, and `TEST_HISTORY.md` after any new finding.

## Decisions made by the project owner

- Never write Disk 0.
- Only Disk 1 may be written, and only after approval.
- Do not write the 8 MB SPI chip except a named recovery Abe approves.
- Do not write MCU V129.49.
- UART listen-only. No MCU, amplifier, or codec write commands without a named approval.
- Front USB-A stays unplugged from the PC.
- Relevant third-party firmware may be downloaded for offline analysis only. Never install unverified firmware.
- Hardware commands need technical verification before execution. Owner approval alone is not safety.
- Software MCU extraction is not established and not proven impossible.
- CAR-KIT Bluetooth operated during SD boot. Missing Linux HCI is not missing Bluetooth.
- Abe heard no tone during 0081.
- 0081 audio is inconclusive because the headphone path was off. Do not classify it as an amplifier or MCU failure.
- The factory audio architecture investigation is accepted.
- Speculative research is paused.
- SD image development is paused.
- Do not deploy until a later review.
- Factory playback is the SoC codec. Do not enable I2S on PD7–PD11 while the LCD is on.
- Do not repeat 0074.
- Equipment list, connection diagrams, and exact capture procedure wait on motherboard photographs.
- Verify electrical levels and pin assignments before connecting any equipment.
- Investigate read-only MCU extraction only after the physical processor is confirmed.
- Preserve original firmware and all existing diagnostics.
- Do not commit or push without approval. Abe approved the 2:19 AM ET publish of source, diagnostic results, and documentation.
- Pause additional SD diagnostic builds.
- Do not rerun 0080 or 0081.
- Abe approved the journal-safe p2 repair at 2:30 AM ET. That repair is installed as 0081R1.
- Prefer a small FAT config change over rewriting the 613 MB image.
- Countdowns are 5 seconds.
- Genuine Android Auto is the goal. P-Link is not that goal.

## Approaches that failed, and why

- Front USB-A to PC: two host ports, both source 5 V.
- Password guessing: only 1234 opened logo selection.
- Incomplete SPI-A: tail still `0xA5`.
- Lctech `sdcard.img`: wrong panel, touch, and board.
- Nearby-model dumps: different platform strings and boards.
- SRAM display after DRM10: DRAM held the intended frame; the glass often showed something else.
- 0076 diagnostic: hung before DIAG DONE.
- Repeated GPIO/KEYADC/PE9/PE10/PE11 watches: same silent result through 0081.
- FW Update MCU as backup: it serves a BFU file; it does not read MCU flash.
- ESP32 Bluetooth path: this radio has no ESP32.
- Treating a successful register write as a cabin result: 0074 powered the codec and the cabin stayed silent.

## Useful external research

- F1C200S datasheet: http://whycan.com/files/members/1510/Allwinner_F1C200s_Datasheet_V1_1.pdf
- WhyCan boot order: https://whycan.com/t_1746.html
- linux-sunxi sunxi-tools: https://github.com/linux-sunxi/sunxi-tools
- mbt28/lehu: https://github.com/mbt28/lehu
- mbt28/FastCarPlay: https://github.com/mbt28/FastCarPlay
- mbt28/f1c200s-linux: https://github.com/mbt28/f1c200s-linux — Lctech board, not this radio
- JieLi BR21: https://kagaimiq.github.io/jielie/chips/br21/
- jl-uboot-tool: https://github.com/kagaimiq/jl-uboot-tool
- Project source list: `wt-drm29-da59/7023B-AndroidAuto/references/SOURCES.md`

A nearby 7018B `ZCD7106-6925-V2.0` / `ZCD7106-C200S-MAIN-V2.2A` listing is an MP5 SPI dump for a different faceplate. It was not downloaded. No matching V129.49 MCU dump from this radio was found. A nearby dump is not this radio.

## Resume point

Repaired 0096 is prepared offline. Initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD`. Boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA`. The card still holds 0095 and is in the PC reader. Camera hardware PASS. Knob direction reversed on 0095. Cabin sound FAIL stands. UART2 at 460800 is the verified MCU receive path. `0x12` is a clock report. Recovered unsent frames: `0x0F` `55 AA 01 0F 00 F0`, `0x83` `55 AA 01 83 00 7C`, `0x84` `55 AA 01 84 00 7B`. Do not write the card until Abe approves that write. Do not write SPI or MCU. Do not transmit. Do not drive A5. Preserve original firmware, 0081R1 fallback files, 0086 dumps, and all existing diagnostics. Diagnostic source stays on `cursor/linux-diag-images-da59`. See `UART_INVESTIGATION.md`, `AUDIO_ARCHITECTURE.md`, `NEXT_HARDWARE_TEST.md`, and `zcd7106-0096-hardware.md`.

## 2026-12-25 independent MCU replay

wt-codex-mcu on codex/mcu-rx-analysis, commit b4dd0db based on Cursor 9dd59b0. From 7023B-AndroidAuto/linux-zcd/tools/mcu run make test test-replay under Linux. File replay now prints to stdout only. Use saved mcu-svc-rx.bin with --file and redirect stdout separately. Source/mode start at -1 (unknown). Correlate future 0x14 transitions with 0x15/0x19 reports before assigning Bluetooth or audio meanings. Keep TX off. No integration into the prepared image.

## 2026-12-25 independent 0096 review

Local branch codex/mcu-rx-analysis contains b4dd0db then 302fdc8 on 9dd59b0. Integrate both into the Linux tree and sync the actual build workspace before rebuilding. Run make -C tools/mcu test test-replay, python3 tools/diag/test_0096_menu.py and full predeployment. Reconcile the root handover with both Cursor branches. No new physical test or transmit authorization.

## 2026-12-26 repaired 0096 integration

Integrated `b4dd0db` and `302fdc8` into `cursor/linux-diag-images-da59`, then corrected remaining shutdown, truncated-replay, capture-path, and audio-timeout issues. Synced the build workspace and rebuilt 0096. Fresh hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded. `PREDEPLOY_0096_OK`. 23 C checks, six replay tests, and three menu tests passed. Cabin audio, Bluetooth transactions, and MCU `0x83`/`0x84`/`0x0F` remain unverified on hardware. Card not written.

## 2026-12-26 offline audio and MCU findings

Codex commit 1c5a36f on codex/mcu-rx-analysis adds the offline audit and tests in tools/audio and docs/zcd7106-audio-gate-audit.md. This work came after 302fdc8. Review before interpreting 0096 AUDIO. Trace remaining factory gain clients offline. Do not increase volume or transmit.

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
