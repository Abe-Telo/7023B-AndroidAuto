# ZCD7106 controlled cabin playback test

Abe approved these factory-derived volatile bytes on 2026-12-22 2:01 PM ET, subject to verification. The bytes below were rechecked against packed `AuxDevice.drv`, the PT2313/TDA7313 command map, and this radio's mixer names. 0082 executed them on the radio. AuxDevice communication, codec configuration, and ALSA playback passed. Abe reported at 2:32 PM ET that neither tone was audible. Cabin sound: FAIL. Do not replay this test.

Objective: audible cabin sound. ALSA success or an I2C ACK is not that result.

Chip mark at `0x44` is unread. The bytes below are the factory `AuxDevice.drv` protocol, which matches the public PT2313/TDA7313 command map.

## Factory defaults recovered from firmware

- Slave 7-bit `0x44`, write address `0x88`, one command byte.
- Packed defaults: UI volume `20`, balance `15`, fader `15`, input `0`.
- Desktop open default source `0x49`: stereo 2, gain +7.5 dB, loudness on.
- Volume table UI 20 -> chip `0x13` (-23.75 dB). UI 5 -> chip `0x31` (-61.25 dB).
- Center speakers: `0x80 0xC0 0xA0 0xE0`.
- Flat tone: bass `0x67`, treble `0x77`.

Factory init order from `AuxDevice.drv` `0xf20`:

1. `0x49`
2. `0x49`
3. `0x80`
4. `0xC0`
5. `0xA0`
6. `0xE0`
7. `0x67`
8. `0x77`
9. volume chip byte
10. `0x67`
11. `0x77`

## Proposed low-volume sequence

0082 starts muted, plays a short low-amplitude tone at UI volume 5, then a second controlled tone at factory UI volume 20. Codec levels stay at 20/20. Mute is restored on completion, failure, or timeout. Volume does not jump above the factory default.

Mute first:

```
i2c slave 0x44: 0x3f 0x9f 0xbf 0xdf 0xff
```

Then factory init at UI volume 5:

```
i2c slave 0x44: 0x49 0x49 0x80 0xc0 0xa0 0xe0 0x67 0x77 0x31 0x67 0x77
```

Then codec, kept below the 0074 levels:

```
tinymix -D 0 set "Headphone Source Playback Route" DAC
tinymix -D 0 set "DAC Playback Volume" 20
tinymix -D 0 set "Headphone Playback Volume" 20
tinymix -D 0 set "Headphone Playback Switch" 1 1
tinyplay /mnt/zcd-boot/zcd-tone-low.wav
```

Then mute again with the mute bytes above, and turn the headphone switch off.

Second controlled tone at factory UI volume 20:

```
i2c slave 0x44: 0x49 0x49 0x80 0xc0 0xa0 0xe0 0x67 0x77 0x13 0x67 0x77
tinymix -D 0 set "Headphone Playback Switch" 1 1
tinyplay /mnt/zcd-boot/zcd-tone-low.wav
```

Then mute and restore the headphone switch off.

The helper `zcd-aux plan-low` prints this processor sequence and does not send it. `zcd-aux plan-low --execute` still refuses unless `ZCD_AUX_EXECUTE=1`.

0074 already powered the codec and the cabin stayed silent. This test adds the missing AuxDevice init. A silent cabin after these bytes is a new result, not a repeat of 0074.
