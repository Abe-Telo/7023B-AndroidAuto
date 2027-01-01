# 0108 independent return review

Evidence comes from the saved 0108-return copy under output, including p3/zcd-ui. No live card or radio access.

## Wi-Fi

USB detected the TP-Link. The worker returned the generic staging error before modules(). This cannot prove the kernel driver failed to load. The returned p2 archive matches 56fccb71736770dd66631807fdf29a6463c534f4df2242d2ca80e609ccf0ad52 and unpacked under packaged ARM BusyBox with substituted mount and unmount. The vehicle failure step remains unknown.

Offline change 7e4f7d0 uses a bounded copy, retains SHA-256 before unpacking, checks extracted files and distinguishes failures on screen. 659237a persists fixed labels to zcd-ui/wifi-stage.log. Run bash tools/wifi/test-stage-return.sh IMAGE.cpio.gz KIT.tar.gz inside an isolated Docker with ARM binfmt. STAGE_RETURN_OK covered mount failure, missing archive, failed unmount, checksum rejection, successful staging and cached readiness. No real mounts, driver, association or SSH session were tested.

## Android Auto

aa-times.log shows background verification in 36.632 s and manual verification in 46.098 s. Mounted to verified intervals were 31.74 and 39.97 s. The old check-only UI forgot a pass after 60 s. 659237a displays the earlier pass for that UI session. The wired launch branch is unchanged. test_aa_responsive.c passed in a disposable root with 220 s old evidence. Initial verification remains slow. No projection observed.

## Speakers

factory-audio.log shows 10 D attempts with click marks at 8 and 33. Owner tentatively heard a faint sound, unreproduced. D uses raw DVOL 24 versus A 43 with HPVOL 20 on both. Nominal digital increase is 22.04 dB. H attempts 22 and 23 mixed FM and DAC. Both accepted 96000 frames and drained. The WAV generator makes two 350 ms sweeps and one 900 ms sweep separated by 100 ms gaps. Its 20 ms fades do not imply repeated restarts. Neither software drain nor pops establish analog output.

Next isolate D at unchanged gain with a silent interval and a recognizable sustained tone inside one continuous stream. Keep the same source, gain and MCU unmute throughout. Compare H against an FM-only interval separately. Record faint, distinct, click, buzz and uncertain separately. No gain or UART changes in this review.
