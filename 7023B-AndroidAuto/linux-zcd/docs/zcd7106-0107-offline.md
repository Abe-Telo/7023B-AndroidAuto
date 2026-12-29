# ZCD7106 0107 offline package

| Item | Value |
|---|---|
| Build | `ZCD7106-20261228-0107` |
| Location | `f1c200s-linux-zcd/output/0107` |
| Initramfs `zcd-0103.cpio.gz` | `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes) |
| Boot script `f1c-boot-0103.scr` | `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC` (19295 bytes) |
| Boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes) |
| Packaged player `zcd-play` | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes) |
| Packaged UI `zcd-highlander` | `E4B8B86E1E37AB067D65FE010276D1B54C427BD02E0E4BF8E12B3760B7A8FFCD` (797820 bytes) |
| Packaged panel service `zcd-panel-svc` | `326C417A8D47048FE52D05ED24CE42FBB5F15BE372F95F93FBA51A4EEDDC27EC` (673728 bytes) |
| Packaged init | `808C87ED02187581F7F7AABB88EE37A3C6DB9F6D1EED74BDA146945170F5682D` |
| Packaged touch cal | `invert_x 1`, SHA-256 `0F9E249708C94D82D06DF13005BF7095DFB7624350A3662D2F357B88999746E0` |
| Preserved 0106 initramfs | `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` (5225051 bytes) |
| Superseded 0107 initramfs | `DD9BBD2A43FB012512F90B171A369116019E6D22D4592C6428C1EDDCC6CEB716` (5555150 bytes) |
| Superseded 0107 boot script | `A90D1FDB5E8E619244C4C7061E8F92D055C5EE5BFCCCEE51FEE14FD9D24831F9` (19295 bytes) |

The SD card was not accessed or written. Last recorded card boot magic remains `eGON.BT0` from the 0106 return. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No UART, I2C, SPI, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer.

## Codex verdicts

`53e2d09` on `codex/gain-panel-home` is confirmed for the profile-zero table, payload byte 5 index, and six-byte `0x10`/`0x11` payloads. Payload byte 0 is table type. Type 1 uses a different KEY_IC table at `0xE0A03940`.

`3cb115c` is confirmed for SelMuteflag, the eleven SEL settings, EQ skip of bass and treble, and mute as a separate context-dependent overlay.

`d43368c` is partially confirmed. `0x10` is press and `0x11` is release. Hold time is press to release. Flag duration is not hold time. The earlier observe-only limit is replaced by production handlers that still do not transmit factory action codes.

`6363e49` is partially confirmed and was not integrated as-is. Verified Highlander pieces already in 0107 stay. Panel and headlight work was rewritten against the SPI backup.

`07b5a89` is substantially confirmed for the factory PLAY cache path, the default PLAY-to-HPVOL mapping, the 0105R2 Linux readbacks, the suniv TLV model and the HPCOM routing comparison. The ARM replay is simulated memory, not a live factory register measurement. Codex `0x6A04` wording is slightly imprecise: the init-flag store is `0x6A04`, and the `mov r0,#1` is `0x6A00`. Replay stubs `0x8C60`, which is not a no-op. The 88.88 dB figure is a nominal TLV difference, not cabin SPL. See `0107-factory-play-cache.md`.

## What 0107 now does

A persistent `zcd-panel-svc` reads MCU event logs, Linux input, read-only LRADC and observe-only `PE_DAT`. Host and fixture modes never open UART, I2C, SPI or the SD card. Factory action codes such as `0x223` are not UART commands and are not transmitted.

Type 0 uses the profile-zero table. Type 1 uses `0xE0A03940` and does not inherit profile-zero production roles. Factory candidates apply only to type 0 PREVIOUS `0x03`/`0x215`, NEXT `0x04`/`0x216`, volume up `0x07`/`0x20C` and volume down `0x08`/`0x20D`. Knob push is never defaulted to index `0x0B`. MODE/HOME/POWER stays unbound until learned. The optional remote mapping stays separate. The vehicle has no built-in steering-wheel buttons.

Short NEXT and PREVIOUS act on release. An 800 ms hold fires once and does not also fire the short action. Hold repeat or rewind is not enabled because factory hold behavior is unverified. Knob rotate still changes AuxDevice volume in the 0-39 range. Optional factory knob mode cycles SEL. Settings, Controls, Button Mapping learns three stable unique presses and saves MCU command, type, index, factory action, Linux input, GPIO, ADC, idle baseline, duration and repeats. Mappings persist in `panel.map` without a rebuild.

The factory headlight classifier is 0-35 ON, 36-45 OFF, 46-57 ON and 58-63 OFF. The service requires eight matching samples. Automatic day/night stays off until the eight-stage calibration succeeds and automatic mode is enabled. Calibration rejects knob or button samples that classify as headlight ON. High-beam is not shown. Night mode can draw a headlights icon only after calibration or in the offline fixture. Day and night brightness preferences stay independent. Backlight is written only when exactly one provider exists.

Settings, Diagnostics, Front Panel and Headlights is included. Settings, Diagnostics, Linux Audio, Factory Gain Comparison is included. Production codec gain stays at DAC mixer 20 and headphone 20. Diagnostic gain exists only inside that comparison and is restored after every step. The diagnostic runner keeps STOP, BACK, SKIP and FINISH. PE2 stays undriven. PE11 stays input-only.

Saved 0103R2, 0104, 0105R2 and 0106 logs still contain no MCU `0x10` or `0x11` events. 0104 `v_lights` recorded LRADC 39 then 32 then 39. 0103R2 knob events also recorded ADC 32. Those readings are not confirmed headlights. Linux cabin audio remains unconfirmed. See `FEATURE_STATUS_0107.md`.

## Offline results

`INDEPENDENT_PLAY_CACHE_AUDIT_OK`. `GAIN_CACHE_REPLAY_OK`. `HPCOM_ROUTE_DIFF_OK`. `FGAIN_TONE_OK`. `PANEL_TESTS_OK`. `PANEL_UI_TESTS passed=27 failed=0`. `UI_TESTS passed=84 failed=0`. `UI_0107_TESTS passed=75 failed=0`. `VERIFY_0107_PANEL_OK`. `SEL_MUTE_OK`. `PACKAGE_TESTS passed=423 failed=0`. `PREDEPLOY_0103_OK`. Unpacked 12974679 bytes, cpio 12992000 bytes, gzip 5576868 bytes, available RAM 26696 kB.

Host feature tests intercept hardware and do not prove a live UART, I2C or GPIO event. Factory replay, Linux readback and speaker confirmation remain separate. Do not install this package until Abe approves that write. Do not repeat 0105R2 or the unchanged 0106 AUDIO test.
