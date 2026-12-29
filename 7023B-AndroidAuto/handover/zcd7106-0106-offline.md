# ZCD7106 0106 offline package: Highlander production interface

| Item | Value |
|---|---|
| Build | `ZCD7106-20261228-0106` |
| Location | `f1c200s-linux-zcd/output/0106` |
| Initramfs `zcd-0103.cpio.gz` | `EB98D9D2ABF19352C0AC2469F92ECFF8572A20C7AE739BA3A120970F3842C912` (5218745 bytes) |
| Boot script `f1c-boot-0103.scr` | `3DEF37BD46B715068ABFE1F3B3A4EE24FAA004E05AD5904AE10FB45BF398B79F` (19295 bytes) |
| Boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes) |
| Local splash asset `zcd-splash.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes) |
| Local Highlander art `highlander.zrgb` | `7BE97F1D507B762E851F5F3F42F9C895BC67A91D16F33E9D221EDFD8642ED794` (1121911 bytes) |
| ARM UI `zcd-highlander` | 749536 bytes |

0106 is the first integrated Highlander production interface. Startup draws the factory Toyota splash, then the native 800x480 home screen. The complete 0105R2 diagnostic remains packaged and opens from Settings → Diagnostics, with RETURN TO HOME. `/etc/zcd-ui-diag` or a missing UI falls back to the diagnostic menu.

Codex review of the first 0106 package found nine production-path defects. That rebuild opened the FM and Bluetooth routes, restored speaker attenuation on unmute, transferred MCU ownership around diagnostics, restarted production touch and knob helpers, opened the telephone route on answer, kept the knob watcher alive, applied knob changes only when the watched value changed, followed ringing/active/idle call screens, and loaded the camera wrapper before preview.

A later Bugbot pass on that rebuild still found four live-path defects. This package applies call volume on incoming and active pages, adopts the tuner-reported frequency after seek and scan, requires a one-shot Bluetooth confirm when MCU evidence is stale, and caches home artwork after the first load.

The previous offline 0106 hashes are superseded: initramfs `0AF7057D2623F25481526A2677F0E07961065E2E245DE1D7F37CC890C5CDDFFB` (5217812 bytes), boot script `35E3EC4915F23C92605F4A45299F3A5238059C29529EE1FC11DCA662FE985F09` (19295 bytes). Earlier first-package hashes remain historical: initramfs `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes), boot script `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB` (19295 bytes).

The 0105R2 output is unchanged: initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. The SD card was not accessed. No hardware transmission, SPI write or MCU change was made. Latest physical return remains 0104. 0105R2 was installed and ejected at 8:17 PM ET on 2026-12-28. No newer radio return was present.

Offline validation: `UI_TESTS passed=74 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Unpacked 11851721 bytes. Available RAM figure from the build environment is 26696 kB, the same figure recorded for 0105R2. Framebuffer consumption is 800x480x32 = 1536000 bytes.

See `zcd7106-0106-architecture.md` and `zcd7106-0106-coverage.md`. Wait for Codex review before any SD deployment.
