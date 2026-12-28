# 0103 comprehensive factory hardware diagnostic

Offline package only. The SD card was not written. The radio was not accessed. No MCU, amplifier, codec or AuxDevice command was transmitted during development.

Build `ZCD7106-20261228-0103`. This extends the existing 0102 diagnostic menu. It does not create a second framework. Confirmed working functions stay baselines. Dedicated retests of camera preview, SD integrity, touch calibration, and the already-heard Bluetooth restore plus `0x84` path are used as prerequisites, not as repeated experiments.

## Offline hashes

| Artifact | SHA-256 | Size |
|---|---|---|
| initramfs `zcd-0103.cpio.gz` | `B26FCB0B186A152064276A081900945DD66109889C3DE440058312B9087C7405` | 5070902 |
| boot script `f1c-boot-0103.scr` | `18B2C0F20E5B499282676CC95082B3515B9AB04761B52058A8081596A5D6E2EC` | 19295 |
| boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` | 19223 |
| init | `5360FA8AAC4126A13FD3A698E54ED1196A5B0B856EE0A408425F07A4949D289A` | 628076 |
| menu | `55243EC269A6407037DA185DE042E5723B494C0439A86896B381AFA0AFF60A33` | |
| guide | `7DF63C2B8D220EA4C91B501CD86E88A6B37B3C198242B789EC8743EA5D5B3A38` | |
| MCU service | `B3EFB6D010787F41FC7BE4B24975800EC3366E48D819B7AC5C94FFD6AE812799` | |
| AuxDevice helper | `B0DAF753BBAA6F97B00E4A971EBB295A2A5AFE9E46ACF156C27F6F155DC35A45` | |
| player | `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB` | |
| framebuffer menu | `1A7D4559474B617119053E6D5A06518CEE88A223F2BA6FAFDCDA67754759C7F9` | |
| coverage CSV | `469AED7C14191E89D82C80750BA0E7726C4381BDA14FABC2BA318552D8F72EFE` | |

SPI hashes stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Preserved 0102 initramfs stayed `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35`. `RUN_0103_OFFLINE_OK`. `PREDEPLOY_0103_OK`. `STEER_MUSIC_OK`.

## What changed

- Guided 4x4 touchscreen menu: START FULL HARDWARE TEST, AUDIO, BLUETOOTH, TELEPHONE, FM RADIO, FRONT PANEL, STEERING, CAMERA, VEHICLE, USB AND AA, MCU MONITOR, REVIEW, FINISH.
- Audio results: HEARD, NOT HEARD, BLIP ONLY, WRONG SPEAKER, REPEAT, SKIP. Other tests: PASS, FAIL, PARTIAL, NOT AVAILABLE, REPEAT, SKIP. Repeats append history and keep the first physical result.
- Persistent UART2 service at 460800. 0103 does not restart the UART owner on each TX.
- Coverage matrix accounts for all 64 direction-specific MCU entries.
- Factory media plan `0x49` then ioctl 9 `0x4D`. Factory FM plan `0x42` then `0x46`. Factory Bluetooth plan remains `0x50` then `0x54`.
- Android Auto projection is not packaged. Diagnostic RAM boot skips LEHU. Saved Linux logs show no completed AOAP session. Remaining work is a production runtime with AOAP, H.264, touch and audio on the front USB-A host.

## Proposed live transmit set

Default 0102 mute/unmute stays available. The 0103 profile adds ordinary runtime commands only after Codex review and a later named card approval.

| TX | Frame class | Factory evidence | Live |
|---|---|---|---|
| `0x83` | mute `55 AA 01 83 00 7C` | desktop `D8FC`; 0102 wrote 11 times | yes |
| `0x84` | unmute `55 AA 01 84 00 7B` | desktop `D8FC`; 0102 BT heard with restore plus `0x84` | yes |
| `0x85` | end call, payload 0 | desktop `D89A4` | yes, telephone stage |
| `0x86` | reject incoming, payload 0 | desktop `D89C4` | yes, telephone stage |
| `0x87` | answer incoming, payload 0 | desktop `D8984` | yes, telephone stage |
| `0x88` | play/pause, payload 0 | desktop `D8B54`/`D8B94` | yes, Bluetooth stage |
| `0x8A` | next, payload 0 | desktop `D8BD8` | yes, Bluetooth stage |
| `0x8B` | previous, payload 0 | desktop `D8BB8` | yes, Bluetooth stage |
| `0x93` | call audio transfer, payload 0 | desktop `D8A44` | yes, telephone stage |
| `0x8C` | keypad digit/`*`/`#` | desktop `D8A24` | optional, Abe selects |
| `0x8D` | dial string | desktop `D8A04` | optional; never automatic |
| `0x8F` | empty dial | desktop `D89E4` | optional; redial unproven |
| `0x90` | get phonebook | desktop `D8A84` | optional, Abe selects |
| `0x91` | get history | desktop `D8AC4` | optional, Abe selects |

Still closed: `0x0F`, `0x80`, `0x81`, `0x82`, `0x92`, `0x94`, `0x95`, `0x96`, `0x97`, `0x98`, `0x99`, `0x9A`, `0x9B`, `0x9C`, `0x9D`, `0x9E`, `0x9F`, `0xA4`, `0xA8`, `0xA9`, `0xAA`, `0xB9`, `0xD0`, `0xD2`. Firmware update `0x9F` is never issued. Steering reset and learned-table writes stay closed. `0x9E` occurs before the cleared-table save on factory reset.

## Audio paths for the parked session

1. Known working Bluetooth restore plus `0x84`.
2. Factory media `0x49` then `0x4D`, two-second tone, then `0x84`.
3. Playback started while muted, then `0x84`.
4. Mixer route versus DAC route.
5. Left and right two-second tones.
6. Fade 0 and 30; balance 0 and 30.
7. MCU mute, then four two-second tones at volume 20.
8. Volume 20 to 15 to 20 during playback. Gain is not raised.
9. FM factory restore `0x42`/`0x46` plus `0x84`. Reception and hearing stay separate.
10. FM to Bluetooth and FM to Linux media transitions.

0102 `OM_DACA` from the saved AUDIO log: factory analog `0xCC068614` has HPVOL 20, HPCOM 0, COMPTEN 0, DAC bits set. Before playback `0xCC048414` differs by `0x00020200`, matching the diagnostic DAC route that clears mixer DAC switches. During playback `0xCCE48414` sets COMPTEN and HPCOM 3. Those during-playback bits match Linux DAPM headphone power, not a measured analog waveform. 0100 wrote `0x4D` without `0x84` and stayed silent. 0102 wrote raw `0x49` with `0x84` and only blipped. Combined `0x49` then `0x4D` plus qualified `0x84` remains untested on the radio.

## Expected parked-session actions

Connect CAR-KIT and play music. Mark cabin hearing. Use Bluetooth play/pause, next and previous. Optionally place a consenting incoming call. Press each front-panel control. Press each steering-wheel button three times, then hold. Shift to reverse only while parked. Switch headlights while stationary. Plug the phone into the front USB-A host for detection only. Accessory key-off is last and only after results are saved. FINISH, wait for SAFE TO REMOVE, then boot factory firmware with the card removed.

## Recovery

FINISH writes the machine-readable report, saves to SD, and keeps the existing safe-detach path. Factory reboot remains the recovery. SPI and MCU firmware stay unread for write. PE2 and A5 stay undriven. Volume stays 20.

## Remaining blockers

Codex independent review of this offline package. Abe later approval of a named card write. Live effects of `0x85`–`0x88`, `0x8A`, `0x8B` and `0x93`. Combined factory media modifier plus `0x84`. Physical steering map. RX `0x30`–`0x34` title/artist/album/duration/position order. Android Auto production runtime. PE2, A5 and amplifier wiring. Cabin sustained Linux tone remains FAIL until a later session hears it.

Do not write the card. Do not send Abe to the car. Do not repeat 0102.
