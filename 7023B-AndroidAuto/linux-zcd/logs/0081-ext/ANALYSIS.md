# 0081 extended-runner boot, read 2026-12-22 2:23 AM ET

The SD card returned after Abe's physical test. This read did not write the card.

## Preserved dumps

| File | SHA-256 |
|---|---|
| `p3-0081.ext4` original 0081 logs | `AB907107737DC9A0E5373004EBC777CDF399465261EBBB7DDBA003A25C1FBF79` |
| `p3-0081-ext.ext4` returned logs | `F068A7BA2ECF6EA2FBBDB6F70ED26BD885BD3B3CFF72A09FF05A723A55965D13` |
| `p2-0081.ext4` original 0081 root | `3C44BB5F3A8EB3F4A34E6D5E007CF25C07196741C1F2BC80E70A302BFEC485BE` |
| `p2-0081-ext.ext4` after runner install | `9B273F832971AA8D95334F6F5C424C63CCFFDFA366DF474A14481F4229639897` |
| `p2-0081-ext-run.ext4` after this boot | `7ADDE53188A6C3224115BB7ABE640F2CA9539E57EF249575C10FAA6F638EB4FC` |

SPI backup still `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

## Build that executed

Kernel `Linux version 6.18.42 ... #16 Mon Dec 21 23:59:10 UTC 2026`. OSTree `d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf`. On-card `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. DTB `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. That is the 0081 kernel and device tree.

FAT files still match the 1:58 AM ET install:

- `zcd-tests.conf` `F13191F618B4ABED1F677BF258D8788C09C64708038FF6CFA3F39D9F6C04D717`
- `zcd-runner.sh` `C1C58C79FD3517F7761048AB9C737A09786B547587942A33ADB7DBDA8D6664AE`
- `usb-observe` `703B011D1A84DE3568FEC78E0C181C227A368278C5BDCD0EC3031E518C0FF4A9`
- `zcd-mcu-parse` `3EE7E55F26443839A22514043EFC9E42168C22985595582DEC72CD59E7BCA914`

The p2 runner that the boot actually had is not that installed runner. After journal recovery, `/etc/init.d/S47board-probe` is 10931 bytes, SHA-256 `DFAA59526534E66C3E5B18C6D472390BC363E425D770F3CEE1B24F7BF638EDF3`. Those 10931 bytes are the first 10931 bytes of the installed 14943-byte runner. The file ends mid-expression at `_n=$((_n`. `sh -n` reports `Syntax error: Missing '))'`. The installed runner ends by executing FAT `zcd-runner.sh`. The truncated file never reaches that exec.

`/etc/zcd-diag` is the installed text cut to the old 129-byte size. `/etc/zcd-tests.conf` is the installed list plus 14 NUL bytes, restored to the old 858-byte size.

The 1:58 AM ET p2 write used `debugfs`. The dumped image still carried the old journal sequence. The radio replayed that journal at 65 s. Journal replay restored the old inode sizes and left truncated new file data. The install readback hashed the unreplayed image, so it did not catch this.

## Second boot timeline

`messages` contains the original 0081 boot and one later boot.

- p2 journal recovery complete at 65.7 s. Original 0081 mounted p2 at 6.8 s.
- p3 journal recovery complete at 198.9 s.
- `S45aa-stack` wrote a second `aa-stack: skipped, ZCD7106 has no ESP32`.
- USB high-speed device 2 on port 1-1 at 242.5 s, disconnect at 282.3 s.
- USB high-speed device 3 at 282.9 s, disconnect at 294.0 s.
- Last kernel line is crng init at 301.9 s.
- No TVD load. No `DIAG DONE`. No `diag-report.txt`. No baud captures.

0081 USB observe saw only the root hub. 0074 saw the same high-speed connect pattern and later logged `Babble`. This boot's saved log has no babble line and no VID/PID.

## Logs that did not change

| Log | SHA-256 | Compared with 0081 |
|---|---|---|
| `board-probe.log` | `2D43F53DD13A5257C03190BE4D29BDE2A0B2A620AC2332C6B32E3A3BCBE78A4F` | identical |
| `diag-marks.log` | `0E439209CF1E7107B9C6A8D0F03335A24DB43C6FE0863EB31C12CEAC89F2516C` | identical |
| `uart2-raw.bin` | `1891DBABDFD6802F1061519FA69E003BBE746F69823A74349EA816BC551D5701` | identical, 7956 bytes, 0 `55 AA`, 819 `e3 66` |
| `uart0-raw.bin` | `96A296D224F285C67BEE93C30F8A309157F0DAA35DC5B87E410B78630A09CFC7` | identical, 2 zero bytes |

## Test results

| Step | Result | Hardware versus software |
|---|---|---|
| SD boot | Passed. Same 0081 kernel booted. | Hardware boot worked. Journal recovery made root mount take 65 s. |
| Display console path | Kernel bound DRM and fb0. | Driver bind only. Abe's screen observation for this boot is not separately recorded. |
| Touch controller | Kernel bound `1c24800.rtp`. | Driver bind only. This boot did not record touch events. |
| Volume knob device | Kernel bound `soc:knob_pf`. | Driver bind only. |
| USB host | High-speed devices enumerated and disconnected. | Hardware USB activity occurred. AOAP, VID/PID, and a completed phone session are unproven. |
| Extended runner steps wait, usb, uart, mcu, baud, audio, fm, mmc, mem, bt, report | Did not run. | Software failed before the test list. |
| UART / MCU | No new capture. | No new MCU evidence. |
| Audio, FM, Bluetooth observe, SD clock, memory | No new records. | Inconclusive on this boot. Previous 0081 results stand. |
| ESP32 skip | Second skip line written. | Software gate ran. This radio has no ESP32. |

## MCU readback

This boot produced no new UART bytes. Saved UART2 still has zero `55 AA` frames. Factory `READ` remains the MCU asking the Allwinner to send `f:\hsn_6905.bfu` chunks. That is not a flash dump. These results do not reveal a non-destructive MCU firmware readback method. Software extraction is still unproven and still not proven impossible.

## Repeat

Do not rerun 0080 or 0081. Do not rewrite this card until a later approved write uses a journal-safe method. The next runner install must mount the filesystem or otherwise commit the journal, then boot-test the file syntax before any car trip.
