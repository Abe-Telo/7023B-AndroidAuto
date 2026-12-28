# Why an FM-only result cannot settle Linux DAC routing

Offline review of the 0104 initramfs files beginning A2F18A6D and 5160D6DE. Both have the same audio helper (SHA-256 FD7BB2B26930FD832EC8418091BFD9FBD08FCC2E7027A30A417BF74495CF175F). Neither contains the following repairs. This branch is based on the RESUME correction 705d81e. No change to the staged files or radio.

## Two reproducible routing faults

1. In prepare_fm_dac_0104, both DAC mixer switches are set. The following apply_fm_analog clears the complete left and right source fields and sets only bit 2 of each five-bit field. Three such restores run before playback. In matching linux-custom sound/soc/sunxi/sun4i-codec.c, bits 10 and 18 select FM, 9 and 17 select the same-side DACs. A field value of 4 excludes the DAC. The corrected helper requests 6 in both fields only for this combined diagnostic. Ordinary FM stays unchanged. An older log saying dac_mix=1 reflects the requested experiment, not the mixer readback.
2. The suniv headphone playback route is a double enum at bits 24 and 25. TinyALSA 2.0.0 mixer_ctl_set_enum_by_string clears the structure and sets only item[0]. The numeric setter updates individual items. A single Mixer string thus requests left mixer and right direct DAC. The 0103R2 a_mixer sample 0xFDE28214 confirms this split. The fix uses numeric 1 1 for both mixer requests. Direct DAC already worked as an enum selection because both items are zero.

The new wait-ready helper checks DAC enable and the stereo path on the first RUNNING sample. It refuses a positive route claim on missing or inconsistent fields. A valid route alone does not establish audible sound. Retain user answers and the separate pointer/drain evidence.

## How to read an extracted session

Run python3 tools/audio/read_dac_return.py SESSION_DIRECTORY. It joins hardware PLAY starts with the first active interval by player PID and rejects ambiguous or missing owner evidence. It reads only commands.log and audio-commands.log. Compare the user result separately. A sample marked unconfirmed needs manual inspection.

| Register check | Meaning |
|---|---|
| OM_DACA masked by 0xFF1F9F00 equals 0xFF068600 | Stereo FM plus both DACs selected |
| Same mask equals 0xFF048400 | FM only, even with both DAC blocks powered |
| Same mask equals 0xFF028200 | Stereo DAC through mixers |
| Mux bits 25:24 equal 01 | Left mixer and right direct DAC |
| Mux bits 25:24 equal 00 | Direct DAC selected on both sides |

The fixes cannot explain direct DAC silence. The 0103R2 replay found 15 direct and one split-mux sample. All 16 showed DVOL 43 and HPVOL 20. The 0104 stereo WAV has 96,000 frames, both channels nonzero, 1 kHz, peak 4,000/32,768 (−18.27 dBFS). The Linux TLV model puts digital attenuation at 49.88 dB and HP attenuation at 43 dB. Combined with that WAV the peak is nominally 111.15 dB below a full-scale source at maximum codec settings. This is neither an electrical nor cabin measurement. AuxDevice and external amplification are excluded.

The critical difference is the extra 49.88 dB digital attenuation absent from the FM input. Speaker/master volume tests do not change that field. Factory audio.drv interface 1 setup at 0x6D10 clears DVOL. Saved PLAY 57, restore gate zero, conditional startup HPVOL 59 and cached ramp behavior do not prove steady-state factory gain. The older high-level silent tests lacked the later verified unmute sequence. They do not isolate gain under the same conditions.

## Next decisions

- Read the returned 0104 register samples before scheduling another run. A valid FM-only sample cannot exclude an audible DAC if routed correctly. If FM and DAC are both selected, music can mask a weak test tone.
- Keep the audible BT and FM controls. Confirm the repaired route at unchanged gain first. If still silent, investigate one variable at a time with a separately reviewed, low-start DAC-only level comparison or a verified loopback measurement. Keep the processor, analog gain and speaker map fixed. No gain increase in this branch.
- No evidence here establishes the AuxDevice board wiring, speaker pinout, PE2 load or physical output amplitude.

## Validation

59 host tests passed including route, playback, capture and PCM fixtures. In two targeted BusyBox sessions the old selectors yielded split and FM-only paths. Repeating them with patched scripts yielded both intended stereo selections. Three injected faults (disabled DAC channel, missing right mux, missing DAC inputs) failed both stages as intended. Host fixtures emulate registers and cannot certify the car. Rebuild and rerun the full package suite before deploying any changed image.
