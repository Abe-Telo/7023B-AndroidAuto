# 0094 hardware revision

Prepared offline on 2026-12-25. Not deployed. The card still holds 0093.

## 0093 facts used

- Cabin sound FAIL stands. Factory startup ran. Abe marked NOT HEARD.
- CAMERA loaded `sun4i-tvd` and failed because `basename` is missing.
- CONTROLS recorded 109 knob steps. Linux receives rotary input. UI volume stayed 0.
- No front-panel key. MCU, FM, USB, SD, and RUN ALL were not tested.
- UART2 has 0 `55 AA` frames.
- `OM_DACA` changed from factory `0xCC068614` to playback `0xCCE6861E`.

## 0094 changes

- Camera node selection uses `${n##*/}`. Already-loaded TVD `insmod` is success.
- Independent PE11 reverse-trigger watch. GPIO is read only.
- Live TVD preview after that watch.
- CONTROLS UI volume starts at 20. Each knob event logs direction and resulting volume. Playback stays muted.
- AUDIO records the 0093 FAIL and does not repeat factory startup or tone.
- MCU listen-only at 115200 and 460800.
- Packaged RAM validation fails on missing executables, libraries, and applets.

## Hashes

- Initramfs `7B88AEAF78FFD8DDD08219BA4BF9C711ADC8111E05E5D6DC5E85773DF5FED6C3`
- Boot script `DFF8CC4F82ED404B97D4B27978F165871CEE6A27E897E7CC3B1E7DCB2D0E3ED3`

Do not write the card until Abe approves that write. No SPI or MCU writes. MCU `0x83`/`0x84` stay unsent. Do not drive A5.
