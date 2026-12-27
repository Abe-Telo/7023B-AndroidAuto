# Offline audio finish review, 2026-12-27

This review used this radio's SPI backup, extracted `audio.drv`, the Linux suniv codec driver, and the saved 0096 logs. No card write, MCU transmit, GPIO write, or gain change was made. Cabin sound remains FAIL. 0096 was not repeated.

## Factory script and codec startup

SPI `sys_config` value base `0x607C` stores `audio_para.method=1` at `0x9F7C`. The same script model recovers `uart_para2.uart_used=1` at the previously recorded address `0x9DA8`. `app_config.fex` `[audio_para]` contains only `audio_id=0`. That application key is separate from the driver `method` key.

`audio.drv` `0x774` reads `audio_para.hp_driver_need`. That key is absent from the SPI backup. A failed read forces the stored interface value to 1. Init then calls analog setup `0x68C0` and later selects the interface from that stored value.

Analog setup maps codec `0x01C23C00` and programs `OM_DACA` at `+0x20`. It reads `audio_para.method`. A failed read forces method 0. Because this radio's key is 1, the nonzero path clears HPCOM bits 23:22 and COMPTEN bit 21. A zero method would set HPCOM bits 23:22 and would not take that clear path. The setup then sets headphone bits 26 and 27, writes mixer fields 6, enables HPPA, and writes HPVOL 59. Play start `0x6F18` sets the same headphone bits again, clears headphone-source bits 24 and 25, and enables the analog DAC bits. Factory play does not rewrite HPCOM or COMPTEN. No packed `0xCC068614` constant exists in `audio.drv`.

A successful script read of method 1 is a static key value. No factory live `OM_DACA` capture exists, so the executed factory register is not a measurement.

## Headphone switch polarity

Linux suniv `Headphone Playback Switch` is `SOC_DOUBLE(..., 1, 0)`. Invert 0 means mixer On writes `OM_DACA` bits 26 and 27. Those bits are named `LHPPAMUTE` and `RHPPAMUTE` in the kernel header. The diagnostic field names `lmute` and `rmute` print the raw bits. They are not a separate mute measurement.

0096 evidence:

| Snapshot | `OM_DACA` | Switch | bits 26/27 | HPCOM | COMPTEN | HPVOL |
|---|---|---|---|---|---|---|
| before playback | `0xCC068614` | On, On | 1, 1 | 0 | 0 | 20 |
| during playback, after player exit | `0xCCE68614` | On, On | 1, 1 | 3 | 1 | 20 |
| after shutdown | `0xC0E68614` | Off, Off | 0, 0 | 3 | 1 | 20 |

The during-playback `lmute=1 rmute=1` line matches Headphone Playback Switch On. It is not evidence that Linux left the headphone path muted. Factory analog `0xCC068614` uses the same bits. After shutdown the helper set the switch Off and the bits cleared.

Linux DAPM powers HPCOM at value 3 and enables COMPTEN while the headphone path is on. 0096 therefore left the method=1 analog write before playback and recorded the Linux HPCOM state after the player had already exited. 0084 already held `0xCC068614` during the second tone, and Abe reported complete cabin silence. The HPCOM change is a real Linux difference from the method=1 startup bits. It is not a sufficient explanation of the cabin FAIL.

## 0096 playback limits

The one-second tone reached PCM `RUNNING` with hardware pointer 292. The player had already exited before the during-playback snapshot. The ready check classified FAILED. Pointer 292 remains one sample. Total played frames, electrical output, and cabin sound stay separate.

The input watch recorded clockwise steps to volume 23, and the during-playback snapshot read `audio.vol` 23. The first-tone command log never applied a live volume change. Mixer headphone volume stayed 20. The file value is not a codec or AuxDevice apply during that tone.

Abe tapped NOT HEARD. `HARDWARE audio FAIL` stands.

## What this review does not finish

Linux 0096 configured the recorded codec route, headphone switch, AuxDevice source `0x49`, and volume byte `0x13`. Those software results are not cabin sound. Factory MCU requests `0x82`, `0x83`, `0x84`, `0x98`, `0x99` and `0x9A` stayed unsent. PE2 stayed observe-only at mux 7. A5 stayed undriven. The amplifier circuit is unread. Codec attenuation remains a model of recorded fields, not a cabin measurement. Gain was not raised.

Offline research can separate these records. It cannot produce cabin sound. A later approved test would still need one distinction at a time, with volume 20, listen-only UART, and no PE2, A5, or gain write. Do not install 0097, rewrite the card, or repeat 0096 without Abe's approval.

## Reproduce

```
python3 tools/audio/audit_audio_finish.py SPI AUDIO_DRV KERNEL AUDIO_LOG MENU_LOG WATCH_LOG
python3 tools/audio/test_audio_finish.py
```
