## 2026-12-29 0107R1 focused diagnostics and leftover-gain recovery

`ZCD7106-20261229-0107R1` is prepared offline in `f1c200s-linux-zcd/output/0107r1`. Initramfs `C684204EEFC408665FE633D6CDF889F1405A7766DB9A3EBAB513E1C338184EC1` (5581041 bytes). Boot script `2C6D2D34CC8D5090E79B7627FA24304A3776D57667459AB24178636F36FED480` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `47F9E81B8F674E1675CAE57AB6B9C5E85EB49768D1E9F5B04AA7DBA256543897` (802244 bytes). Packaged panel service `62FBA567DD676BDFBD56AF57CA468F41019F5AB6135DB3D163E8511CAB2160B8` (674156 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107 hashes are superseded, not deleted: initramfs `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes), boot script `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC`. SPI hashes unchanged. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Codex `f909b70` is accepted with repairs and is not installed as-is. 0107R1 keeps restore-before-ask, conflicting confirmation as OBSERVED, removal of `0x88` and Bluetooth setup from gain comparison, removal of mute/knob/channel retests, matching ON/OFF calibration with `saw_on`, the focused remaining-checks menu, recovery comprehensive diagnostics, exit 2 and 4 routing, `invert_x 1`, factory PLAY cache, HPVOL 59, PLAY 30, the 88.88 dB model, HPCOM DTB comparison, and factory button profile/type-1 tables.

Abe clarified that Linux-generated audio has never produced a recognizable sustained cabin tone. Historical hearing answers stay as evidence. Linux speaker audio is not classified as working. Bluetooth music, FM, telephone, volume rotation and speaker settings remain working production features and are not mandatory diagnostic questions.

ADC/GPIO learning is observe-and-log only. A matched Linux media key or decoded MCU event is required. Unsuccessful attempts are logged. Knob tap and knob hold stay separate. FM mixed-tone questions run after gain restore and before `0x83`. Leftover `audio.gain` is recovered independently to DVOL 43, mixer 20 and HPVOL 20. Production gain is unchanged. Raised digital and analog gain are never combined.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `PANEL_UI_TESTS passed=31 failed=0`, `PANEL_TESTS_OK`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=426 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `FOCUSED_GAIN_OK`, `GAIN_RECOVER_OK`. Unpacked 12990525 bytes, available RAM 26696 kB. `test_focused_gain.sh` is a stubbed test of the real gain script. It ran on host `sh` and again under packaged ARM BusyBox with qemu. Neither run is a live radio test. Do not install 0107R1 until Abe approves that write. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0107r1-offline.md` and `FEATURE_STATUS_0107.md`.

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
