# ZCD7106 0107R3 offline package

| Item | Value |
|---|---|
| Build | `ZCD7106-20261230-0107R3` |
| Location | `f1c200s-linux-zcd/output/0107r3-gainmute-volbar` |
| Initramfs `zcd-0103.cpio.gz` | `80945A72044C4565B415824BF3A9DBC5E3E82CC89AEF98CF4C0A0975FC23BD90` (5829544 bytes) |
| Boot script `f1c-boot-0103.scr` | `FF3361396F605CB62AA724C30035DB2B634434B6B8CBE91FBFCDE573EEAE38CF` (19309 bytes) |
| Boot command `f1c-boot-0103.cmd` | `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes) |
| Packaged player `zcd-play` | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes) |
| Packaged UI `zcd-highlander` | `26B955E7E9185845336F46A8E2E5FACD7890BDA742FE15B0D9898376BAE5EBB9` (1181020 bytes) |
| Packaged panel service `zcd-panel-svc` | `68D99E391EC47AC676CB1B7807B2D5C01EEB61E052456244378666D491E498BA` (674052 bytes) |
| Packaged audio helper `zcd-audio-func.sh` | `37FBBF6BB9D866746F5593AB9EA60AFD4FF43AA374B5BA23E1DF0465CBEAA2B9` (39442 bytes) |
| Packaged AA launcher `zcd-aa-launch.sh` | `529DC41218408DA21424FAD4A0D618CBB5DB9B1B30400B56A223376AE808BAD3` (2660 bytes) |
| Packaged init | `928BBE7D22E014B24545455F081891C278F918B7F3800E95BF9351BF44D9C209` |
| Installed 0107R3 initramfs | `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` (5829876 bytes) |
| Installed 0107R3 UI | `A38DA99F89CD9DACC28C1874DBBE55F780962BD71EF2725F9DDE1F81F5B4312D` (1176792 bytes) |
| Splash `zcd-splash.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes) |
| Highlander art `highlander.zrgb` | `7BE97F1D507B762E851F5F3F42F9C895BC67A91D16F33E9D221EDFD8642ED794` (1121911 bytes) |
| Packaged touch cal | `invert_x 1` |
| Preserved 0107R2 initramfs | `EDC98F99148F1E00378A7FDA8DE82AAA2EBAEC0B7BC19B76C02F2EC2F21447D6` (5585877 bytes) |
| Preserved 0107R2 boot script | `5CE916363C217A58F5D59B94EE83A4F9E63FCCDF11DED7F89DFA922F61DF04DC` (19295 bytes) |
| Saved 0107R2 p2 | `CEE18F74084C9E8C2B29FB0BBB502D2F2A9C7D9C329A71CAFFDFFA361D77A6D6` (536870912 bytes) |
| Saved p2 LEHU 0.3.0 | `0D13232DF2A4A6BBFF69846F3F7377D7008444F8BA0E8A59685D46DA1FA2EB6A` (6398776 bytes) |

The SD card was not accessed or written for this rebuild. The card holds installed 0107R3 initramfs `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5`. The radio has not booted 0107R3. Last recorded boot magic remains `eGON.BT0`. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No UART, I2C, SPI, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer.

## Verdict

Independent inspection of published PR 41 head `c5645c7` found two remaining defects. A failed Factory Audio Test gain restore muted hardware and logged that ordinary playback stays muted, then restored the pre-test mute preference. With original mute 0, a later unmute request could reopen ordinary playback while production gain was still unrestored. The speaker-test fixture also failed when leftover files remained in `/tmp/zcd-ui`, so a host run could report a false wav-write failure. Forced wav-write failure on `c5645c7` already restored ownership.

PR 41 then advanced to `1c88f85`. That revision kept a hardware mute lock, and `route()` held mute on every source, including an active telephone call. Ordinary playback must stay muted until production gain is restored. An active telephone call still needs the Bluetooth call route.

This rebuild keeps the `c5645c7` telephone, player-failure and saved-p2 Android Auto repairs. After a failed gain restore it saves the restored source, volume and mute, forces the preference mute, holds MCU `0x83` and AuxDevice mute, and blocks ordinary unmute, source unmute and Factory Audio Test play until production gain restore succeeds. An active telephone call may still open the call route. Incoming `call_mode==2` stays muted. After the call the lock remutes. The main loop retries gain restore every 1 second and, on success, recovers the saved preferences. The wavfail fixture now removes leftover `/tmp/zcd-ui` files before writing the blocking file.

The `0107r3-gainmute-volbar` follow-up repairs volume bar, volume up, and knob rotation under the gain-fault lock so they may change the stored volume but cannot clear `pref.mute` or persist `mute=0`. Locked ordinary `route()` calls now finish muted without running factory aux plans, tone, loudness or route-unmute. Preserved prior follow-up `output/0107r3-gainmute` initramfs `204DFDED4DD3A23E5CCF8B12E66ABFABEF3433A19F8F2EFFF1A62BFE8C1789F9` (5831009 bytes) is unchanged on disk.

Factory Audio Test still finishes speaker cleanup before the telephone route. Incoming and active calls during every Code A–H profile restore the original user mute and source after the call when gain restore succeeds. Player fork failure, executable failure and abnormal exit restore production gain, source and mute.

The saved 0107R2 p2 image contains LEHU 0.3.0 and all 92 runtime manifest entries under the OSTree Buildroot deployment `08efc416b4682689f0130b1aa0018bb49dca3b14c5c92bcfb6370cfc3b0eeb60.0`. The launcher discovers that read-only runtime. Actual projection stays disabled. The offline image ships no `/etc/zcd-aa/allow-wired`. Combined gzip size is 5829544 bytes, below the 6291456-byte boot limit.

Remaining Android Auto blockers: front USB-A host and unmeasured VBUS, DRM master, Cedrus after `v4l2-jpeg`, memory including CMA, touchscreen ownership of `event1`, application permissions, and camera/framebuffer handoff. Those blockers do not delay the normal radio release.

## Speaker profiles

| Code | Route and gain | Strong signal |
|---|---|---|
| A | Factory media `0x49`/`0x4D`, DAC mux, DVOL 43, HPVOL 20 | Allowed |
| B | Verified stereo mixer route, DVOL 43, HPVOL 20 | Allowed |
| C | Intermediate digital DVOL 40, HPVOL 20 | Refused |
| D | Progressive digital DVOL 24, HPVOL 20 | Refused |
| E | Intermediate analog HPVOL 22, DVOL 43 | Refused |
| F | Progressive analog HPVOL 32, DVOL 43 | Refused |
| G | Factory AUX `0x41`, DVOL 43, HPVOL 20. Physical AUX remains unverified | Allowed |
| H | Confirmed FM path with Linux DAC mixed in, DVOL 43, HPVOL 20 | Allowed |

Raised digital and analog gain are never combined. Every elevated step reuses `zcd-audio-func.sh` gain restore. Production gain stays DVOL 43, mixer 20, HPVOL 20.

## Offline results

`UI_TESTS passed=84 failed=0`. `UI_0107_TESTS passed=76 failed=0`. `UI_0107R3_TESTS passed=177 failed=0`. `PANEL_UI_TESTS passed=35 failed=0`. `PACKAGE_TESTS passed=441 failed=0`. `PREDEPLOY_0103_OK`. `TOUCH_PIPELINE_OK 172`. `PROD_QUEUE_OK 3`. `DIAG_LIVE_OK`. `AA_LIFECYCLE_OK`. `AA_ARM_GUARD_OK`. `LEHU_P2_OFFLINE_OK`. `RUN_0107R3_OFFLINE_OK`. Unpacked 13400571 bytes, cpio 13419008 bytes, gzip 5829544 bytes, available RAM 26696 kB.

These results are offline, host and package tests. They are not a vehicle verification. Linux cabin tone remains unconfirmed.

## Install

Do not write this follow-up package until Codex reviews it and Abe approves that write. The card already holds installed 0107R3. Do not send Abe to the car. Do not repeat 0107R2.
