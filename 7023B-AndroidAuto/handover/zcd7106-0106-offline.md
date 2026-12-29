# ZCD7106 0106 offline package: Highlander production interface

| Item | Value |
|---|---|
| Build | `ZCD7106-20261228-0106` |
| Location | `f1c200s-linux-zcd/output/0106` |
| Initramfs `zcd-0103.cpio.gz` | `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes) |
| Boot script `f1c-boot-0103.scr` | `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB` (19295 bytes) |
| Boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes) |
| Local splash asset `zcd-splash.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes) |
| Local Highlander art `highlander.zrgb` | `7BE97F1D507B762E851F5F3F42F9C895BC67A91D16F33E9D221EDFD8642ED794` (1121911 bytes) |
| ARM UI `zcd-highlander` | 739888 bytes |

0106 is the first integrated Highlander production interface. Startup draws the factory Toyota splash, then the native 800x480 home screen. The complete 0105R2 diagnostic remains packaged and opens from Settings → Diagnostics, with RETURN TO HOME. `/etc/zcd-ui-diag` or a missing UI falls back to the diagnostic menu.

The 0105R2 output is unchanged: initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. The SD card was not accessed. No hardware transmission, SPI write or MCU change was made. Latest physical return remains 0104. 0105R2 was installed and ejected at 8:17 PM ET on 2026-12-28. No newer radio return was present.

Offline validation: `UI_TESTS passed=56 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Unpacked 11840865 bytes. Available RAM figure from the build environment is 26696 kB, the same figure recorded for 0105R2. Framebuffer consumption is 800x480x32 = 1536000 bytes.

See `zcd7106-0106-architecture.md` and `zcd7106-0106-coverage.md`. Wait for Codex review before any SD deployment.
