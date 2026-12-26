# ZCD7106 0083 audio-path investigation

Recorded 2026-12-22 after Abe reported that neither 0082 tone was audible.

## 0082 result

- External audio processor communication: PASS
- Codec configuration: PASS
- ALSA playback: PASS
- Actual cabin sound: FAIL

Do not replay the 0082 tones. Do not raise volume.

## Factory source switching

Desktop source setter `0x8330` accepts `0x41`, `0x42`, `0x43`, `0x49`, and `0x50`. Any other value becomes `0x49`.

| App | Enter | Restore |
|---|---|---|
| Music `music.c` | `0x49` | |
| Movie | `0x49` | |
| FM | `0x42` | `0x49` |
| AUX / LINE IN | `0x41` | `0x49` |
| Bluetooth region | `0x50` | `0x49` |
| Boot default | `0x49` if state byte is 2, else `0x50` | |

`0x49` is stereo 2, +7.5 dB, loudness on. It is the factory MP3 and default restore source. It is not a named SoC pin. Board wiring from HPOUT to AuxDevice stereo 2 is unread. 0082 used `0x49`, which matches factory music.

`0x43` appears as a stored constant, not as a recovered app source-select call.

LINE IN start ioctl on `b:\AUDIO\FM` is aux `1`. LINE IN stop ioctl is aux `2`.

## Amplifier, mute, and power

- `sys_config` `mute_para` count 0. No factory PA GPIO.
- AuxDevice mute is volume `0x3F` plus speakers `0x9F 0xBF 0xDF 0xFF`.
- Desktop volume 0 or mute flag sends host `0x83` payload 0. The nonzero path sends host `0x84` payload 0. `0x83` is strongly indicated as mute or zero. `0x84` is strongly indicated as unmute. Neither byte was sent.
- No second I2C amplifier besides tuner `0x10` and AuxDevice `0x44`.
- Amplifier activation is AuxDevice I2C plus the MCU UART path, not a recovered GPIO.

## Linux analog path versus `audio.drv`

0082 `OM_DACA=0xCCE08014`: DACs on, mixers off, headphone unmuted, headphone source DAC, HPCOM direct driver, COMPTEN on, HPPA on, HPVOL 20.

Factory `audio_para.method=1` clears HPCOM_FC and COMPTEN, unmutes the headphone, sets mixer DAC+FM bits to 6, enables HPPA, and sets HPVOL 59. Factory play later enables the DACs. FM start uses the mixer and LHPIS/RHPIS.

The meaningful analog difference is HPCOM and mixer routing. Raising volume is not the next experiment.

## Tone and PCM

`zcd-tone-low.wav` SHA-256 `7BEB68E4386A7D49AD73D9A73970FCF0450EEA6745C87A339025992A97A68613`, 192044 bytes, stereo 16-bit 48 kHz, 48000 frames, peak 4000 both channels, RMS 2828, about 1000 Hz, left equals right. 0082 mixer during playback: Headphone Source DAC, mixer switches off. PCM, amplitude, and channel selection are not the failure.

## QN8035 FM plan

0082 CID2 `0x06=0x84` and channel `0x07=0x30` match QN8035. Analog outputs are ALO and ARO. Factory `fm.drv` init at `0x8d4` is recovered. Crystal writes `0x15=0xDC 0x16=0x02 0x17=0x54` match a 24 MHz reference. 0083 prints this plan and does not write tuner registers.

FM is an independent analog path: QN8035 ALO/ARO, codec FMIN, mixer, HPOUT, AuxDevice source `0x42`. A later approved FM listen can isolate DAC routing from the cabin amplifier.

## 0083 image

0083 observes analog registers, prints the FM plan, and times a read of `/dev/mmcblk0p2`. It does not replay 0082. The 1 MHz DTB is validated: hash `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`, `bus-width = <1>`, `max-frequency = <0xf4240>`. The 400 kHz rollback hash remains `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. Abe approved the Disk 1 write at 2:52 PM ET. 0083 booted. The 3:24 PM ET return showed analog observe only. Live SD stayed 400 kHz because OSTree loads the p2 DTB, not the FAT 1 MHz file.
