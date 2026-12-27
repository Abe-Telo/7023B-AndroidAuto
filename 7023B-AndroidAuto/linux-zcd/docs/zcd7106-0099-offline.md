# 0099 offline audio routing diagnostic

Offline only. The SD card was not accessed. MCU, UART, I2C, codec and amplifier commands were not transmitted. PE2 and A5 were not driven. Gain stayed at volume 20. 0099 is not installed.

## Codex commits

`7afce10` / local `a17e13b` is directionally correct: `ZCD_PLAY_CAPTURE=1`, a fresh per-run `play.log`, and exact `ZCD_PLAY result=OK`. The original four fragment cases did not prove two-run isolation, PID match, drain, hearing, STOP, or stale contamination.

`46b29aa` / local `25f9429` replayed the saved 0098 hashes and correlated drain, Aux ACKs and PE2 with the first non-clock RX. The original audit omitted register, pointer and `00:01:59` checks. Those checks are now required.

## 0098 findings kept

Both runs accepted 48000 frames, drained, and recorded `DAC_DPC=0x8002B000`, `OM_DACA=0xCCE68614`, `ADC_MIXER=0x03034004`. Hardware pointers 48020 and 48026. Aux restore `49 49 80 C0 A0 E0 67 77 13 67 77`. PE2 mux 7 data 0. Cabin silent. Empty `play.log` files caused the menu to skip HEARD. Do not repeat 0098.

## Routes in 0099

AUDIO opens a routing screen. Each verified route is START or SKIP, a one-second tone at volume 20, drain proof, then HEARD, NOT HEARD or SKIP.

- DAC stereo: factory play-start mux, Headphone Source DAC, AuxDevice `0x49`
- Mixer path: same HP pins through the analog mixer with FM and Line In off
- Left only and right only: same DAC path, one WAV channel silent
- FM listen: actual WLTW 106.7 station audio, not an internal tone

Disabled: AuxDevice `0x43`, modifiers `0x46`/`0x4D`, LINE IN without a cable, Bluetooth as a PCM substitute, individual speakers, LINEOUT, I2S on PD7-PD11, MCU `0x84`, PE2, A5, and any gain increase.

## Gain

0098 DVOL 43 is -49.88 dB. HPVOL 20 is -43 dB. Combined -92.88 dB. WAV peak -18.27 dBFS. Factory UI 20 maps HPVOL 39, -24 dB. Linux is 19 dB quieter at the headphone stage. Gain alone cannot explain silence: 0073 used higher DAC and headphone values and stayed silent. A future gain experiment stays disabled.

## Package

Build `ZCD7106-20261227-0099`. Initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes). Boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). Boot command `000C381533CD1AD923854415F918E299720250E76167A82472CB492CDCDC727A`. Init `AA16923C04B8141C418E5656D798EBF7EEE59B40FBB79AC98C7387D95B30474C`. Player unchanged `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. `PREDEPLOY_0099_OK`. Do not write the card. Do not send Abe to the car.
