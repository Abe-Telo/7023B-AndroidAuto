# 7023B audio and MCU audit, 2026-12-26

**The current tone is a poor test of whether the MCU holds the amplifier muted.** The codec settings alone predict a very small input to the external processor. Cabin silence cannot distinguish attenuation, an unselected route, a muted amplifier or a combination. No MCU effect on the cabin has been measured.

## Signal level

The saved 0084 FAT tone and the 0093 and rebuilt 0096 initramfs tones have SHA-256 7beb68e4386a7d49ad73d9a73970fcf0450eea6745c87a339025992a97a68613. Both channels peak at 4000 of 32768, or −18.27 dBFS, for a one-second stereo PCM file. Checked the actual gzip archives, including rebuilt 0096 cce677665ec653d8cd1cfa1b38aea53f086345a35802ce28435a6c5f69f9512d.

The local Linux suniv driver in sound/soc/sunxi/sun4i-codec.c declares an inverted DAC control with 1.16 dB steps and a headphone control with 1 dB steps. For a powered direct DAC route, the nominal relative levels are −1.16 times DAC_DPC[17:12] and HPVOL minus 63 dB. HPVOL zero means mute. The reference is the same signal path with both controls at maximum and full-scale PCM. This is a model, with no measured voltage, external processor gain, speaker level or acoustic threshold.

| Evidence | DAC_DPC | OM_DACA | DAC dB | HP dB | Combined dB | Tone peak relative to full-scale path |
|---|---|---|---:|---:|---:|---:|
| 0074 powered snapshot | 80000000 | CCE0803A | 0 | −5 | −5 | Different WAV and routing |
| 0084 second tone, during playback | 8002B000 | CC068614 | −49.88 | −43 | −92.88 | −111.15 dB |
| 0093 after playback | 80021000 | CCE6861E | −38.28 | −33 | −71.28 | −89.55 dB if held during playback |
| 0096 default, predicted only | UI 20 | UI 20 | −49.88 | −43 | −92.88 | −111.15 dB |

0093 logged both controls at 30 before each play. The final eleven AuxDevice ACKs before each player start match the factory-init plan including source 0x49 and volume byte 0x09. Thus the 0092 failure to release AuxDevice mute cannot simply be assumed for 0093. 0096 uses the same UI number for both controls and AuxDevice. Relative to 0093 the two codec controls alone predict another 21.60 dB of loss. The 0074 counterexample prevents a single-cause conclusion. Do not raise volume, replay old tests or change gain based on these figures.

Factory audio.drv decoded section 0, ARM offsets:

- 0x6C14 selects interface 1 at 0x6D04. 0x6D10–24 enables the DAC and clears the six digital attenuation bits. At the same HPVOL this startup field differs from Linux UI 20 by 49.88 dB. Later changes remain possible.
- 0x814–834 separates a special selector 0xFF, leading to 0x7D30, from ordinary selector 1. The latter uses a table or conversion, then 0x7A28 → 0x7AF0 ramps the low six bits at codec +0x20. There is no basis here for mirroring an AuxDevice UI value into both mixer controls.
- Keep controls logically separate in future software. Before any gain change, recover the steady-state factory settings and verify how much attenuation each stage contributes. No higher-level test or MCU transmit is proposed.

## MCU gate and volume are distinct

All offsets below are in the decoded section 0 of the indicated file. In desktop.mod, slot 0x628 points to 0xD8FC. In app_root, 73 verified constant-argument calls pass 0 (43 sites) or 1 (30 sites). These are static call sites, not runtime frequencies. The 0xFAD0 call follows a branch over a literal pool. The resolver checks the desktop base 0xE1F00000.

- Request 0 selects host command 0x83. Request 1 consults record 10 from 0xC7DC. When present, byte 0 or 1 is selected by 0x8C7C. A zero selected volume also selects 0x83. An independent inhibit flag at 0xB5E0 equal to 1 selects 0x83. Otherwise the helper selects 0x84. Both command paths pass zero payload to 0xD00C.
- The getter at 0xD984 tests whether the cached request equals 1. This cache is written before checking volume and inhibit. 0xD97C discards the send result. Neither the cache nor the return code confirms an unmuted output.
- At 0x13B8–13FC desktop saves the previous request, requests 0 around ioctl 11, waits 30 ticks and conditionally requests 1. The inhibit setter at slot 0x64C is immediately followed by 0x628 at 12 app sites, four pairs (1,0) and eight (0,1).
- Actual volume goes through slot 0x604 → 0x84A0, clamps to 39, invokes AuxDevice ioctl 5, then stores the selected volume on success. The getter is slot 0x5E4. AuxDevice.drv ioctl 5 → 0x18C → 0x20 → 0xA28 indexes the volume table. **Ioctl 9 is a source modifier**, via 0x22C → 0x60 → 0xE04 → 0xA00. It ORs the source with 0x44 or 0x40 according to the pointed byte. This corrects the older diagnostic log label describing ioctl 9 as volume. Slot 0x600 uses ioctl 4 then applies the modifier. The separate first-open path uses ioctl 1.

## Bluetooth and the alternate volume

UART_COM receive 0x14 supplies source and mode through ioctls 8 and 9. The app at 0x1249C reads source and updates state 0xC9F50. For source 4, 0x12340 reads mode. This table describes that evaluation only. Other code also calls 0x12340 directly.

| Source | Mode | Resulting app state |
|---|---|---|
| 0–2 | any | 0 |
| 3 | any | 2 |
| 5 | any | 3 |
| 4 | 3 or 6 | 5 |
| 4 | 4 | 6 |
| 4 | 2 | Preserve prior state above 4. Otherwise slot 0x6F8 (ioctl 10) retries on −1 up to three attempts. Final success gives 7, failure gives 4. |
| 4 | other | 2 |
| other byte | any | Previous state |

At 0xB864–B8D4, state at least 4 selects alternate volume via slot 0x6E4 and requests 1 via 0x628. Below 4 it selects ordinary volume and requests 0. It then gets and reapplies the selected volume. This establishes a software relationship between Bluetooth state and mute decisions. It does not identify call vs media modes or prove this branch ran on 0095. That capture contains only clock reports.

## Reproduce offline

Run from linux-zcd with Python 3 and read-only paths to the local extracted firmware tree and the original Linux output directory.

    python3 tools/audio/audit_factory_audio.py EXTRACTED OUTPUT
    python3 tools/audio/test_factory_audio.py

The audit checks four local binary hashes, verifies the export table and compares 136 synthetic combinations against a narrow interpreter of the factory gate instructions. All helper calls are intercepted. No device access, firmware execution, serial operations, file writes or raw firmware output are required. The interpreter assumes stable selector state and models only the decision before the send helper. Case counts are test coverage, never estimates of real-world behavior.

## Independent verification notes

The decoded `AuxDevice.drv.sec0.dec` does not contain the volume table. The packed table is in `AuxDevice.drv` at file offset `0xB30` and matches UI 20 → `0x13` and UI 30 → `0x09`. The 0074 during-tone dump has `DAC_DPC=0x00000000`. The later after-tone dump has `DAC_DPC=0x80000000` and `OM_DACA=0xCCE0803A`. The −5 dB model applies to that later powered snapshot, with a different WAV and routing. The 0093 `REGISTER after-factory` snapshot is after playback. Mixer values were 30 before each play. Steady-state factory DAC and headphone settings after later volume changes remain unresolved.

## Separate digital control and ordinary playback control

Desktop 0xD624 opens the AUDIO PLAY path named at 0xD834 and calls ioctl 0x19 at 0xD670–D680 with r2 set to the requested value and r3 zero. In audio.drv at 0x2028–2C these become r4 and r0. The 0x2088 case branches to 0x2344. Values 31 and above return cached state on this path. Lower values with r3 unequal to 2 select 1 at 0x23B4 and call 0x11C4. The interface callback at +0x60 takes that selector into the volume logic described above. The distinct ioctl 0x3C case at 0x20A8–B8 supplies selector 0xFF. The two immediate r1=60 sites found in desktop at 0x12FA0 and 0x1301C are arithmetic. This search cannot rule out computed ioctl calls or clients in other modules.

This distinction matters because the Linux helper currently treats an ordinary volume change as a simultaneous adjustment of three separate stages. The external chip model and steady-state factory gain remain unresolved. Neither writing a factory startup field nor testing an MCU command in isolation would verify the whole path.
