# ZCD7106 0107R4 offline package

| Item | Value |
|---|---|
| Build | `ZCD7106-20270101-0107R4` |
| Location | `f1c200s-linux-zcd/output/0107r4` |
| Initramfs `zcd-0103.cpio.gz` | `BA9A3CC70B3DEA8FFB0BCC701F75D2A8F4FEA8C12C8F58ECCA3749057BEB9A63` (5830808 bytes) |
| Boot script `f1c-boot-0103.scr` | `B33817A51C5233DA5721BC5CDB8EB22BA6AE875EB6C6626E2944C95442A13830` (19309 bytes) |
| Boot command `f1c-boot-0103.cmd` | `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes) |
| Packaged player `zcd-play` | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes) |
| Packaged UI `zcd-highlander` | `8A3BE4497B91F18EC6AAA8A1AF6D182BE86FE8713BFC39A9938CE7729D009471` (1176792 bytes) |
| Packaged panel service `zcd-panel-svc` | `8699A2004AFFD0AC73A8EF863AD51D130B5184C445AFC302FB1098256259A0B2` (674052 bytes) |
| Packaged audio helper `zcd-audio-func.sh` | `37FBBF6BB9D866746F5593AB9EA60AFD4FF43AA374B5BA23E1DF0465CBEAA2B9` (39442 bytes) |
| Packaged AA launcher `zcd-aa-launch.sh` | `529DC41218408DA21424FAD4A0D618CBB5DB9B1B30400B56A223376AE808BAD3` (2660 bytes) |
| Packaged init | `2675BD05EDF55CFF2BB39A27AF62EC5C9745C3947EC771EC599740FC52BE5F66` |
| Splash `zcd-splash.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes) |
| Highlander art `highlander.zrgb` | `7BE97F1D507B762E851F5F3F42F9C895BC67A91D16F33E9D221EDFD8642ED794` (1121911 bytes) |
| Packaged touch cal | `invert_x 1` |
| Preserved 0107R3 initramfs | `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` (5829876 bytes) |
| Preserved 0107R3 boot script | `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` (19309 bytes) |
| Preserved 0107R2 recovery initramfs | `EDC98F99148F1E00378A7FDA8DE82AAA2EBAEC0B7BC19B76C02F2EC2F21447D6` |
| Live 0107R3 p2 | `A84EB697A2F0B2F57A76E2B9723A961765BA3764AA9081B8968C53C177C6B5E4` |

The SD card was not written. A read-only check of the mounted FAT boot script stayed `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1`. The card still holds 0107R3. 0107R2 recovery remains on p2. Last recorded boot magic remains `eGON.BT0`. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No UART, I2C, SPI, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer. `f1c200s-linux-zcd/output/0107r3`, `0107r3-deploy` and `0107r3-return` were not overwritten.

## Verdict

0107R3 left saved `day_bri=40`. Live `max_brightness=8` maps UI 40 and 50 to sysfs 4 / duty 32. The owner reported a fully dark screen. This package raises the Highlander backlight floor from 40 to 60. UI 60 maps to sysfs 5 / duty 64. Saved `day_bri` and `night_bri` below 60 clamp to 60 on pref load.

Production gain stays DVOL 43, mixer 20, HPVOL 20. Touch cal stays `invert_x 1`. PE11 stays input-only. PE2 stays undriven. MCU `0x80` is not sent. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound until learned. 0107R2 recovery packaging from the 0107R3 build is kept. Combined gzip size is 5830808 bytes, below the 6291456-byte boot limit.

## Offline results

`UI_TESTS passed=84 failed=0`. `UI_0107_TESTS passed=76 failed=0`. `UI_0107R3_TESTS passed=164 failed=0`. `PANEL_TESTS_OK`. `PANEL_UI_TESTS passed=35 failed=0`. `FEATURES_OK`. `RETURN_R1_OK`. `FOCUSED_GAIN_OK`. `GAIN_RECOVER_OK`. `BUILD_0103_OK`. `PACKAGE_TESTS passed=441 failed=0`. `PREDEPLOY_0103_OK`. `RUN_0103_OFFLINE_OK`. `TOUCH_PIPELINE_OK 172`. `DIAG_LIVE_OK`. `AA_LIFECYCLE_OK`. `AA_ARM_GUARD_OK`. `LEHU_P2_OFFLINE_OK`. `RUN_0107R3_OFFLINE_OK`. `PAGES=36 CENTERS=329 MISSES=0`. Unpacked 13396343 bytes, cpio 13414912 bytes, gzip 5830808 bytes, available RAM 26696 kB.

The first full package-test run printed `PACKAGE_TESTS passed=440 failed=2` on `stop at a_mixer` and `stop at every audio stage (10)`. An isolated rerun of the same package tests printed `PACKAGE_TESTS passed=441 failed=0`. The later finish run also printed `PACKAGE_TESTS passed=441 failed=0`.

These results are offline, host and package tests. They are not a vehicle verification. Linux cabin tone remains unconfirmed. The 0107R4 backlight floor is not owner-confirmed on the glass.

## Install

Do not write the card until Codex reviews 0107R4 and Abe approves that write. Do not send Abe to the car. Do not repeat 0107R2. Do not install this package over the current 0107R3 card without that approval.
