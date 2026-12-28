# 0103R2 hardware results and next tests

ZCD7106-6925C-V2.0, MCU V129.49. This is a follow-up to the installed ZCD7106-20261228-0103R2 session. The full test stopped during audio. Later sections ran individually. Do not repeat the full session. Cursor's [PR 24](https://github.com/Abe-Telo/7023B-AndroidAuto/pull/24) tracks the image and initial return. This report adds evidence outside the selected menu sections.

## Verified on the radio

| Area | Result | Evidence and limits |
|---|---|---|
| Bluetooth | Heard | Music heard in Bluetooth and at the audio baseline. A later baseline skip does not erase the earlier result. Also heard after FM. |
| Bluetooth controls | Passed after some retries | Connect, pause, resume, next, previous, metadata match, seek response, manual track change, disconnect and reconnect all have final PASS taps. First attempt reliability varies. |
| Metadata | Display and changes passed | RX 30/31/32 counts 41/40/97. RX 33/34 counts 223/1570. Time followed seeking. Confirm individual title, artist, album labels and time units with known tracks before hard-coding. |
| Startup | Early connection observed | Play and connected reports already present around 24 seconds. Automatic reconnect likely from owner feedback. Initiation not established. |
| FM | Heard | WLTW 106.7 stereo, RSSI 101. Volume and mute passed. Station changes, presets, scanning and RDS need separate work. FM to Linux was PARTIAL. |
| MCU | Link passed | No reported bad checksums. Successful host writes in hex were 83 × 65, 84 × 32, 88 × 4, 8A × 1, 8B × 2. A write alone cannot establish a physical effect. |
| Camera | Live preview passed | Two 31-frame previews, TVD input 1, 720×576 NV12. Only luma displayed. Camera-to-tone return silent. |
| Storage and USB | SD read and FINISH save passed | USB 22d9:2765 detected. No AOAP negotiation or Android Auto projection in this build. Historical Android Auto and Waze operation was owner-reported, performance slow. |

## Calls outside the telephone menu

No dedicated telephone stage or telephone control transmission ran. The receive service continued independently. After collapsing consecutive identical RX 14 pairs, there were 9 entries to 04/02 (incoming), 7 to 04/03 (outgoing), 9 to 04/04 (speaking). These are state transitions, not counts of distinct calls. RX 15 appeared 30 times and RX 19 appeared 18 times. Number-like and phone-name fields do not establish correct caller ID.

| Session clock | Evidence |
|---|---|
| 25:38 | Sustained test cleanup sent MCU mute 83. |
| 25:40 | Audio stop completed. |
| 25:42 | Outgoing call state. |
| 25:43 | Speaking state. |
| 26:26 | Connected then play state. |

Owner recalls no caller audio. No logged route reopen or 84 during that interval. Cleanup mute is a plausible reason. The call was never a test of the dedicated hands-free route. Microphone and actual post-call music remain unknown. In the next session explicitly open the validated phone route, log volume, route and mute transitions, confirm phone output selection, then ask separately whether the caller was heard and whether the caller heard the user. Verify reject, answer, transfer, end and music return with a consenting caller. Keypad, contacts and history remain optional. Dialing, redial and deletion remain outside this test.

## Linux audio and next experiments

Eleven individual player logs show 96,000 frames accepted with successful drain. Completed media, mixer, single-channel, fade and balance 0 listening tests were silent. Balance 30 skipped. Media retry 2 disarmed before the mute request was refused. Four XRUNs landed on exact WAV boundaries. Pre-unmute, mute and knob each accepted 96,000 frames, volume accepted 192,000. Sustained STOP accepted 41,990 frames with zero XRUNs. Some data reached ALSA before STOP, with no evidence of a sustained tone.

1. Exercise uninterrupted buffered streaming across multiple WAV boundaries, partial writes, STOP and drain. Keep underruns visible. Separately compare media 49 → 4D plus 84 against audible Bluetooth 50 → 54 plus 84 and FM. Inspect codec mixer, analog routing, gain and source restoration. Neither PCM success nor processor ACK measures electrical output. PE2 and A5 ownership remain unresolved.
2. Use working Bluetooth music for speaker identification now. Isolate each corner, then each side and front/rear pair, restoring center between checks. Record actual speaker location, multiple, silent, skip or repeat. Verify bass and treble independently around neutral, loudness on/off, and only factory-verified preset values. Restore settings after each test. RCA and subwoofer require separate connected outputs.
3. Factory AuxDevice.drv packed +0xB30 matches all 40 master-volume entries. UI 20/30/39 map to 13/09/00 hex. Linux apply_live_volume currently caps at 30 and couples headphone gain to the request. Separate processor volume from codec gain before supporting 0–39. Balance/fade remain 0–30 centered at 15. Decoded +0x1E50 matches the tone lookup for −7 through +7. Factory labels include User, Classic, Rock and Pop. Labels alone do not supply preset coefficients. Do not jump to maximum volume.
4. Try phone navigation voice samples over Bluetooth while parked. Record audible prompt, music attenuation and recovery separately. Native projection audio, mixing, microphone integration and performance remain production work.

## Vehicle and remaining coverage

- Owner has no wheel buttons. Retain optional remote-button tests for a future accessory. Verify the receiver type before purchase. The factory steering menu handles keypad learning. Front-panel buttons were not run. Earlier knob rotation passed. Keep front-panel input separate from the optional remote.
- Owner saw moving parking lines on factory firmware. Current preview closed before reverse observation. PE11 read zero with no detected change. Factory reverse_det uses PE11, but mux and electrical polarity during this check remain unresolved. No verified steering-angle command. Compare original full-color video with synchronized passive inputs during stationary centered, left and right steering in Park and Reverse when safe. Avoid artificial overlays. Determine whether the lines are embedded in video. Automatic activation remains open.
- Headlights and other input windows recorded events without sampled GPIO changes. Correlation, dimming, key-off, sleep and wake remain open. Key-off was skipped.
- Production UI, Toyota logo selection, persistent preferences, USB media, pairing management, album artwork and reliable projection still need integration or verification. Original SPI recovery image exists. No MCU firmware backup is established.

## Reproduction and privacy

Run [the offline replay](../tools/diag/replay_0103r2_summary.py) with Python 3.9+ and the extracted session folder as the only argument. It reads attempts.tsv, commands.log, mcu-events.log and play-*.log. The additional RX counts above came from mcu-svc.log. Keep raw captures and identifying data private. Sensitive capture was enabled on this boot. No card or radio access is required.

Installed initramfs 4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436 (4,022,452 bytes). Boot script A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF (19,295 bytes). Boot magic not re-read on return. No deployment or new commands authorized by this report.

## Bluetooth control sweep for 0104

The compiled zcd_aux_proto.c helpers matched all 40 packed volume entries, all 15 bass and 15 treble entries against the decoded factory tone table, and the expected four channel selectors and attenuation model for 961 balance/fade pairs. This establishes byte generation only. The four extreme pairs each leave one selector unattenuated. Use neutral channel labels until the listener identifies the physical location.

| Balance | Fade | Processor bytes in hex | Unattenuated selector |
|---|---|---|---|
| 0 | 0 | 9F C0 BF FF | C0 |
| 0 | 30 | 80 DF BF FF | 80 |
| 30 | 0 | 9F DF BF E0 | E0 |
| 30 | 30 | 9F DF A0 FF | A0 |

Keep the original Bluetooth source 0x50 separately from the modified 0x54. Offline tests of zcd_aux_switch_byte with base 0x50 produced 0x54 for off and 0x50 for on. Reusing 0x54 as the input produced 0x54 for both choices because bit 2 was already set and the helper uses OR. Check both transitions in the next implementation. No evidence that 0103R2 attempted this toggle. The packaged phone audio step calls z_bt_setup phone, which restores the Bluetooth route and centers the speakers. The observed call outside that step did not exercise it.
