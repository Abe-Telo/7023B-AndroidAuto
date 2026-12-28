# ZCD7106-20261228-0105 offline package

0105 is prepared offline. The SD card was not accessed or written, and the radio has not booted this package. No hardware transmission was made, and SPI and MCU firmware are unchanged.

- Initramfs `zcd-0103.cpio.gz`: `09D11BF7DEE116C8B02C1BFCDF496E264104E3120780B5824E6FAE3C1FFA26AF` (4119035 bytes)
- Boot script `f1c-boot-0103.scr`: `053E083B683994117033F89EE369EF4D7AD2749DDD79DA331DA43C2E82DFF627` (19295 bytes)
- Boot command `f1c-boot-0103.cmd`: `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes)
- Location: `f1c200s-linux-zcd/output/0105`, with a review copy in `output/0105/codex-review`
- The inner filenames keep their 0103 names. The build identity is `ZCD7106-20261228-0105`.

0105 builds on the RESUME fix and the 0104 return record. It includes Codex's PCM repair `402da3b`, BACK repair `c707423` and notes `e408b59`, and the mixer repairs `ba0d7c0`, `2f84cd6` and `5cab042`. See `0104-pcm-reproduction.md` and `0104-dac-path-review.md`.

## Real hardware requirement

0105 implements real hardware functionality. Offline simulation and mocked tests are only for development. The packaged image executes the actual supported operations on the radio and substitutes no simulated result, artificial playback, fake device state or hardcoded PASS.

- The package carries `ZCD_LIVE_PACKAGE=1`, so the guide runs in hardware mode. Simulation mode writes nothing and records only `SIMULATED`, `NOT_AVAILABLE`, `SKIPPED` or `STOPPED`.
- Playback opens the ALSA PCM device and writes the packaged WAV through the kernel ioctls. The player's mock device is compiled out of the ARM binary.
- `zcd-aux` and `zcd-mcu-svc` compile out their I2C and UART stand-ins on ARM. `zcd-fm-tuner` refuses to run on the radio without `--execute`, and its station model is compiled out.
- The audio, FM and camera helpers refuse host mode inside the package and use fixed device paths. At boot the guide clears every device override and mock variable.
- Each PASS or HEARD comes from a user's answer or from a live reading: MCU frame freshness, the USB device list, the FM stereo bit, the PE11 level sequence, the LRADC headlight sequence, touch hits, a matching SD checksum or a panel signal seen on three presses.
- Development self-test options remain in a few binaries and in the legacy menu code. The 0105 hardware path calls none of them.

### Reusable hardware services

The Highlander production interface stays separate. No `preview/home.html` or other UI asset is in this branch or the image. The underlying functions are reached through the existing helpers, which a later production interface can call:

| Function | Service | Interface and result |
|---|---|---|
| MCU link, Bluetooth, telephone | `zcd-mcu-svc` | `/dev/ttyS2` at 460800. State in `mcu-state`, events in `mcu-events.log`, requests through `mcu-stage` and `mcu-tx.cmd`, answered in `mcu-tx.result` |
| Speakers, source, volume and EQ | `zcd-aux.bin` | `plan-media-factory`, `plan-fm-factory`, `plan-bt-factory`, `plan-speakers`, `plan-vol-only`, `plan-eq`, `plan-mute` with `--execute` |
| Codec route and verification | `zcd-audio-func.sh` | `prepare-codec`, `restore-media`, `play`, `wait-ready`, `snapshot`, `stop`. Logs `MIXER VERIFIED` or `MIXER UNVERIFIED` |
| PCM playback | `zcd-play` | Plays a WAV on card 0 and reports frames, pointers and drain |
| FM | `zcd-fm-test.sh`, `zcd-fm-tuner` | `tune`, `route`, `status`, `stop`; `open`, `tune --freq`, `seek-up`, `seek-down`, `scan`, `status` with frequency readback |
| Camera | `zcd-camera-preview.sh`, `zcd-cam-preview` | Live TVD capture to the framebuffer. `ZCD_CAMERA_SESSION` keeps a session open |
| Panel, knobs, headlights | `zcd-input-watch --observe` | Read-only timestamped input, GPIO, LRADC and touch records |
| Reverse input | `zcd-reg pe11` | `input` and `restore MUX PULL` |

These helpers are command-line and file interfaces today. Production integration should wrap them in persistent services once each function is verified on the radio. The final objective is a complete replacement head-unit operating system on this physical 7023B, with genuine Android Auto, Waze, Bluetooth, telephone, FM, camera, audio and vehicle controls.

## 1. Linux PCM playback

The matching ARM kernel (`CONFIG_ARM`, `CPU_ARM926T`) refuses to map the PCM status and control records. TinyALSA 2.0.0 `pcm_writei` then calls `pcm_state`, whose `SYNC_PTR(0)` writes TinyALSA's stale application pointer back to the kernel. The packaged `libtinyalsa.so.2.0.0` matches the build target, `66800621CBB39A71988551FAEC2A96C711C45FF04F7AB2405150595939BF188C`. None of the ten 0104 playback attempts reached `RUNNING`, so they are not hearing tests.

Codex's repair `402da3b` is used as written. The player negotiates and closes through TinyALSA, prepares once with `SNDRV_PCM_IOCTL_PREPARE` and transfers with `SNDRV_PCM_IOCTL_WRITEI_FRAMES`. `make test-arm-sync` reproduced all four 0104 write counts, 94, 282, 564 and 752, each ending at `appl_ptr` 768. The repaired path reached the threshold in `RUNNING` at 4096 frames and drained. ASan and UBSan builds passed. `tools/diag/test_play_kernel.py` links the same TinyALSA code to an independent kernel model and also covers repeats, short writes, underrun without restart, prepare failure and STOP.

The test WAV is unchanged: SHA-256 `45dd80da89f026b4c075b7438e2bceda9e8b48f90888ca614da4122bed83c27e`, 96000 frames, 48 kHz, two seconds, peak 4000.

The guide now verifies every playback, including the Linux source used by the call tests, before it asks whether anything was heard:

- Startup: the player is alive, PCM is `RUNNING` and the hardware pointer advances.
- Codec snapshot: `DAC_DPC` and `OM_DACA` on the first `RUNNING` sample, followed by a during-playback snapshot.
- Negotiation: period 1024, four periods, 4096-frame buffer, 48 kHz, as negotiated on this radio in 0104.
- Threshold: `RUNNING` with `appl_ptr` equal to the 4096 accepted frames.
- Transfer: one prepare, no restarts, no pointer regressions, no XRUN, no discarded frames and every requested frame accepted.
- Length: 96000 frames for a single tone and 192000 for the four-second isolation playback.
- Drain: `DRAINING` and then `SETUP`, with `appl_ptr` equal to the accepted frames and the hardware pointer at least there.
- Duration is logged as `elapsed_ms` beside `expected_ms`.

Diagnostic results are logged as `PLAY verify` and `ISOLATION diagnostic`. Hearing answers are logged separately as `ISOLATION heard` and in the result history.

The BACK repair `c707423` keeps `Z_BACK` through the section checkpoint, so BACK returns to the main menu.

## 2. Stereo mixer paths

`apply_fm_analog` cleared both mixer source fields and left only FM. It now keeps the same-side DAC inputs, giving `0xFF068600` under mask `0xFF1F9F00`. Ordinary FM listening keeps the verified FM-only route.

TinyALSA's string enum setter sets only the left item. The 0103R2 sample `0xFDE28214` shows a split left mixer and right direct DAC. Mixer selection writes `1 1`, and the direct route is restored with `0 0`.

## 3. Running register checks

| Playback | Expected route |
|---|---|
| `a_mixer` | `OM_DACA & 0xFF1F9F00 == 0xFF028200` |
| `f_daconfm` FM plus DAC | `OM_DACA & 0xFF1F9F00 == 0xFF068600` |
| `f_daconfm` direct media and all other playback | `OM_DACA & 0xCF008000 == 0xCC008000`, as in 0103R2 |

Each run also requires `EN_DA`, the expected DVOL and HPVOL 20. Success logs `MIXER VERIFIED`. A mismatch logs `MIXER UNVERIFIED` and stops the test before the listening question.

The kernel powers the codec path down five seconds after playback closes. FM alone depends on a direct register write, because the device tree does not connect the FM inputs to the kernel's power path, so a late shutdown would switch FM off. Before every FM route the guide waits until `EN_DA` is clear and logs `CODEC idle` when it had to wait.

`tools/audio/read_dac_return.py` on the saved 0104 session returns an unconfirmed interval for all ten playback runs. On 0103R2 it finds 15 direct DAC samples at `0xCCE48414` and the one split-mux sample, all 16 with DVOL 43 and HPVOL 20. It now uses the direct-route expectation for the direct step of `f_daconfm`.

## 4. Factory DAC and headphone gain

`audio.drv.sec0` has SHA-256 `ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550`.

- PLAY initialization `0x2B90` calls `0xC40` and reaches the open path `0x6C0C`. `0x6D10` reads `DAC_DPC`, `0x6D14` sets `EN_DA` and `0x6D20` clears DVOL to 0.
- Only five instructions store to `DAC_DPC`. `0x6A58` and `0x6EE8` clear `EN_DA` alone. The open path and `0x7D4C` are the only DVOL writers.
- Selector `0xFF` at `0x814` accepts requests 0 through 16 and writes `DVOL = (4 * request) & 63` through `0x7D30`. 0 and 16 both give 0. The getter `0x7D14` returns `63 - DVOL`, and `0x8C8` shifts that right by two.
- The only caller of selector `0xFF` is `AUDIO\CTRL` ioctl `0x3C` at `0x20B8`. PLAY has no such ioctl. No resolved `AUDIO\CTRL` call uses `0x3C`: init uses `0x2D`, desktop uses `0x29` and `0x5C`, app_root uses `0x3E` and `0x3F`, and the USB audio driver's resolved calls include `0x18` and `0x19`.
- No other factory module writes `DAC_DPC`. app_root writes `0x01C23C10` and the ADC mixer at `0x01C23C24`.
- PLAY volume is ioctl `0x19` at `0x38E4`. The default mapping with limits 30 and 59 gives `2 * min(request, 30) - 1`, and `0x7AF0` ramps HPVOL to it. Driver initialization sets HPVOL 59 at `0x69F8`.
- Desktop `dsk_volume.c` `0xD624` accepts 0 to 60 and sends PLAY ioctl `0x19`. Init `0x51C` calls `0xA704`, which restores the saved record-0 value at `+0xC` whenever settings exist and otherwise uses 60. This supersedes the earlier statement that the restore gate prevented that restoration.
- app_root `0x2E70`, `0x808DC` and `0x859B0` restore the same saved value. The aux2 and aux_in scenes set 60 and then 57. The resolved Cedar and app_root PLAY0 calls do not set PLAY volume.
- Both saved settings copies hold 57, which maps to HPVOL 59.

The UI volume is therefore separate from the codec. `system_para.volume=20` and `bt_volume=25` are UI defaults applied on the AuxDevice. The diagnostics copied that UI start value 20 onto both codec stages.

Linux `DAC Playback Volume` is inverted, so a control value of 20 writes DVOL 43. `Headphone Playback Volume` is the HPVOL value itself. With the test WAV the model is -18.27 dBFS, -49.88 dB digital and -43.00 dB headphone, about -111.15 dB. Factory `chord.wav` peaks at full scale. These figures are register models, and live factory steady state has not been measured. The ioctl search covers statically resolved calls.

## 5. Audio isolation and gain comparison

`f_daconfm`, now titled AUDIO ISOLATION, follows steps A to I and records them in `audio-isolation.log`. The earlier `f_media` FM-to-media step is now part of step H.

| Step | Action |
|---|---|
| A | Confirm FM 106.7 is audible. Otherwise the test is NOT AVAILABLE. |
| B, C | Keep FM source `0x46`, centered speakers and AuxDevice volume 20, and add the Linux DAC to the same mixer. The transition uses the existing `0x83` and `0x84` protective mute. |
| D | Play 192000 frames and verify both mixer channels and PCM movement. |
| E | Ask whether FM stayed audible. |
| F | Ask separately whether the Linux tone was audible. |
| G | Remove the DAC from the mixer, wait for the codec to idle, restore the FM route, require `OM_DACA=0x3F048414` and ask whether FM is audible. |
| H | Stop FM and play the two-second tone on the direct media route, source `0x4D`. |
| I | Offer the optional gain comparison. |

Lost FM makes the comparison `invalid_fm_lost`. FM and tone both heard gives `investigate_external_media_source`. FM heard with a silent tone gives `investigate_dac_delivery`, which points to DAC attenuation, internal routing, the codec or signal delivery. If FM does not return, the test fails.

### 0105 gain and routing configuration for review

| Stage | DVOL | `DAC Playback Volume` | HPVOL | AuxDevice | Codec route |
|---|---:|---:|---:|---|---|
| Ordinary media | 43 | 20 | 20 | `0x4D`, volume 20 | direct DAC |
| `a_mixer` | 43 | 20 | 20 | `0x4D`, volume 20 | mixer, same-side DAC |
| FM | unchanged | unchanged | 20 | `0x46`, volume 20 | mixer, FM only, `0x3F048414` |
| Isolation C to F | 43 | 20 | 20 | `0x46`, volume 20 | mixer, FM plus same-side DAC |
| Gain comparison | step below | step below | 20 | `0x46`, volume 20 | mixer, FM plus same-side DAC |

`FM In Playback Volume` is 4. Balance and fade are 15/15 outside the speaker tests.

**The optional comparison changes only DVOL.** It is offered only after a valid isolation result showed audible FM and a silent tone and the direct tone was not heard. If the direct tone was heard, the comparison is skipped and the result is PARTIAL.

| Step | Factory request | DVOL | `DAC Playback Volume` | Digital attenuation | Above held level | Combined model |
|---:|---:|---:|---:|---:|---:|---:|
| held | none | 43 | 20 | -49.88 dB | 0 dB | -111.15 dB |
| 1 | 10 | 40 | 23 | -46.40 dB | +3.48 dB | -107.67 dB |
| 2 | 8 | 32 | 31 | -37.12 dB | +12.76 dB | -98.39 dB |
| 3 | 6 | 24 | 39 | -27.84 dB | +22.04 dB | -89.11 dB |
| 4 | 4 | 16 | 47 | -18.56 dB | +31.32 dB | -79.83 dB |
| 5 | 2 | 8 | 55 | -9.28 dB | +40.60 dB | -70.55 dB |
| 6 | 0 | 0 | 63 | 0 dB | +49.88 dB | -61.27 dB |

- The comparison needs one consent, a new FM baseline and a separate consent for each step.
- Each step mutes with `0x83`, applies the protective AuxDevice mute, writes DVOL and reads it back, unmutes with `0x84` and plays 192000 frames with FM.
- After the tone the guide mutes again and restores DVOL 43, proved by readback, before asking about FM and the tone.
- The ladder ends at the first tone that is not reported silent, or when FM is not confirmed.
- STOP, failure and cleanup restore DVOL 43 behind the protective mute. A step that cannot be restored leaves the session in an unsafe state. `restore-media` refuses while a step is active.
- Headphone gain is never raised. The ladder stops at DVOL 0, the value factory PLAY initialization writes, and reaches it only after the five earlier steps were silent.

The combined model keeps HPVOL 20 and the WAV peak. Factory headphone gain is higher than the 20 held here, so even the last step remains well below the modeled factory level.

## 6. PE11 reverse input

Factory configuration names PE11 as `key_ic_para/reverse_det` and `back_io/back_input_io`, with input mux, pull-up and `back_io_data=0`. Desktop `0x2C30` selects input and pull-up, and `0x2C70` reports reverse when the pin reads 0. On 0104 `PE_CFG1` was `0x00047663`, leaving PE11 disabled in mux 7 with no pull. The kernel lists GPIO, `clk0`, `i2c0` and IR functions for PE11, and the device tree does not claim it. The neighboring PE9 and PE10 are configured as knob inputs in the same register, and the helper leaves their fields untouched.

The new consented test `r_pe11` sets only PE11 to input with pull-up, records the level in park, reverse and park again, and restores the previous mux and pull. It passes on 1, 0, 1. The helper refuses every other mux value and leaves PE11 alone if another function holds it. Cleanup restores PE11 after STOP or failure. Automatic reverse is still not packaged.

## 7. Camera frame rate

Before drawing began in the 0104 steering test, 37 frames arrived in 1.6 s, about 23 per second. While drawing, the same session averaged about 3.4 per second. The eight-second preview showed 25 frames in 8.243 s. The older gray preview was similarly slow, which points to the cost of per-byte writes to the framebuffer.

0105 composes each row in cached memory and copies it to the framebuffer in one block. Chroma offsets are computed once per chroma row, and frame statistics read whole rows. The output matches the 0104 conversion at 16 and 32 bits per pixel. The preview logs `cam-preview render_timing` with blit and statistics time. The actual frame rate still needs a radio measurement.

## 8. Front-panel buttons and knob push

`app_config.bin` is at SPI `0x27800`. `key_para.panel_key=0` is at `+0xBD0` and `KEY_para.SelMuteflag=1` at `+0xCC4`. The companion configuration names profile 0 as the 701 key panel. `KEY_IC` `0x1968` and `0x1974` to `0x1984` store that value at `0xE0A04868`. `SelMuteflag` is read only by the app_root key handling at `0x5EDC` and `0x601C`, which selects mute or menu behavior.

`KEY_IC.sec0` has SHA-256 `d9b830883d15ce3993b9c0918558e5ddcbefe7217ca74975eefee5371de65268`. Its initialization reads `panel_key` and `ir_type`, registers callback `0x1238` with UART_COM and starts the knob timers. It sends no MCU command. MCU receive `0x10` is a press and `0x11` a release. Payload byte 0 selects the table and byte 5 is the index. Types 0 and 1 use the selected profile at `0xE0A03BC0`. Type 2 is steering, type 4 IR and type 5 a single key.

Profile 0 maps these indices to factory key codes: `00` 0x223, `01` 0x22F, `02` 0x212, `03` 0x215, `04` 0x216, `07` 0x20C, `08` 0x20D, `09` 0x229, `0A` 0x217, `0B` 0x224, `0C` 0x223, `0D` 0x22B, `11` 0x22F, `12` 0x202, `13` 0x215, `14` 0x216, `15` 0x206, `16` 0x207, `17` 0x229, `18` 0x225, `19` 0x223, `1A` 0x218, `1B` and `1C` 0x211, `1F` 0x22A. The steering table uses 0x215 for PREV, 0x216 for NEXT, 0x224 for MUTE, 0x20C and 0x20D for volume. The physical panel positions are unknown.

- The knobs are PF4/PF5 and PE9/PE10. The matrix-key, DSA and power-key configurations are unused.
- Factory LRADC use is limited to the headlight reading.
- The init touch-strip handler at `0x90EC` applies beyond `tp_max_x` 800. POWER, HOME, MODE, NEXT, PREV and MENU are configured absent there. Only `power_min_mix` 50 to 90, volume up 100 to 145 and volume down 150 to 290 are set.
- 0104's Linux input devices were the two knobs, the touchscreen and LRADC. No KEY event was recorded.
- The first 0104 attempts for knob push, HOME, MODE, NEXT and PREV recorded no events. Three later knob-push windows recorded 14, 26 and 18 events, all knob rotation.
- No saved capture contains `0x10`, `0x11` or `0x1B`. Factory app_root can send `0x82` and `0xA4` while the MCU version is unread. A missing handshake remains a hypothesis, and those commands stay unsent.

Codex's ADC window observer `625e7a3` is integrated. During panel windows the observer now logs every one-second LRADC window and every raw touch edge.

`c_idle` records an eight-second idle baseline. Knob push, HOME, MODE, NEXT, PREVIOUS, POWER short press, MUTE and the other button each use three four-second press windows. Only STOP acts inside a window. MCU reports, Linux input events, GPIO, LRADC, raw touches and screen taps are merged into one monotonic timeline in `panel-correlation.log`.

A candidate signal must be absent during idle and must fall outside the idle LRADC range by more than two counts for ADC. Knob rotation is ignored. An MCU `0x10` or `0x11` candidate also shows the factory profile 0 key code. When the user confirms three presses, a candidate seen on all three is PASS, on two is PARTIAL, and otherwise UNKNOWN. No button mapping is assigned. Panel tests transmit nothing, and the steering-wheel remote test stays separate.

## 9. Headlights

Factory `app_root` `0xC848` reads LRADC data0 through `0x3280`. `0xBAB8` returns 1 for values 0 to 35 and 46 to 57. That state makes the factory firmware lower its display level, and the opposite state restores it. The 0104 headlight samples 39, 32 and 39 decode as off, on and off. The next vehicle input test saw the same values, so one more clean pass is useful.

0105 logs `factory_lights` read-only and marks `v_lights` PASS on off, on, off. It does not change brightness. With `ZCDParking=0`, the factory parking check reads PE10.

## 10. FM station selection and scanning

`fmfreq_area=1` gives the factory 87.5 to 108.0 MHz band. Desktop manual tuning steps 100 kHz and mutes around each change. Seek checks each channel in 100 kHz steps. Automatic scanning starts one step above the bottom of the band, stores up to 50 stations and ends on the first. This radio's tuner is `cid1=0x42`.

A new helper `zcd-fm-tuner` implements those sequences. The verified 106.7 `zcd-fm.bin` is byte-identical to 0104. `f_station` offers 0.1 MHz steps, 1.0 MHz up and seek in both directions. `f_scan` scans while muted and lets the listener browse `fm-stations.log`. Tuner gain stays 3 and AuxDevice volume stays 20. Seek stops after 60 s and scanning after 120 s. The legacy range helper shifted the stop-channel bits incorrectly; only the new helper corrects that.

## New hardware writes for review and approval

These writes run only after ALLOW ONCE on the radio and need approval before installation.

PE11, in `r_pe11` only:

- `PE_PULL0` `0x01C208AC` bits 23:22 = 1 (pull-up)
- `PE_CFG1` `0x01C20894` bits 15:12 = 0 (input)
- Restore the saved values of those same two fields, with mux limited to 0 or 7

FM tuner at I2C `0x10`, in `f_station` and `f_scan` only:

- Open uses the complete factory initialization from the earlier approved phase 2 path. On 0086 and 0104 the shorter phase 1 path was the one that ran, so the extra phase 2 writes have not been observed on this radio.
- Open writes `0x00=0x81`, `0x01` mask `0x80` = `0x00`, `0x15=0xDC`, `0x16=0x02`, `0x17=0x54`, `0x54=0x47`, `0x19=0x40`, `0x2D=0xD6`, `0x43=0x10`, `0x47` mask `0x0C` = `0x08`, then `0x00=0x11`, tuner gain 3 and unmute.
- Station set follows `fm.drv` `0x13D0` and `0x14B0` for any frequency from 87.5 to 108.0 MHz.
- Station set order: `0x49` mask `0x0F` = `0x0A`, the helper below, `0x01` mask `0x40` (`0x40` only at 107.10 MHz), channel range in `0x08` to `0x0A`, `0x16=0x02`, `0x17=0x54`, saved `0x46`, `0x00` mask `0x01` = `0x01`, channel in `0x07` and `0x0A`, `0x00` mask `0x02` = `0x02`, `0x4F=0x80` then its read value shifted right, `0x49` mask `0x0F` = `0x00`, unmute `0x4A` mask `0x20` = `0x00`, and gain 3 in `0x14` (masks `0x80`, `0x07` and `0x38`).
- The `0x510` helper writes `0x1B` mask `0x08` = `0x00`, `0x2C` mask `0x3F` = `0x12`, `0x1D` mask `0x40` = `0x00`, `0x41` mask `0x0F` = `0x0A`, `0x45=0x50`, `0x40` mask `0x70` = `0x70`, `0x19` mask `0x80` = `0x80`, `0x3E` mask `0x80` = `0x80`, `0x41` mask `0xE0` = `0xC0`, `0x34` mask `0x7F` = `0x0A`, `0x35` mask `0x7F` = `0x33` and `0x36` mask `0x7F` = `0x0A`.
- Seek setup follows `fm.drv` `0xBDC` with the default threshold entry `0x1D08`. Six registers are new to this project: `0x27` mask `0x30` = `0x30`, `0x2F` = `0x00`, `0x37` = `0x00`, `0x38` mask `0x3F` = `0x03`, `0x39` masks `0xC0` = `0x00` and `0x3F` = `0x08`, and `0x3A` mask `0xC0` = `0x40`. It also sets `0x49` mask `0x0F` = `0x0A`, `0x1B` mask `0x08` = `0x08`, `0x1D` mask `0x40` = `0x00` and `0x01` mask `0x3F` = `0x22`.
- Seeking writes the range in `0x08` to `0x0A`, starts with `0x00` mask `0x03` = `0x02` and mutes through `0x4A`.

The optional DAC gain comparison is listed in section 5.

No new MCU command is added. FM uses the existing `0x83` and `0x84` and the verified FM route.

## Preserved results and test scope

The verified speaker mapping is `0x80` front left, `0xA0` front right, `0xC0` rear left and `0xE0` rear right. It is stored in `overlay/etc/zcd-speaker-map.conf`, packaged in the initramfs and used by the speaker tests.

START FULL TEST offers NEW TESTS ONLY: `f_daconfm`, `f_station`, `f_scan`, `c_idle`, `c_knob_push`, `c_home`, `c_mode`, `c_next`, `c_prev`, `c_power`, `a_media`, `a_mixer`, `r_preview`, `r_pe11` and `v_lights`. The passed Bluetooth, speaker, equalizer, telephone, microphone and FM 106.7 tests remain available in their menus and in the full run.

## Codex review verdicts

- `625e7a3`: accepted and integrated. Extended to log every ADC window during guided panel tests.
- `86b21cd`: the gain and panel measurements are confirmed. `0x6D10` reads `DAC_DPC` and `0x6D14` sets `EN_DA`. The later 0104 knob-push attempts had events, all from knob rotation. The search for other DVOL writers found none. Codex advised against applying a maximum. 0105 includes DVOL 0 only as the last of six separately consented steps, with headphone gain still held.
- `bb8a3f8`: reviewed for isolation only. The preview remains on the Codex branch and is not integrated.

## Remaining audio causes

If the isolation tone is silent while FM is heard, the remaining candidates are DAC attenuation, internal codec routing, codec configuration and digital signal delivery. A heard isolation tone with a silent direct tone points to the external media source selection. Electrical output at the codec pins has not been measured.

## Offline validation

`tools/run-0103-offline.sh` ended with `RUN_0103_OFFLINE_OK` and `PREDEPLOY_0103_OK`. No test failed and none was skipped.

| Suite | Result |
|---|---|
| `test_0102_mcu_tx.py` | 4 passed |
| `test_0103_offline.py` | 6 passed |
| `test_zcd_play.py` | 11 passed |
| `test_play_kernel.py` | 7 passed |
| `test-arm-sync` | `ARM_SYNC_PTR_REPLAY_OK` |
| `test-drain` | 14 fixtures passed |
| `test_suniv_mix.py` | 6 passed |
| `test_panel_windows.py` | passed |
| `test_0105_offline.py` | 21 passed |
| Firmware audits | `STEER_MUSIC_OK`, `REVERSE_0104_OK`, `EQ_0104_OK` |
| `test_0104_angle.py` | 12 passed |
| `test_0103_package.py` | 348 passed, 0 failed |

The packaged full session covers 81 stages. Separate sessions cover NEW TESTS ONLY, tuner use, the gain ladder, consent, STOP, invalid isolation, missing pointer evidence, wrong running gain, panel correlation and missing devices.

An independent audit extracted the initramfs again. Every binary is ARM and matches its build output except the preserved 106.7 FM helper, which matches 0104. Every script matches its source and parses under BusyBox. The three WAVs match 0104. No mock switch is present in the binaries, and the live scripts call no self-test mode. `AUDIT_0105_OK`.

Memory: 9832801 bytes unpacked, 9848832 bytes as cpio and 4119035 bytes gzipped, within the 20 MB unpacked budget and the 6 MB load slot from `0x81000000`, with 26696 kB of available RAM. The boot script holds the boot command, which is byte-identical to 0104.

Both SPI backups kept SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, and the 0104 outputs are unchanged.

## Known limits

- Playback, mixer, gain and panel behavior are verified only against host models.
- Linux cabin audio is still unheard.
- Isolation mutes briefly while the DAC is added, and restores the same FM route before unmuting.
- An ADC window can include up to one second from before a panel window opened.
- FM scanning, the PE11 input and camera speed need a radio session.
- The minor 0104 logging issues are unchanged: try counters restart when a section is reopened, one call log line omits the command value, and the navigation result can show a stale call state.
