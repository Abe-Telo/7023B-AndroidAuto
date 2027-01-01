# 0109 combined offline package

Offline only. The SD card was not written. SPI and MCU firmware were not written. No UART, I2C, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer. Linux cabin tone stays unconfirmed. Simulated tests are not radio results.

Build `ZCD7106-20270101-0109` lives in `f1c200s-linux-zcd/output/0109`. 0108 remains installed. 0107R3 recovery and the AA-only 0109 package are preserved.

## Combined artifacts

| Item | SHA-256 | Size |
|---|---|---|
| Initramfs `zcd-0103.cpio.gz` | `58711CF596744B00C050F928C6AF902CAF9A944D6586030B7013A1A01FD97EB5` | 5815560 |
| Flag | `748BFCD98F38F06F85DA23A43B1122F301B03F4F6B9550970929FAB19B026EFB` | 22 |
| Hashes file | `8EC45FFED573A2526616E2CB0630E487B0DD554932AA72B98214ED41852C7B8A` | 2355 |
| Wi-Fi kit | `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` | 1303843 |
| Boot script | `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` | 19309 |
| Boot command | `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` | 19237 |
| Init | `A4B293C7A78CA02E6F71B3304F9BC20161B3B964213998C50D6F634C10FA69A3` | 467384 |
| Packaged UI | `1B35D9D6B01E458FCB33E4A9D6E008CBE81F7163309E5B14A3183B6F2358D0E6` | 1184492 |
| Packaged panel | `A4DF130A91FA131676D6D5255136347E2E5EF8A04606CE42E63C6CC44891497E` | 678284 |
| Packaged audio helper | `1DA76F177D13CCD66985086D46B93D4EE7EB389BD05C5D5EA42273BE15971D43` | 43137 |
| Packaged Wi-Fi worker | `011317EE1DCF1991D7DEAE6673750116317FCBE97033618E2D154B09C5BF7E42` | 10493 |
| Streamed player | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` | 18832 |
| Early art `/etc/highlander-fallback.zrgb` | `7BE97F1D507B762E851F5F3F42F9C895BC67A91D16F33E9D221EDFD8642ED794` | 1121911, nlink 1 |
| Early splash `/etc/toyota-fallback.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` | 99457, nlink 1 |

Unpacked 13260196 bytes, under the 20971520 budget. Gzip 5815560 bytes, under the 6291456 budget. `/etc/zcd-aa/allow-wired` is absent. SPI SHA-256 stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Preserved 0108 initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5`. Preserved 0107R3 initramfs `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5`. AA-only 0109 initramfs `193C4A820A2A0D4259AD0F759BD222279756A8F93019C19921D1244318272BF8` is in `output/0109-aa-only`.

## What the combined tree keeps

Wi-Fi hashes and extracts from a read-only p2 mount, reuses an Android Auto p2 mount, and does not copy the 1.3 MB kit onto 4 MB `/tmp`. Staging starts with the supervisor. Failures persist as labeled `wifi-stage.log` without secrets. Codex `7e4f7d0` still copied onto `/tmp` and is superseded.

Factory Audio Test stays at Settings → Sound with continuous PCM, six hearing classes, large PREVIOUS/NEXT/PLAY/REPLAY/STOP, H/I/J FM comparisons, PLAY STRONG reason on screen, and recovery to DVOL 43, mixer 20, HPVOL 20. D remains DVOL 24, mixer 39, HPVOL 20.

Android Auto keeps a boot-session verification cache, rehashes only LEHU after the first full hash, shows progress and cancel, and waits while Wi-Fi staging is in progress. Independent `/etc` splash and art copies unpack first. `/usr/share/zcd` names are relative symlinks.

Production Bluetooth, FM, calls, camera, touch, encoder, splash preference and recovery packages stay in the tree. PE11 stays input-only. PE2 stays undriven. MCU `0x80` and `0xB9` stay unsent. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound. SSH stays key-only, restricted and user-enabled. No passwords or private keys are stored in git.

## Offline validation

These checks are not vehicle results. Product bytes were not rebuilt after the independent review. The combined package is preserved at `f1c200s-linux-zcd/output/0109-combined-58711cf5` with the same initramfs hash.

Saved log: `f1c200s-linux-zcd/output/0109-review-repairs/0109-offline.log`.

- `UI_TESTS passed=84 failed=0`
- `UI_0107_TESTS passed=76 failed=0`
- `UI_0107R3_TESTS passed=214 failed=0`
- `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=43 failed=0`
- `PAGES=36 CENTERS=338 MISSES=0`
- `FAT_HELPER_PACKAGED_OK`, `FAT_HELPER_HASH_OK`, `AA_WIFI_WAIT_PACKAGED_OK`
- `PACKAGED_WIFI_WORKER_OK` against packaged worker `011317EE1DCF1991D7DEAE6673750116317FCBE97033618E2D154B09C5BF7E42`
- `WIFI_WORKER_P2_STAGE_OK`, `ARM_HASH_EXTRACT_OK`, `ORIGINAL_STAGE_RETURNED_P2_OK`, `ORIGINAL_TMP_COPY_ENOSPC_OK`
- `STAGE_EMPTY_TMP_OK`, `STAGE_FULL_TMP_OK`, `STAGE_REUSE_AA_MOUNT_OK`
- `MISSING_ARCHIVE_OK`, `CORRUPT_ARCHIVE_OK`, `INACCESSIBLE_P2_OK`
- `SUPERVISOR_SCAN_JOIN_RESTART_REPLUG_OFF_FORGET_OK`, `WIFI_SSH_AUTH_STOP_OK`, `WIFI_PROFILE_AND_RECONNECT_OK`
- `PACKAGED_AA_RUNTIME_OK`, `FIRST_FULL_HASH_OK`, `CACHED_CHECK_OK`, `CACHED_SKIPS_LIBRARY_OK`, `CACHED_LEHU_RECHECK_OK`
- `AA_UI_RESPONSIVE_OK duplicate back home cancel cache wait-wifi`
- `LEHU_P2_OFFLINE_OK`, `AA_RUNTIME_CHECK_OK`
- Isolated host `AA_FIRST_CHECK_MS 1355` and `AA_CACHED_CHECK_MS 1493`. Those times are development-computer results against a saved p2 extract. They are not radio results. Earlier unlogged 1529 ms and 1257 ms claims are withdrawn.
- Combined `PACKAGE_TESTS passed=446 failed=0`, `RUN_0109_OFFLINE_OK`
- Preserved 0107R3 `PACKAGE_TESTS passed=442 failed=0`, `PREDEPLOY_0103_OK`, `PREDEPLOY_0107R3_OK`

`test-p2-runtime.sh` and `test-stage-0109.sh` unpack the combined initramfs and use the packaged `p2-runtime.sh` and packaged Wi-Fi worker. Source copies are not overlaid. The UI fixture now drives the production poll that resumes after `Waiting for Wi-Fi staging`. `/etc/zcd-aa/allow-wired` stays absent. Wi-Fi wait remains 60 s. A slower radio hash could still overlap staging.

Do not install 0109 until Abe approves that write. Do not send Abe to the car.
