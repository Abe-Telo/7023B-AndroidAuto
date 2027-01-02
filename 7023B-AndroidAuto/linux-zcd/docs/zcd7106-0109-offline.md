# 0109 final offline package

Offline only. The SD card was not written. SPI and MCU firmware were not written. No UART, I2C, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer. Linux cabin tone stays unconfirmed. Simulated tests are not radio results.

Build `ZCD7106-20270101-0109` lives in `f1c200s-linux-zcd/output/0109`. Source commit `9fb6e16`. This offline note is historical. 0109 was later installed; see `zcd7106-0109-live.md`. Combined 0109 `58711CF5` is preserved in `output/0109-combined-58711cf5`. AA-only 0109 `193C4A82` is preserved in `output/0109-aa-only`. The earlier 0109 initramfs `85574471` is preserved in `output/0109-pre-etc-85574471` and is not the final package.

## Final artifacts

| Item | SHA-256 | Size |
|---|---|---|
| Initramfs `zcd-0103.cpio.gz` | `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` | 5815714 |
| Flag | `748BFCD98F38F06F85DA23A43B1122F301B03F4F6B9550970929FAB19B026EFB` | 22 |
| Hashes file | `FCAD04EE81569DA0FDBBABB1B5138B6AE8D78717B9EC3BBC06EF1CE5CB4A2B57` | 2355 |
| SHA256SUMS | `851779FDB5C5A592BEDDC906BB39EED63590EB24A8B008D31B174D5C964E6907` | 968 |
| Wi-Fi kit | `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` | 1303843 |
| Boot script | `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` | 19309 |
| Boot command | `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` | 19237 |
| Init | `A4B293C7A78CA02E6F71B3304F9BC20161B3B964213998C50D6F634C10FA69A3` | 467384 |
| Packaged UI | `496C20BC117D11CA074FCD46B69BD17B1376418B3D4DA2A8756EC70BE8E7E9EF` | 1184492 |
| Packaged panel | `A4DF130A91FA131676D6D5255136347E2E5EF8A04606CE42E63C6CC44891497E` | 678284 |
| Packaged audio helper | `1DA76F177D13CCD66985086D46B93D4EE7EB389BD05C5D5EA42273BE15971D43` | 43137 |
| Packaged Wi-Fi worker | `8C317878209532D2A7BD77B5B6201D7F07EE70D38E72CCA4DE232EDA9779B769` | 11005 |
| Streamed player | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` | 18832 |
| Early art `/etc/highlander-fallback.zrgb` | `7BE97F1D507B762E851F5F3F42F9C895BC67A91D16F33E9D221EDFD8642ED794` | 1121911, nlink 1 |
| Early splash `/etc/toyota-fallback.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` | 99457, nlink 1 |
| Firmware pin | `A72DA690597BFA99D8EB6FC2AB090D18D8AD92AC2BEFD35DB1C9E3662D8D8418` | |

Unpacked 13260708 bytes, under the 20971520 budget. Gzip 5815714 bytes, under the 6291456 budget. `/etc/zcd-aa/allow-wired` is absent. SPI SHA-256 stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Preserved 0108 initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5`. Last recorded boot magic remains `eGON.BT0`. The card was not accessed. The archive emits `.` and `etc` before `/etc/highlander-fallback.zrgb` and `/etc/toyota-fallback.zsp`. A kernel-style fresh unpack created both files.

## What the final tree keeps

Wi-Fi hashes and extracts from a private read-only `noload` mount at `/mnt/zcd-wifi`. It does not copy the 1.3 MB kit onto 4 MB `/tmp`. It does not reuse `/mnt/zcd-p2`. Unmount must succeed before `ready`. `gzip|tar` uses `pipefail`. Firmware hash is checked. Staging defers while Android Auto still owns `/tmp/zcd-aa-session`. A leftover busy file without that session is cleared. Staging starts on Scan or saved reconnect with the T3U present. Failures persist as labeled `wifi-stage.log` without secrets.

Factory Audio Test stays at Settings → Sound with continuous PCM, six hearing classes, H/I/J FM comparisons, PLAY STRONG reason on screen, and recovery to DVOL 43, mixer 20, HPVOL 20. The 0109 helper is packaged, not the 0107R3 helper.

Android Auto keeps a boot-session verification cache, rehashes only LEHU after the first full hash, shows progress and cancel, and waits while a live Wi-Fi worker still holds `/tmp/zcd-net/staging`. Independent `/etc` splash and art copies unpack first.

Production Bluetooth, FM, calls, camera, touch, encoder, splash preference and recovery packages stay in the tree. PE11 stays input-only. PE2 stays undriven. MCU `0x80` and `0xB9` stay unsent. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound. SSH stays key-only, restricted and user-enabled. No passwords or private keys are stored in git.

## Offline validation

These checks are not vehicle results.

- `UI_TESTS passed=84 failed=0`
- `UI_0107_TESTS passed=76 failed=0`
- `UI_0107R3_TESTS passed=211 failed=0`
- `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=43 failed=0`
- `PAGES=36 CENTERS=338 MISSES=0`
- `FAT_HELPER_PACKAGED_OK`, `FAT_HELPER_HASH_OK`, `AA_WIFI_WAIT_PACKAGED_OK`
- `ART_PACK_EARLY_OK`, `ART_PACK_ORDER_OK ['.', 'etc', 'etc/highlander-fallback.zrgb', 'etc/toyota-fallback.zsp', 'bin', 'bin/awk']`
- `KERNEL_EARLY_ASSETS_OK 1121911 99457`
- `WIFI_STAGE_OWNERSHIP_OK` from the worker extracted from this initramfs
- `AA_WIFI_COORD_OK`
- `WIFI_WORKER_P2_STAGE_OK`, `ARM_HASH_EXTRACT_OK`, `ORIGINAL_STAGE_RETURNED_P2_OK`, `ORIGINAL_TMP_COPY_ENOSPC_OK`
- `STAGE_EMPTY_TMP_OK`, `STAGE_FULL_TMP_OK`, `STAGE_PRIVATE_MOUNT_OK`
- `MISSING_ARCHIVE_OK`, `CORRUPT_ARCHIVE_OK`, `INACCESSIBLE_P2_OK`
- `SUPERVISOR_SCAN_JOIN_RESTART_REPLUG_OFF_FORGET_OK`, `WIFI_SSH_AUTH_STOP_OK`, `WIFI_PROFILE_AND_RECONNECT_OK`
- `AA_UI_RESPONSIVE_OK duplicate back home cancel cache wait-wifi`, `LEHU_P2_OFFLINE_OK`, `AA_RUNTIME_CHECK_OK`
- `PACKAGE_TESTS passed=446 failed=0`, `RUN_0109_OFFLINE_OK`

A later test-only follow-up kept the same initramfs `77CAE0FA`. Packaged checks added `PACKAGED_AA_RUNTIME_OK`, `CACHED_SKIPS_LIBRARY_OK`, `CACHED_LEHU_RECHECK_OK`, `AA_TIMING_PACKAGED_OK`, `PACKAGED_WIFI_WORKER_OK` and `STAGE_PRIVATE_MOUNT_OK`. The Android Auto poll resumed after Wi-Fi staging with a live worker PID. Host times `AA_FIRST_CHECK_MS 1326` and `AA_CACHED_CHECK_MS 1149` are development-computer results, not radio results. Combined `58711CF5` tests were not used as the final package.

A separate live run reproduced original 0108 `cp: write error: No space left on device` at 2824 KiB temporary storage. Direct install from the extracted final worker succeeded under the same pressure. The historical 0108 radio cause remains unconfirmed because `/tmp` free space was not logged.

Codex reviewed and verified initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6`. 0109 was later installed. The radio has not booted 0109. Radio results remain unconfirmed. Do not send Abe to the car. See `zcd7106-0109-live.md`.
