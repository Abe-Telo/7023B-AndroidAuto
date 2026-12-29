# 0105R2 return

Read-only return after the 0105R2 parked-car session. The card was read at 10:10 PM ET on 2026-12-28 and was not written. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system.

Build `ZCD7106-20261228-0105R2`. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). p2 stayed `EB33534F2AA797C99596B136294FE85F461C3F6959AE40515F05E3E2EE12EFF6`. FAT boot script stayed `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). p3 changed from the install-time `4A7ACE9E3DED3E10FEEB141D297F6FF164F94597048823A4012084369FFD6151` to `9CD05E97E8B4F2B7B9167B1314183C149CAF3D7A48A7F533CC08E4610A3C5B35`. Boot magic was unread this session because `PhysicalDrive1` access was denied. SPI backups remain `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

One boot ran for about 36 minutes. Touch calibration set `invert_x=1`. The Toyota splash rendered. The Highlander preset loaded. FINISH was confirmed, the menu exited with status 0 and results were synchronized. Lowest recorded available memory was 29808 KiB.

## Startup

`ram-init.log` records `SPLASH drawn 800x480 bpp=32` from `/usr/share/zcd/splash.zsp` in 120 ms. `startup-preset.txt` records `splash_rendered=1` and `preset=loaded vehicle=2007 Toyota Highlander`. Overlay, image saving and MCU transmit stayed off.

## Camera and reverse

Live preview saw video: 318 frames, 4.7 fps, one loss. AUTO REVERSE started with PE11 already low (`start_level=0`), recorded one reverse event and one release, and was marked PARTIAL. The reverse-input summary is `PE11 LOW IN REVERSE AND HIGH AGAIN IN PARK` with mux 0 and pull 1. The driver answered that the camera appeared automatically, video was visible and lines were visible. The lines did not curve, and they did not change left, right or back to center. SIGNAL MONITOR recorded 1075 frames at 28.9 fps and `angle=none`. Factory comparison recorded `Factory.park.auto=yes`, then the remaining factory answers were skipped. COMBINED TEST, STEERING PARK and STEERING REVERSE were not run. No decoded steering angle is available.

0104 left PE11 in mux 7 and found no reverse change. 0105R2 claimed PE11 as a pulled-up input and recorded the reverse transition. PE11 was never driven.

## Linux playback

The repaired player reached `RUNNING` on every completed playback. Completed clips also recorded `drain=OK`. That is new against 0104, where playback never became active.

The driver marked MEDIA, MIXER and LONG as BLIP ONLY, LOUDNESS as NOT HEARD, MUTE as PARTIAL, and KNOB as PASS with three knob changes. PRE FAILED because the diagnostic reported playback stopped after unmute. That clip is 3 seconds, holds 1 second muted, then needs 2 more seconds after unmute, so the clip can end during the hold. HEARD count is 0. Sustained Linux cabin tone remains unconfirmed.

MCU commands in this session were `0x83` and `0x84` only, 26 transmits, all OK.

## Other

USB reported no devices. Android Auto stayed unavailable. Panel MODE, NEXT and POWER were PARTIAL with an `adc_low` candidate on 2 of 3 presses and no MCU panel-key events. Knob push stayed NOT AVAILABLE. Headlights, SD and remaining panel tests were skipped. Do not repeat this unchanged 0105R2 session.

0106 now claims PE11 as the same pulled-up reverse input, shows the camera while PE11 stays low, and restores the saved mux and pull afterward. That production path has not run on the radio. Do not write the card until Codex review of 0106 and a later write approval.
