## 2026-12-30 0107R3 offline

0107R2 physically confirmed Bluetooth music, volume rotation, headlights and automatic day/night. Physical `0x10`/`0x11` remain absent. 0107R3 keeps factory panel mappings, learning for unresolved inputs, and software handlers that stay unbound until a real or learned event. Knob push is not defaulted to `0x0B`. Production gain stays DVOL 43, mixer 20, HPVOL 20. Live 0107R3 vehicle confirmation is pending.

## 2026-12-29 0107R1 final integration

`ZCD7106-20261229-0107R1` was rebuilt offline after independent verification of Codex `dfe6d37`. Initramfs `9818EAB7753EC617551CA7E147AFF2B93191D54A407FCA83ABA2E446A73D72EE` (5583490 bytes). Boot script `1C42C414A3BD0303DED94CCCDAAF6444E0DC4CBF08E7ED8D963E4BEAF2820E4F` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `240D25AF8978CB810A56BA4471AD2CD4F40ED9A314EFAB9F87E2548415154252` (802336 bytes). Packaged panel service `52DB24E7B0A3777E1E126DE7650B3905CE86A175010BA4315C3299D2576450AF` (674052 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous f30cd4e 0107R1 initramfs `C684204EEFC408665FE633D6CDF889F1405A7766DB9A3EBAB513E1C338184EC1` is preserved. Intermediate rebuild `4518D037FADE03536CA2A920403CDF61711E5FB01501260A34DE5E07EEFC460F` is preserved. 0107 initramfs `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` and 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` are preserved. SPI hashes unchanged. The SD card was not written for this rebuild. Last recorded boot magic remains `eGON.BT0`.

Codex `dfe6d37` is partially confirmed. KEY_IC profile-zero table `0xE0A03BC0` has 32 entries. PREVIOUS `0x03` and `0x13` both map to `0x215`. NEXT `0x04` and `0x14` both map to `0x216`. Payload types 0 and 1 both use the `panel_key` profile table. `0xE0A03940` is `panel_key` profile 1 and is unused because this radio has `panel_key=0`. MCU `press_ms` keeps payload types separate. MCU `0x1C` is unclassified evidence, not a key repeat. Saved 0105R2 stale ADC records do not classify. Learning stays for NEXT/PREVIOUS short and hold, knob push and hold, and MODE/HOME/POWER. ADC/GPIO stay observe-and-log only. Production gain stays DVOL 43, mixer 20, HPVOL 20. Touch cal stays `invert_x 1`.

Abe clarified that Linux-generated audio has never produced a recognizable sustained cabin tone. Historical hearing answers stay as evidence. Linux speaker audio is not classified as working. Bluetooth music, FM, telephone, volume rotation and speaker settings remain working production features and are not mandatory diagnostic questions.

Offline validation: `PANEL_TIMING_R1_OK`, `PANEL_TIMING_REPLAY_OK`, `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `PANEL_UI_TESTS passed=35 failed=0`, `PANEL_TESTS_OK`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=437 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `FOCUSED_GAIN_OK`, `GAIN_RECOVER_OK`. Unpacked 12991121 bytes, available RAM 26696 kB. Do not send Abe to the car until the card is verified ready. See `linux-zcd/docs/zcd7106-0107r1-offline.md` and `FEATURE_STATUS_0107.md`.

# 0107 front panel, knob, and headlight feature status

This matrix separates recovered factory software mappings, implemented production handlers, and physically confirmed controls. Factory table codes are not physical confirmation. Saved 0103R2, 0104, 0105R2 and 0106 logs contain no MCU `0x10` or `0x11` panel events.

| Control or function | Recovered factory code | Implemented production handler | Physically confirmed |
|---|---|---|---|
| Profile-zero KEY_IC table `0xE0A03BC0` | Yes. 32 words: `223 22F 212 215 216 000 000 20C 20D 229 217 224 223 22B 000 000 000 22F 202 215 216 206 207 229 225 223 218 211 211 000 000 22A` | Payload types 0 and 1 both use this `panel_key=0` table. Types stay separate in mapping | No vehicle `0x10`/`0x11` capture |
| KEY_IC profile-1 table `0xE0A03940` | Yes. 32 words starting `000 223 000 000 000 20D 000 20C 000 229` | Unused on this radio because `panel_key=0` | No |
| MCU RX `0x10` press / `0x11` release | Yes. Payload byte 0 is table type. Payload byte 5 is table index | Down, release, 800 ms hold from press to release | No |
| MCU RX `0x1C` | Path exists in KEY_IC | Recorded as unclassified raw evidence only | No |
| NEXT short | Factory candidate index `0x04` / host `0x216`. Upper index `0x14` also maps to `0x216` and stays unconfirmed | Bluetooth or local next; FM seek forward. Hold is a separate learned action | No |
| PREVIOUS short | Factory candidate index `0x03` / host `0x215`. Upper index `0x13` also maps to `0x215` and stays unconfirmed | Previous track; FM seek back. Hold is a separate learned action | No |
| Knob rotate | 0106 video and earlier logs show volume change | CW volume up, CCW volume down, range 0-39 | Rotation yes; factory SEL cycle no |
| Knob short push | Index `0x0B` is factory mute action, not a confirmed knob code | Mute only after a learned mapping. Not defaulted to `0x0B` | No |
| Knob hold | Unresolved in factory backup | Opens sound settings after a learned hold | No |
| MODE/HOME/POWER | One physical button. Factory names overlap | Unbound until learned. Short Home or source cycle. Long opens standby menu. Hold does not also fire short | No |
| Optional external remote | Accessory path only | Separate mapping slot | Vehicle has no steering-wheel buttons |
| Button learning | N/A | Three presses, unique stable map, persist in `panel.map`. ADC/GPIO alone cannot assign a button. A matched Linux media key or decoded MCU event is required. | Needs a later car capture |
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
