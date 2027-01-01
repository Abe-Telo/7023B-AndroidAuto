# 0109 Factory Audio Test redesign and factory gain review

Offline only. The SD card was not written. No UART, I2C, SPI device, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer. Production gain stays DVOL 43, mixer 20, HPVOL 20. Linux cabin audio stays unconfirmed. Owner pops, faint sound and H buzz stay unconfirmed.

The audio redesign started on `cursor/0109-audio-fat-f264` from Codex `7e66f06` as commit `fbf7b017000b586152511a8b06e8baee5fb9e6ed`. Combined offline package `ZCD7106-20270101-0109` now carries that Factory Audio Test. See [zcd7106-0109-offline.md](zcd7106-0109-offline.md).

## 0108 return correlation

Saved `p3/zcd-ui/factory-audio.log` holds 35 recorded attempts. `ui.log` also starts attempt 36 (`B` strong) and then restores without a recorded result.

| Codex claim | Log result |
|---|---|
| Ten Code D attempts | Confirmed: 7, 8, 9, 10, 12, 29, 30, 31, 32, 33 |
| Click/pop on D attempts 8 and 33 | Confirmed `result=click-fail` |
| D raw DVOL 24, mixer 39, HPVOL 20; A DVOL 43, mixer 20, HPVOL 20 | Confirmed in the attempt log. D helper wrote `DAC Playback Volume 39` and HPVOL 20 |
| About 22.04 dB more nominal digital gain on D | Confirmed as `(43-24)*1.16`. This is the suniv DVOL TLV model, not cabin SPL |
| H attempts 22 and 23 accepted 96000 frames and drained | Confirmed `accepted=96000 drain=OK result=unmarked-no-tone` |
| WAV bursts 100-450, 550-900, 1000-1900 ms; 20 ms fades | Confirmed in the 0108 `write_pcm_wav` generator. Those fades are inside one 2 s file |
| PLAY STRONG refused on elevated C-F | Confirmed in `ui.log`. The 0108 button stayed visible and the refusal was silent on screen |
| No `heard` result | Confirmed |

Abe later recalled pop or noise on potentially all profiles A-H. `ui.log` records `fatclick` taps on A, B, C, D, F and G. E has no `fatclick`. H has missed taps after attempts 22 and 23 and no `fatclick`. Classification ran only after play completed. Attempt 4 (`B` strong) received three `fatclick` taps about 5.3-10 s after the play tap and still recorded `unmarked-no-tone`. Those taps were ignored. Unmarked and unanswered results are not confirmed silence.

0108 Factory Audio Test reapplied the profile and sent MCU `0x84` on every play. STOP/Back sent `0x83` then `0x84` and restored Bluetooth. Leftover C/D/E/F gain recovered to DVOL 43, mixer 20, HPVOL 20. One leftover D recover readback was `DAC_DPC=0x80018000` `OM_DACA=0xCCE48414` before restore.

## Factory gain re-read

SPI SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, size 8388608, unchanged after the read. Extracted `audio.drv` SHA-256 `ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550`. `FACTORY_PLAY_CACHE_STATIC_OK` and `FACTORY_AUDIO_AUDIT_OK`.

- Analog init writes HPVOL 59, then the PLAY cache is replaced from the hardware getter. Inverse mapping HPVOL 59 -> PLAY 30. Default PLAY 20 maps to HPVOL 39. PLAY 57 maps to HPVOL 59.
- Setup at `0x6D20` clears the DAC digital attenuation field.
- Analog method 1 clears HPCOM at `0x695C` and COMPTEN at `0x6968`. 0108 prepare wrote method 1 `OM_DACA=0xCC068614` with `hpcom=0` `compten=0`. Later Linux playback samples can show HPCOM/COMPTEN from the production DTB path. That is Linux register state, not a factory live measurement.
- Headphone PA bits sit in `OM_DACA`. 0108 `hppa` is 0 before prepare and can be 1 after Linux enables playback.
- AuxDevice I2C `0x44` media plan writes `0x49` then `0x4D`, speakers `0x80`/`0xC0`/`0xA0`/`0xE0`, volume. FM uses `0x42` then `0x46`. 0108 H wrote FM analog `OM_DACA=0x3F068614`.
- MCU `0x83` mute and `0x84` unmute remain the verified speaker-path helpers. Desktop mute-gate audit matched `0x83` 110 cases and `0x84` 26 cases. Do not send `0x80` or `0xB9`.
- Production Linux model remains DAC mixer 20, raw DVOL 43, HPVOL 20. Nominal digital -49.88 dB, analog -43.00 dB.

## Redesign

The test stays at Settings → Sound → Factory Audio Test. The diagnostic menu is not required.

Profiles:

| Code | Route and gain |
|---|---|
| A | Factory media `0x49`/`0x4D`, DVOL 43, mixer 20, HPVOL 20 |
| B | Stereo mixer, production gain |
| C | Digital DVOL 40, HPVOL 20 |
| D | Priority digital DVOL 24, HPVOL 20 |
| E | Analog HPVOL 22, DVOL 43 |
| F | Analog HPVOL 32, DVOL 43 |
| G | Factory AUX `0x41`, production gain. Physical AUX stays unverified |
| H | FM alone. FM In on, DAC mixer off, no Linux PCM |
| I | FM plus continuous digital silence |
| J | FM plus continuous Linux tone. This is the old 0108 H path |

Raised digital and analog gain are never combined. C-F restore production gain on every exit. PLAY STRONG is a louder waveform, peak 16384 versus 4000, at the same profile gain. It is available on A, B, G and J. On C-F the screen shows `PLAY STRONG UNAVAILABLE` and `PLAY STRONG unavailable: this profile already raises gain.` On H and I it shows that the profile has no Linux tone.

Each profile prepares the route once, restores speakers and source, sends verified MCU unmute `0x84`, settles 300 ms, then plays continuous PCM: 1 s silence, 3 s 440 Hz, 1 s silence, 2 s 880 Hz, final silence. H listens to FM for 8 s with no PCM. Source, gain and unmute stay unchanged through silence and tone. REPLAY reuses the prepared route. PREVIOUS, NEXT, PLAY, REPLAY and STOP are large. The current phase is shown.

Results: HEARD CLEARLY, FAINT SOUND, CLICK OR POP ONLY, BUZZ OR INTERFERENCE, SILENT, UNCERTAIN. A tap during play is held until play completes. Every attempt is preserved. Unanswered is not confirmed silence. Call and reverse still restore the test route first.

`fat-snap` records register snapshots, PCM state, mixer switches, PE2 observe-only and MCU observe-only at prepare, unmute, PCM start/end and FM listen. PE11 stays input-only. PE2 stays undriven.

## Offline checks

These checks are not cabin sound. Combined-package results:

- `UI_TESTS passed=84 failed=0`
- `UI_0107_TESTS passed=76 failed=0`
- Combined offline suite `UI_0107R3_TESTS passed=211 failed=0`
- Follow-up after adding FAINT SOUND, BUZZ OR INTERFERENCE and UNCERTAIN hit checks: `UI_0107R3_TESTS passed=214 failed=0`
- Waveform dump: 384000 frames, 48 kHz, silence and 440/880 Hz windows
- Host `zcd-play` accepted 384000 tone and silence frames and drained. Mock xrun failed without restart
- Host replay covered interruption, pending click, PLAY STRONG refusal, gain-fault recovery, call interruption on A-J, and reverse interruption
- Combined package overlays `zcd-audio-func.sh` so H/I/J `prepare_fm_only_0109` and `fat-snap` are present. Packaged helper `1DA76F177D13CCD66985086D46B93D4EE7EB389BD05C5D5EA42273BE15971D43`

Do not install this tree until review and a named write. Do not send Abe to the car for this offline redesign.
