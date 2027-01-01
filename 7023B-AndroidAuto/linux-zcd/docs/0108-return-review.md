# 0108 independent return review

Evidence comes from the saved 0108-return copy under `f1c200s-linux-zcd/output/0108-return`. No live card or radio access. Linux cabin tone stays unconfirmed.

## Wi-Fi

USB detected the TP-Link T3U. Checkpoints stayed `t3u=1 driver=0`. The owner string matches installed `stage()` failure wording. Modules load only after staging. The returned p2 archive matches `56fccb71736770dd66631807fdf29a6463c534f4df2242d2ca80e609ccf0ad52`. Packaged ARM BusyBox can hash and extract that archive. The vehicle failure step remains unknown. Worker stdout and stderr went to `/dev/null`. No `wifi-stage.log` was saved.

Installed 0108 copied the 1.3 MB archive onto 4 MB `/tmp`. Offline replay of that original worker succeeds when `/tmp` has room and fails with ENOSPC when 4 MB `/tmp` is already full. That is a real hazard, not a proven live cause. Codex `7e4f7d0` added labels and still copied onto `/tmp`. The 0109 repair hashes and extracts from a read-only p2 mount and does not copy the kit onto `/tmp`.

## Android Auto

`aa-times.log` shows background verification in 36632 ms and manual verification in 46098 ms. Mounted-to-verified intervals were 31.74 s and 39.97 s. The 0108 check-only UI forgot a pass after 60 s. The first manual tap was 218 s after the background pass, so a new 46 s check ran. Codex `659237a` keeps `Passed this session`. `Hosts 1 / devices 1 / AOA no`. No projection.

## Splash and art

0108 packed `highlander.zrgb` and `splash.zsp`. Runtime PID 1 and the UI logged `errno=2`. Builtin art `art=2`. Splash preference `logo=0`. GNU cpio hard links left the first `/etc` names at size 0 until the late `usr/share` data arrived.

## Speakers

`factory-audio.log` holds 35 recorded attempts. `ui.log` also starts attempt 36 (`B` strong) and then restores without a recorded result. Ten Code D attempts: 7, 8, 9, 10, 12, 29, 30, 31, 32, 33. Click/pop classified on D attempts 8 and 33. D used raw DVOL 24, mixer 39, HPVOL 20. A stayed DVOL 43, mixer 20, HPVOL 20. Mixer 39 is `63 - 24`, not a second gain stage. Nominal digital increase `(43-24)*1.16 = 22.04 dB` is a DVOL model, not cabin SPL. PLAY STRONG was refused on elevated C–F. H attempts 22 and 23 accepted 96000 frames and drained as `unmarked-no-tone`. No `heard` result. Owner faint D sound is unreproduced. H radio buzz is consistent with the FM path. PCM completion is not cabin sound. Leftover C–F gain recovered to DVOL 43, mixer 20, HPVOL 20.

The 0109 Factory Audio Test redesign keeps Settings → Sound, uses continuous PCM, splits H/I/J FM comparisons, and shows PLAY STRONG unavailability on screen. Offline tests are not cabin sound.
