# 0109 Android Auto startup and splash/art lookup

Offline source and package work. The SD card was not written. `/etc/zcd-aa/allow-wired` stays absent. Runtime verification is not projection.

## 0108 return timings, independently read

From `aa-times.log` and `ui.log` on the 0108 return:

| Check | Total | Mounted to verified |
|---|---|---|
| Background | 36632 ms | 37.69 s to 69.43 s = 31.74 s |
| Manual | 46098 ms | 292.87 s to 332.84 s = 39.97 s |

Codex claim that integrity verification consumed 39.97 s of the manual check is confirmed. The background hash took 31.74 s. UI ready was 3699 ms. Background started at 37096 ms.

0108 cached a successful check for 60 seconds (`Passed (recent)`). The first manual tap at 291697 ms was 217969 ms after the background pass at 73728 ms, so the UI started a new 46 s check. Later taps within 37 s of the manual pass reused `Passed (recent)`. The radio log did not show a post-60 s expiry tap. Codex commit `659237a` keeps a successful check-only result for the UI session. That change is cherry-picked here. It does not shorten the first hash.

## Splash and art

0108 packed `highlander.zrgb` and `splash.zsp` in the initramfs. Runtime PID 1 and the UI both logged `errno=2`. logo preference was 0. Builtin art `art=2`. This was not a UI cwd or chroot miss: ram-init is PID 1 and used absolute paths after the p3 mount.

0108 used GNU cpio hard links. The first name has size 0 and the data sits on the later `usr/share` name. `etc/` sorts before `usr/share`, so the fallback names were pending until the archive end. 0107R3 already missed the same late `usr/share` files with `nlink=1`. 0105R2 drew splash from `/usr/share/zcd/splash.zsp` before the 1.1 MB art was added at the archive end. 0108 Factory Audio Test played WAVs that sit immediately before those late assets, so unpack reached the WAVs. The remaining failure is late unpack of the last names, made worse by hard-link size-0 first names.

0109 packs independent `/etc/highlander-fallback.zrgb` and `/etc/toyota-fallback.zsp` first, with real data and `nlink=1`. `/usr/share/zcd` names are relative symlinks to those files. Lookup tries the `/etc` copies.

## Android Auto startup

The first boot hash of the saved 92-entry p2 deployment remains SD-bound. A cold 19 MB read on the 12 MHz one-bit path is already above 5 seconds. After a successful full hash, 0109 stores the manifest token in `/tmp/zcd-aa-verified` and rechecks only LEHU against the pin. The UI keeps `Passed this session` from `659237a`. Wi-Fi staging waits while `/tmp/zcd-aa-busy` exists. Background AA waits while `/tmp/zcd-net/staging` exists. Check-only runs record `phone_skipped`, `video_skipped` and `first_frame_skipped`.

Genuine projection cannot be physically tested from this package: live permit absent, front USB VBUS unmeasured, no AOA session, no first frame, and the Wi-Fi adapter and phone share one front USB port.

## Offline 0109 package

Build `ZCD7106-20270101-0109`. Initramfs `193C4A820A2A0D4259AD0F759BD222279756A8F93019C19921D1244318272BF8` (5810216 bytes). Packaged UI `C479111AB130847E0303D017DF740C05A6052FB91906E161C9918A584DEE3C3F` (1180396 bytes). Packaged panel service `A4DF130A91FA131676D6D5255136347E2E5EF8A04606CE42E63C6CC44891497E` (678284 bytes). Init `A4B293C7A78CA02E6F71B3304F9BC20161B3B964213998C50D6F634C10FA69A3` (467384 bytes). Wi-Fi kit unchanged `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52`. Boot script unchanged `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1`. Unpacked 13249121 bytes. `/etc/zcd-aa/allow-wired` absent.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=182 failed=0`, `PANEL_UI_TESTS passed=43 failed=0`, `PAGES=36 CENTERS=334 MISSES=0`, `ART_LOOKUP_OK`, `ART_PACK_EARLY_OK`, `AA_UI_RESPONSIVE_OK`, `LEHU_P2_OFFLINE_OK`, `PACKAGE_TESTS passed=444 failed=0`, `RUN_0109_OFFLINE_OK`. Isolated first check 1505 ms and cached check 1036 ms ran on the development computer against a saved p2 extract. Those times are not radio results. The radio 5-second target remains unmeasured.

The SD card was not written. Do not install 0109 until Abe approves that write.
