# 0108 front panel, extra KEY_IC evidence, and mapping status

This matrix separates recovered factory software mappings, implemented production handlers, and physically confirmed controls. Factory table codes are not physical confirmation. Saved 0103R2, 0104, 0105R2, 0106 and 0107R2 logs contain no MCU `0x10` or `0x11` panel events.

| Control or function | Recovered factory code | Implemented production handler | Physically confirmed |
|---|---|---|---|
| Profile-zero KEY_IC table `0xE0A03BC0` | Yes. PREVIOUS `0x03`/`0x13` → `0x215`. NEXT `0x04`/`0x14` → `0x216` | Types 0 and 1 only. Auto-map only unmatched short type 0/1 PREVIOUS/NEXT | No vehicle `0x10`/`0x11` capture |
| KEY_IC type 2 table `0xE0A04340` | Yes. Index 0 → `0x215`, index 2 → `0x216`, indices 1 and C → `0x224` | Evidence only in `panel-rx.log`. Not queued as an action | No |
| KEY_IC type 4 IR | Address from payload bytes 1 and 2, key from payload byte 5 masked `0x7F` | Logged as `IR_UNASSIGNED` | No |
| KEY_IC type 5 | Press `0x22A`. No type 5 release | Logged as `TYPE5_22A`. Unbound. Factory table shutdown code, not proven POWER | No |
| Linux media keys | Encoded as type IDs 2 through 4 | Remain a separate Linux input path | Unconfirmed as panel buttons |
| Knob rotate | Earlier video and logs | Volume up/down | Yes on 0107R2 |
| Knob short push | Not defaulted to `0x0B` | Mute or SEL only after a learned mapping | No |
| Knob hold | Unresolved | Sound settings only after a learned hold | No |
| MODE/HOME/POWER | One physical button | Unbound until learned. Distinct from knob push and knob hold | No |
| Optional external remote | Accessory path | Separate mapping slot | Vehicle has no steering-wheel buttons |
| Test Mapping | N/A | Refuses to run an action without a saved mapping | 0107R3 map-page tap sent `0x8A` without a learned mapping |
| Headlights | app_root `0xBAB8` | Debounced classifier | Yes on 0107R2 |
| Touch cal | N/A | `invert_x 1` | Recovery path kept |
| PE11 | Reverse input | Input-only | 0107R2 reverse passed |
| PE2 | Observe-only | Undriven | No electrical mapping |
| Android Auto readiness | Saved p2 LEHU 0.3.0 and 92-entry manifest | Check stays off the UI thread. Background prepare is gated. `allow-wired` absent | No first frame. `Phase::Identified` and `/tmp/zcd-aa-connected` are not projection |
