# 0098 independent shared-path review

Independent Cursor review of Codex `a8e0be8`, `e314b3f` and `de5944e` against the immutable SPI backup, extracted ARM firmware, kernel 6.18.42 source, TinyALSA 2.0.0 headers and the copied 0097 logs. No SD access, UART transmit, GPIO write or gain change.

## Codex verdicts

`a8e0be8` is accepted with one omitted check. Desktop slot `0x600` / `0x8408` issues AuxDevice ioctl 4, caches record 10 byte 2 on wrapper success, then always reads record 10 byte 4 through slot `0x5FC` / `0x831C` and calls slot `0x61C` / `0x83AC`. `0x83AC` reopens AuxDevice and issues ioctl 9. AuxDevice `0x22C` reaches wrapper `0x60`, then `0xE04`. Flag zero ORs `0x44`. Flag nonzero ORs `0x40`. Both saved settings copies have zero at file offset `0x2478`. App_root `0x2F08` can apply that saved byte through slot `0x61C`, but `0x2F08` sits inside `0x2DC8`, whose only caller is the gated restore at `0x58A8`. That restore requires RAM byte `0x80` and record 0 `+0x120 == 1`. Both saved copies store zero at `+0x120`. `0x4670` reapplies the live flag. `0x39D90` toggles it. Additional apply sites exist at `0x6E3F8`, `0x6E450`, `0x809B8` and `0x85A74`. Codex did not pin the `0x83AC` prologue `e92d4038`. The rest of the recovered path matches the firmware.

`e314b3f` correctly identified the previous delay poll. Kernel `snd_pcm_update_state` treats `avail >= stop_threshold` as XRUN while RUNNING. The previous 0098 player waited for `pcm_get_delay()==0` with stop threshold equal to the 4096-frame buffer. That can XRUN at empty. The Codex replacement issues nonblocking `SNDRV_PCM_IOCTL_DRAIN` and requires terminal pointer evidence. Remaining Codex defects: a post-drain STATUS can still read RUNNING; delay 0 with `hw_ptr >= accepted` was rejected before drain; the host fixture used the ARM sysroot `asound.h`, whose 32-bit timespec layout does not match the aarch64 host. Codex was right to require a witnessed DRAINING interval, because drain init can convert XRUN straight to SETUP.

`de5944e` correctly records that the saved flag cannot prove the live flag, and that the previous 5014676-byte archive still contained the delay poll. It overstates loudness as the only remaining interpretation only if the unread chip is assumed to match PT2313/TDA7313. AuxDevice has no PT2313, TDA7313 or loudness string. The chip mark is unread.

## Source modifier

Linux 0097 ACKs were FM `0x42` and media `0x49`. Those bytes already contain `0x40`, so they match factory flag-nonzero results. Factory flag-zero results would be `0x46` and `0x4D`. 0097 logs contain neither. First-open and ioctl 4 write the raw source. Linux never issues the factory ioctl 9 modifier. That difference is real if the saved zero flag is live. Bit 2 is not shown to control amplifier enable, mute or speaker routing. Linux source bytes stay unchanged.

## MCU unmute and amplifier enable

Factory FM `0x309BC`/`0x309D4` and media `0x65A0C`/`0x65A1C` select a source, delay 20, then request ON through desktop slot `0x628` / `0xD8FC`. With the saved nonzero levels and inhibit clear, request 1 selects `0x84`. Request 0 selects `0x83`. Desktop `mov r0,#0x83` and `mov r0,#0x84` remain only at `0xD914` and `0xD974`. App_root `mov r3,#0x84` sites near `0x2BC58` are GUI coordinates. `0x72848`/`0x72858` store `0x83`/`0x84` as GUI values. App_root has 30 ON requests and 43 OFF requests. Init `0x2A50` is a headbar event, not a boot unmute. After PE2 high and host `0x82`, init `0xA77C` requests mute. FM retune requests OFF, then restores ON only if the saved request was nonzero. Factory therefore sends `0x84` on transitions, not as a continuous stream.

V7.33 ioctl 2 enters `0xBC`. Commands `0x83` and `0x84` miss every special-case compare and take the generic send at `0x194` / `0x27EC`. The helper builds `55 AA 01 CMD 00 CKSUM` and writes UART. It does not wait for an MCU acknowledgement here. Desktop `0xD8FC` discards the send result. No factory UART capture from a working speaker boot exists. MCU firmware is unavailable. Delivery, MCU action and amplifier MUTE/STANDBY remain unverified.

`0x82`, `0x98`, `0x99` and `0x9A` stay separate from mute. PE2 software follows startup, standby, restore and shutdown. No recovered evidence identifies PE2 or the MCU as the owner of harness A5. Factory mute helper `0xD8FC` does not perform an AuxDevice write. AuxDevice volume 0 and speaker max attenuation are separate mute stages. Linux 0097 already ACKed centered speaker bytes `80 C0 A0 E0`.

Computed unsent frames: `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`. Do not transmit them.

## Player repair

The rebuilt player sets `O_NONBLOCK`, reads `SNDRV_PCM_IOCTL_STATUS`, requires a fresh RUNNING stream with `appl_ptr` equal to the accepted frame count, issues one nonblocking drain, and accepts SETUP only after a witnessed DRAINING interval, delay 0, `hw_ptr >= accepted`, no XRUN and no pointer regression. Delay 0 with `hw_ptr >= accepted` still requests drain. Post-drain RUNNING continues polling. SETUP without DRAINING is rejected, including an XRUN conversion. Cancellation and the three-second deadline remain failures. ARM `snd_pcm_status` is 108 bytes with `appl_ptr` at 20, matching kernel `snd_pcm_status32`. Software drain success is not cabin sound.

## Packages

Previous offline 0098, preserved at `output/0098-pre-drain`: initramfs `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` (5014676 bytes), player `1C0A54053D5F42136EC1E11F5C9D767297D755403890AF45979E40EE3AF61916`.

An intermediate drain package that accepted SETUP without DRAINING is preserved at `output/0098-drain-relaxed`: initramfs `A02AFE4C59229E1B7E9119E8CA594CEA505F7CAC2206F02CCCA7FDB733AE7209` (5015023 bytes), player `1914D6C1A5FB798ED641E5F3316A7CBC556D940110DF1090F8580A4A184DA76F`. It is superseded.

Repaired offline 0098: initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes), boot script `CD47AE8EBF8B1ACC931769E68BDCBE0C054EABE6A9A3C0FA41B7E605566CF32D` (19434 bytes), player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. `PREDEPLOY_0098_OK`. Not installed.

Do not write the card until Abe approves that write. Do not repeat 0097.
