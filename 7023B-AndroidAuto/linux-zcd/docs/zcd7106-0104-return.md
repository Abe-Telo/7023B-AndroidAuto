# 0104 return

Read-only return after the 0104 parked-car session in the 2007 Toyota Highlander. The card was read at 4:56 PM ET on 2026-12-28 and was not written. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system.

Build `ZCD7106-20261228-0104` from commit `863b612`. Initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes). p2 stayed `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`. FAT boot script stayed `0CA110137932C811071ED8AEA8E8420BDBB5FD83F194EF0EFA8DD85706A45F13` (19295 bytes). Kernel and recovery DTBs were unchanged. Boot magic `eGON.BT0`. p3 changed from `46B48BB7CE2FC8EA882D53F321DA58DA9A6A8D1F6B6535B70CFDCC69BDDD2B41` to `4CA64397DB937407AD54998A6364878B043E737B2D222FB74C6A3BB9F5503C2B`. Earlier result directories are still present. SPI backups remain `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

One boot ran for about 60 minutes. Touch calibration set `invert_x=1`. FINISH was confirmed, the menu exited with status 0 and results were synchronized. Lowest available memory was 28200 KiB. Raw UART captures and camera snapshots stay in the private folder of the local extract and are kept out of git.

## MCU link

The link check passed twice. The session received 33907 valid frames with 3 bad checksums and no unknown commands. 102 MCU commands were sent, all reported OK: `0x83` 65, `0x84` 30, `0x85` 2, `0x86` 1, `0x87` 2, `0x93` 2. MCU `0x13` flags changed to 0 after `0x84` and back to 1 after `0x83` throughout the session.

## Bluetooth

The first connection was reported about 180 seconds after boot. Shortly before the reconnection check was recorded, the phone disconnected and reconnected twice within about four seconds each time, and the user marked reconnection as automatic. Bluetooth music was HEARD. Title, artist, album, duration and position were all confirmed.

The first navigation attempt heard no prompt and was repeated. The second attempt passed. A telephone call was active for about 38 seconds during that attempt, so call audio may have affected those answers. The ending state `SPEAKING` is stale: the MCU had already returned to playing.

## Speakers and tone

All eight speaker identification checks were answered correct. The user confirmed channel `0x80` front left, `0xA0` front right, `0xC0` rear left and `0xE0` rear right on this vehicle. Centered restore, volume, bass, treble, balance, fade, loudness and the FLAT, USER, CLASSIC, ROCK and POP presets passed. Bass and treble had no manual adjustments. RCA and subwoofer outputs were not available.

## Telephone

Incoming call detection, reject `0x86`, answer `0x87`, call audio, transfer `0x93` in both directions, end call `0x85` and music return passed. The user heard the caller and the caller heard the user with the Bluetooth route `0x50`/`0x54`, volume 20 and `0x84`. No host microphone route was used. `0x93` produced no MCU receive event.

The call during Bluetooth music switched to the call route at volume 20, was answered and ended from the screen, and restored Bluetooth at volume 16. Both directions were heard and music paused and resumed. Caller number was marked partial and caller name unknown. The result is SKIPPED because the remaining questions were skipped. A transfer tap during ringing was ignored by the call-state check.

Automatic call handling opened the call route twice. The first call lasted over five minutes and the follow-up questions were left with REPEAT. The second recorded both audio directions and paused music before the questions were skipped. Other calls occurred before automatic handling was enabled, and another began at the end of the steering stages without opening a call route.

Calls from FM, from Linux audio, from the menu scenario, outgoing and while muted were skipped.

## Linux playback

All ten Linux playback tests failed because playback did not become active. Each player run accepted every frame with no underruns, delay stayed 0 and drain failed. Twelve seconds of audio were accepted in about two seconds. The collector sampled `SETUP` while the player was open. None of these runs reached a listening question, so they add no new evidence about cabin sound. The 0103R2 Linux cabin tone FAIL stands.

The likely cause is the new 1024-frame write loop combined with tinyalsa 2.0.0. Every `pcm_writei` calls `pcm_state`, which issues `SYNC_PTR` with flags 0 when the kernel refuses the PCM status mapping. In that mode the kernel replaces the application pointer with tinyalsa's stale copy. The buffer would then never fill to the 4096-frame start threshold. 0103R2 wrote each WAV in one call and reached `RUNNING`; the same reset on its next call would also explain its underrun at each WAV boundary. The host player tests used a mock and did not cover this. This has not yet been reproduced on hardware.

## FM

FM 106.7 was HEARD with rssi 105 and stereo lock. Switching from FM to Bluetooth was HEARD. FM volume, mute and loudness were skipped.

## Front panel and vehicle inputs

Clockwise knob turns were mostly value -1 and counterclockwise turns mostly +1 on `soc:knob_pf`. `soc:knob_pe` sent no events. Knob push, HOME, MODE, NEXT and PREV recorded no events on the first pass. Later knob push attempts only toggled the knob's rotation pins. MUTE, the second knob, other buttons and touch checks were skipped.

During the headlights test LRADC moved between 39 and 32 and was 32 at the end of the during window. LRADC otherwise stayed at 39 for the session except for the next vehicle input test, which showed the same 39 and 32 values together with knob rotation. 0103R2 also saw LRADC chatter in this range during headlights. The headlight link is a candidate only.

Reverse discovery found no change. PE11 remained in mux 7, so its data bit is unusable. The SD read check passed. USB and key-off were skipped.

## Camera and steering

The color preview opened and passed. All 12 steering stages were recorded and 12 snapshots saved. The preview ran at about 4 frames per second, 906 frames in 224 seconds. The final sample after returning to park showed no video lock.

The user saw color video with guidelines embedded in the camera image. The guidelines stayed fixed and did not follow left, right or center. The camera was off in park. No steering or reverse signal candidate was found.

MCU `0x13` payload byte 2 changed often during the steering test. While music played it counted down with the second within each minute of track position, near `202 - (position % 60)`, interleaved with the value 1. It changed during calls as well. Its meaning is unassigned and it showed no steering relationship.

## Diagnostic issues

- BACK on the start page of a full session moved to the next section, so four sections were passed before STOP returned to the menu.
- Command and observation logs restart their try counter at 1 when a section is reopened, while `attempts.tsv` keeps counting.
- The transfer and answer log lines in call scenarios print `after-0x` without the command value.
- The navigation result can report a stale call state.

## Next steps

Do not repeat the unchanged 0104 package. Repair the player before the next Linux playback test and cover repeated writes against real ALSA behavior. Keep the completed Bluetooth, speaker, tone and telephone results.
