# 0107 factory PLAY cache, Linux gain model, and HPCOM routing

Independent review of Codex `07b5a89`. Saved files only. No UART, I2C, SPI device, SD card, MCU, amplifier, codec write, AuxDevice write, PE2 or A5 command was sent from this computer.

Three evidence classes stay separate:

1. Factory ARM replay uses extracted `audio.drv` instruction ranges, simulated memory and stubbed dependencies. It does not establish live factory register values.
2. Linux readback is the saved 0105R2 codec sample set.
3. Speaker confirmation requires a later cabin hearing result. PCM completion is not cabin sound.

## Factory PLAY cache

Extracted `audio.drv` SHA-256 `FF0D51A5B9891EDA0D31A908F86C4C947D432F130EA4543BE6DB620A75602550`.

Confirmed static path:

- `0x108` stores PLAY volume 15.
- `0x114` calls `0xA7C`. `0xAE4` calls `0x774`. `0x7D4` calls analog init `0x68C0`.
- `0x68FC` calls `0x8BA0`. Failure at `0x6900` returns through `0x6924`.
- Success writes HPVOL 59 at `0x69F4`–`0x69FC`. The init flag store is `0x6A04`; the `mov r0,#1` is `0x6A00`.
- `0x174` calls `0x2B90`. `0x2BD4` opens interface 1 through `0xC40`.
- Setup reaches `0x6C0C`. `0x6D20` clears the DAC digital attenuation field.
- `0x2CF8`–`0x2D08` reads hardware volume through getter `0x1294` and replaces the cached PLAY level.
- Interface 1 getter loads slot `+0x64`. That slot reaches `0x8C8`, which calls `0x795C` and reads the low 6 HPVOL bits.
- Inverse mapping `0x694` calls `0x59C`. HPVOL 59 becomes PLAY 30.
- Normal PLAY at `0x4334` and `0x4680` loads the cache and calls setter `0x11C4`.
- Interface 1 setter loads slot `+0x60`. That slot reaches `0x814`, then `0x608` and `0x7A28`. PLAY 30 maps back to HPVOL 59.

Alternative paths:

- PLAY ioctl 25 compares at `0x34B4` and calls `0x11C4` at `0x38EC`.
- Setter `0x2344` compares the request with 31 at `0x234C`.
- Custom control compares exist at `0x214C` (110), `0x2160` (112) and `0x219C` (117).
- Analog method 1 clears HPCOM and COMPTEN at `0x695C` and `0x6968`. Method 0 sets those fields at `0x6974`.
- Start `0x6F5C`–`0x6F64` skips the HPVOL 59 write when the init flag is already set.

Default mapping for a positive request is `2 * min(request, 30) - 1`. PLAY 0 maps to 0, 15 to 29, 20 to 39, 30 to 59 and 57 to 59.

## ARM replay

Codex replay starts at the analog method decision and stubs delay, logging, lock helpers and `0x8C60`. `0x8C60` is not a no-op in the extracted driver. The stub can omit FIFO and setup writes. The replay therefore does not prove live factory `OM_DACA` or `DAC_DPC`.

Independent qemu replay reproduced:

- method 1: cached PLAY 30, `DAC_DPC=0x80000000`, `OM_DACA=0xCC06863B`
- method 0 with initial COMPTEN: cached PLAY 30, `DAC_DPC=0x80000000`, `OM_DACA=0xCCE6863B`
- all 61 PLAY requests 0 through 60 for both methods

The Codex claims that forcing HPVOL 20 after initialization is restored to 59 on playback start, that a later PLAY 20 writes HPVOL 39, and that PLAY 57 writes HPVOL 59, match the recovered mapping. They remain simulation results.

## Nominal gain model

Linux suniv TLV definitions:

- `suniv_codec_dvol_scale, -7308, 116, 0`, DAC invert 1
- `suniv_codec_hp_vol_scale, -6300, 100, 1`, HPVOL invert 0

Current Linux production model: DAC mixer 20, raw DVOL 43, headphone 20. Nominal digital −49.88 dB, analog −43.00 dB, combined −92.88 dB.

Factory default ARM replay model: DAC mixer equivalent 63, raw DVOL 0, headphone 59. Nominal digital 0.00 dB, analog −4.00 dB, combined −4.00 dB.

Difference 88.88 dB. This is a nominal TLV model. It is not a measured cabin sound level.

## 0105R2 Linux readback

Saved log SHA-256 `CD6D9E7623F645C390A024E996544C63ABC9B6FA7411227FB090DC9856AE0109`.

- Every preparation readback `OM_DACA=0xCC068614`
- Seven direct playback samples `OM_DACA=0xCCE48414`
- One mixer playback sample `OM_DACA=0xFFE28214`
- All eight `DAC_DPC=0x8002B000`

## HPCOM routing

Saved 12 MHz DTB SHA-256 `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC` routes Headphone to HP, Headphone to HPCOM, Speaker to HP and MIC to Mic. That description is inherited from the LCTech board file. It is not a photographed ZCD7106-6925C-V2.0 schematic.

Linux suniv DAPM enables HPCOM at value 3 and COMPTEN. Factory method 1 clears those fields.

A disposable offline comparison removed only the Headphone/HPCOM pair. Decoded device-tree text changed in that one `audio-routing` property. The production DTB was left unchanged. Transient compare DTB `5aaeed8200ade34210a2f588972a985dce7f41021215e30511a8da69aaa8b8af`. Codex's exact `'"Headphone", "HPCOM", '` replace is brittle because this `dtc` can emit NUL-separated routing strings.

The factory-method routing variant stays an offline comparison. It is not combined with diagnostic gain changes, and it is not installed.

## Diagnostic

Settings, Diagnostics, Linux Audio, Factory Gain Comparison runs stages A–F. Production DAC mixer and headphone holds stay at 20. Diagnostic digital steps are raw DVOL `40 36 32 28 24 20 16 12 8 4 0` with HPVOL held at 20. Diagnostic analog steps are HPVOL `22 24 28 32 36 39 43 47 51 55 59` with DVOL held at 43. Raised digital and analog gain are never combined. Every step restores DVOL 43 and HPVOL 20. BLIP ONLY stays separate from HEARD.

Do not install 0107 until Abe approves that write. Do not send Abe to the car.
