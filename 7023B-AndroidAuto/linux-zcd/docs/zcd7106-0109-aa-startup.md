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

0109 packs `.` and `./etc` before independent `/etc/highlander-fallback.zrgb` and `/etc/toyota-fallback.zsp`, with real data and `nlink=1`. The kernel unpacker does not create missing parent directories when it opens a regular file. `/usr/share/zcd` names are relative symlinks to those files. Lookup tries the `/etc` copies. GNU `cpio -id` can create a missing parent, so a host unpack is not the kernel check.

## Android Auto startup

The first boot hash of the saved 92-entry p2 deployment remains SD-bound. A cold 19 MB read on the 12 MHz one-bit path is already above 5 seconds. After a successful full hash, 0109 stores the manifest token in `/tmp/zcd-aa-verified` and rechecks only LEHU against the pin. The UI keeps `Passed this session` from `659237a`. Wi-Fi staging defers while `/tmp/zcd-aa-busy` and `/tmp/zcd-aa-session` both exist, without sleeping in the request handler. A leftover busy file without the session directory is cleared. Background AA and a manual check wait while a live Wi-Fi worker PID still holds `/tmp/zcd-net/staging`. A leftover staging file after the worker exits is cleared. Check-only runs record `phone_skipped`, `video_skipped` and `first_frame_skipped`. Markers remain scheduling hints, not an atomic lock.

Genuine projection cannot be physically tested from this package: live permit absent, front USB VBUS unmeasured, no AOA session, no first frame, and the Wi-Fi adapter and phone share one front USB port.

## Offline 0109 package

The AA-only initramfs `193C4A820A2A0D4259AD0F759BD222279756A8F93019C19921D1244318272BF8` is preserved and is not the final package. Final 0109 hashes are in [zcd7106-0109-offline.md](zcd7106-0109-offline.md). Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` (5815714 bytes). Packaged UI `496C20BC117D11CA074FCD46B69BD17B1376418B3D4DA2A8756EC70BE8E7E9EF`. `/etc/zcd-aa/allow-wired` absent.

This offline note is historical. Codex reviewed and verified initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6`. 0109 was later installed. The radio has not booted 0109. Radio results remain unconfirmed. See [zcd7106-0109-live.md](zcd7106-0109-live.md).
