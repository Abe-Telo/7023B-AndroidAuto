# 0103R2 return

Read-only return after the 0103R2 radio session. The card was not written. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Boot magic was unread because raw disk access was denied without elevation.

p2 stayed `CFD62501621261AFC88E36840B45447D4621AA91F9F70DE6E48D4E5959A92BE0`. The live flag stayed `ZCD7106-20261228-0103R2`. The live initramfs stayed `4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436`. FAT script stayed `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF`. Kernel and recovery DTBs were unchanged. p3 changed from `20F7CB9A830048C1154B28D515887CDCFD1DA630FF6BEB0B78B35E33F7A81507` to `46B48BB7CE2FC8EA882D53F321DA58DA9A6A8D1F6B6535B70CFDCC69BDDD2B41`. Earlier result directories, including 0102, are still present. SPI backups remain `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

The radio booted `ZCD7106-20261228-0103R2` in hardware mode. Touch calibration completed. FINISH saved the results. The session did not stay on START FULL TEST. After STOP during the audio section, the remaining sections were started from the menu. Front panel and telephone have no results.

## Hearing

Bluetooth music with the factory route and MCU `0x84` was marked HEARD, both in the Bluetooth section and again as the audio Bluetooth baseline. FM 106.7 was HEARD, rssi 101, stereo 1. FM volume and FM mute passed. FM then Bluetooth was HEARD. The Linux media tone after FM was marked PARTIAL. Every other Linux tone that finished was marked NOT HEARD, including media, mixer, left, right, fade 0, fade 30, balance 0, and the tone after the camera. Those finished tones accepted 96000 frames and recorded `drain=OK`. Play-before-unmute, mute, volume and knob failed with an XRUN at a 96000-frame WAV boundary. The sustained tone became active, accepted 41990 frames, and then STOP ended it with `xruns=0`. The menu still reported that playback did not become active, which was a classification error. Balance 30 was skipped. Linux cabin tone FAIL stands. 0102 and this session both confirm Bluetooth music, not a sustained Linux tone.

## Other sections

MCU link passed twice: frames 108 to 391, then 20713 to 20735, bad checksums 0. Sensitive raw capture was allowed twice. `private/mcu-svc-sensitive.bin` is on the returned card and is not copied into git.

Bluetooth connect, pause, resume, next, previous, metadata, seek, phone track change, disconnect and reconnect were marked PASS after repeats. Steering buttons were skipped, and the presses that were started recorded 0 events. Camera preview passed: TVD input 1, 720x576, 31 frames. Reverse discovery was PARTIAL with no input change and PE11 still 0. Headlights and the other vehicle input were marked OBSERVED from input events, while the sampled GPIO values did not change. The SD read check passed. USB detected device `22d9:2765`. Accessory mode, AOAP and projection stayed unavailable. Key-off was skipped.

Successful MCU transmits were `0x83` 65, `0x84` 32, `0x88` 4, `0x8A` 1 and `0x8B` 2. One `0x83` was refused after STOP because no stage was active. No telephone command was sent. Volume stayed 20. All 377 collector samples show PE2 data 0 and `registers_written=0`.

Do not repeat this same 0103R2 session. Do not rewrite the card until a later write is approved. Front panel and telephone remain untested.
