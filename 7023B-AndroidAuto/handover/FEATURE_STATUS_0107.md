# 0107 front panel, knob, and headlight feature status

This matrix separates recovered factory software mappings, implemented production handlers, and physically confirmed controls. Factory table codes are not physical confirmation. Saved 0103R2, 0104, 0105R2 and 0106 logs contain no MCU `0x10` or `0x11` panel events.

| Control or function | Recovered factory code | Implemented production handler | Physically confirmed |
|---|---|---|---|
| Profile-zero KEY_IC table `0xE0A03BC0` | Yes. Indices 00-0F: `223 22F 212 215 216 000 000 20C 20D 229 217 224 223 22B 000 000` | Decoder uses type 0 table | No vehicle `0x10`/`0x11` capture |
| KEY_IC type 1 table `0xE0A03940` | Yes. `000 223 000 000 000 20D 000 20C 000 229 000 000 000 000 000 000` | Decoded separately; no profile-zero role inheritance | No |
| MCU RX `0x10` press / `0x11` release | Yes. Payload byte 0 is table type. Payload byte 5 is table index | Down, release, 800 ms hold from press to release | No |
| MCU RX `0x1C` | Path exists in KEY_IC | Recorded as repeat evidence only | No |
| NEXT short | Factory candidate index `0x04` / host `0x216` | Bluetooth or local next; FM seek forward. Hold repeat not enabled | No |
| PREVIOUS short | Factory candidate index `0x03` / host `0x215` | Previous track; FM seek back. Hold rewind not enabled | No |
| Knob rotate | 0106 video and earlier logs show volume change | CW volume up, CCW volume down, range 0-39 | Rotation yes; factory SEL cycle no |
| Knob short push | Index `0x0B` is factory mute action, not a confirmed knob code | Mute only after a learned mapping. Not defaulted to `0x0B` | No |
| Knob hold | Unresolved in factory backup | Opens sound settings after a learned hold | No |
| MODE/HOME/POWER | One physical button. Factory names overlap | Unbound until learned. Short Home or source cycle. Long opens standby menu. Hold does not also fire short | No |
| Optional external remote | Accessory path only | Separate mapping slot | Vehicle has no steering-wheel buttons |
| Button learning | N/A | Three presses, unique stable map, persist in `panel.map` | Needs a later car capture |
| Factory SEL cycle | Eleven settings; skip bass/treble when EQ preset active | Optional Settings knob mode | No |
| Headlight classifier | app_root `0xBAB8`: 0-35 ON, 36-45 OFF, 46-57 ON, 58-63 OFF | Debounced service, 8 matching samples | No. Saved 39/32 also appear with knob activity |
| Automatic day/night | N/A | Only after accepted calibration and automatic mode | No |
| High beam | No separate signal recovered | Not displayed | No |
| PE2 | Observe-only | Undriven | No electrical mapping |
| PE11 | Reverse input | Input-only | 0105R2 reverse labels remain |
| Factory PLAY cache | ARM replay seeds PLAY 30 / HPVOL 59 after init | Diagnostic comparison only | No live factory register capture |
| Linux production gain | Mixer 20, DVOL 43, HPVOL 20 | Held at 20 / 20 | Cabin sound FAIL from 0106 |
| Factory Gain Comparison | N/A | Stages A-F, restore after every step | Needs a later approved car test |
| HPCOM routing | Linux DTB Headphone to HPCOM; factory method 1 clears HPCOM | Production DTB unchanged | Electrical mapping unconfirmed |

Offline 0107 hashes after the Factory Gain Comparison rebuild: initramfs `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes), boot script `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC` (19295 bytes). The SD card was not written. Factory replay, Linux readback and speaker confirmation stay separate.
