# Factory panel press and release

## Multifunction SEL knob correction

The owner observes mute and cycling options on the volume knob push. MODE/HOME/POWER is a separate button. Index 0B maps to the MUTE action in the profile, but the knob may produce a different SEL input. Do not hardcode 0B or trigger both mute and selection on one press.

Run `python3 tools/audio/audit_sel_mute.py /path/to/spi-original.bin` against the original backup. The text at SPI 28F8B and compiled word at 284C4 both set SelMuteflag to 1. The Chinese FEX comment describes combined menu behavior, not simply returning to a previous menu. App_root 0xBBC0 through BBDC fetches the value into C9E18. A5EDC and A601C test it.

App_root offsets below are hexadecimal. A3C384 handles a control overlay. With selector below 11, event value 1 and application key 29, 57, 61, 62 or A9 converge at A3C440. The separate A3C820 path calls the same A3D7BC selector. This increments modulo 11, skipping 00 and 01 when the EQ field at +16 is nonzero. It saves selection in settings group 10 at +24. A3D680 restores it for initial selector 0B. A3C4C8 allows event values 1 and 2 for adjustments. Examples 06/86 increase and 07/87 decrease bass. These are application events, not MCU commands.

| Selector | Factory graphic / setting | Handler |
|---|---|---|
| 00 | Bass | 3BB38 |
| 01 | Treble | 3BBCC |
| 02 | Balance | 3BC60 |
| 03 | Fade | 3BCF4 |
| 04 | EQ off, classic, rock, pop | 3BD88 |
| 05 | Loudness | 3BE34 |
| 06 | Volume | 3BEE8 |
| 07 | Brightness | 3BF7C |
| 08 | Contrast | 3C010 |
| 09 | Saturation | 3C0A4 |
| 0A | Hue | 3C138 |

Adjustment dispatch table C52B0, drawing table C5580, graphic IDs C5428, original theme at SPI 277F54. Mute is a separate overlay 18 (A3FC90, CONTROL_MUTE_BMP). In A5E50 onward, event value 0 for 29, 2E or 61 can reach the flag-dependent mute path. A60A8–60BC sets mute and requests audio off, A6120–6134 clears it and requests audio on via desktop slot 628. This is context-dependent. Do not count 18 as a twelfth setting or infer that release always mutes. The exact hardware-to-application translation, first selection and hold behavior need capture. Log repeated taps both inside and outside the menu timeout and slight rotation after each, separately from the shared MODE button.

Owner confirms four physical controls to isolate. MODE, HOME and POWER refer to one button. The apparent MODE and POWER overlap in 0105R2 is therefore expected. NEXT also produced adc_low, which still rules out mapping it by that flag alone.

Original SPI SHA-256 0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498. Run tools/audio/audit_panel_edges.py with the original SPI path and stdin from a filtered RX export or an empty file. Offsets below are section-relative ARM code offsets.

* UART_COM U13CC and U1460 copy command and six payload bytes. KEY_IC K1238 uses command at byte zero and payload from byte one. K1938–1984 loads key_para/panel_key into E0A04868. Saved app_config at SPI 27800 + BD0 is zero. K125C–1288 reads that profile and selects table E0A03BC0 for profile zero via LR.
* RX 10 with payload byte 0 equal to 00 or 01 uses K1370–1380. RX 11 uses K1610–1620. Both index by payload byte 5. K1600 → K11B4 submits value 1 and K1840 → K11E4 submits value 0 through ioctl 1. Zero entries are suppressed. The down/up interpretation needs a physical capture.
* First sixteen words, hex indices 00–0F in order, are 223 22F 212 215 216 000 000 20C 20D 229 217 224 223 22B 000 000. Names cross-checked with MCU_STEERING_MUSIC.md include PREV 215, NEXT 216, volume up 20C, down 20D, answer 217 and mute 224. These are host actions. Do not infer knob push from mute, or assign the shared power button using the steering table. Other payload types take different branches.
* K1210 builds value 2. No direct branch to it found in KEY_IC, nor an absolute function pointer in its two inspected sections. Hold behavior in upper layers or the separate MCU remains unresolved. This backup contains the host driver.

## Next capture

Use the existing receive service and save monotonic milliseconds, command and all six payload bytes from checksum-valid 10/11. Preserve other key candidates separately including 1C. Do not filter for known indices at capture time. Correlate with input events including repeat value 2, ADC samples, GPIO transitions, and release to idle. Keep the decoder offline. Example synthetic input follows.

    100 10 00 00 00 00 00 04
    3100 11 00 00 00 00 00 04

Record idle first. For NEXT, PREV and knob push separately record three quick taps, then holds of 1 and 3 seconds with a clear release and two seconds idle between attempts. Record the shared MODE/HOME/POWER button once as a single group of three short taps. Defer long power hold until results are saved because it could shut down. Do not transmit key frames. Compare durations, repeated down edges, changed indices and separate event types. No RX means unresolved transport. Do not assign any physical action automatically.

### 0108 additional KEY_IC paths

Independent SPI read of `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` confirmed Codex `d9f86ac`. RX `0x10` jump table K1358 branches type 2 at K1360 to K1520. The low nibble of payload byte 5 indexes `0xE0A04340` through literal K1A04 and K1424. RX `0x11` K12B0–K12C0 uses the same nibble and table through K16C4. Index 0 is PREVIOUS `0x215`. Index 2 is NEXT `0x216`. Indices 1 and C are `0x224`. Type 5 RX `0x10` branches at K136C to K1608 and emits `0x22A`. RX `0x11` K12C4 accepts type 4 only, so type 5 has no release. Type 4 press K1530 and release K12C4 form an address from payload bytes 1 and 2, mask payload byte 5 with `0x7F`, and select IR tables. Do not conflate these with Linux type IDs 2–4. Factory dispatch does not establish physical origin.

0108 records bounded `panel-rx.log` evidence and keeps extra types off the action queue. Test Mapping now requires a saved mapping. Physical assignment stays open.
