# Factory Bluetooth and MCU audio architecture

Offline review, 2026-12-27. No UART, I2C, MCU, Bluetooth, codec, amplifier or GPIO transmit. No SD or SPI write. MCU V129.49 firmware is unread. Chip marks are unread.

SPI backup `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Direct UART_COM V7.33 decoded SHA-256 `95586AFB4AF026E52C415D940B086B3B096E873F3080E809EFDAC7F8708F787E`. On-disk `uart_com.drv` under `output/mcu-re/uart_com/` is archived V5.17 `41130DFD8A4CB8B485D21608C72C8F3EC4175B392564C47366C11994988FA79B` and is not the primary reference.

## Owner observations kept separate

Abe completed 0100 and reports still no cabin sound. Abe also confirms CAR-KIT Bluetooth starts even when a defective SD image prevents Linux from booting. Bluetooth availability is not proof that Bluetooth audio reaches the speakers.

## Architecture verdict

The evidence supports a combination, not a single exclusive model.

| Model | Support | Contradiction or gap |
|---|---|---|
| A. Allwinner analog sound, MCU enables amplifier | Factory media uses Allwinner `AUDIO\PLAY` and AuxDevice `0x49`. Linux PCM reached RUNNING and drained while the cabin stayed silent. Factory `0x83`/`0x84` sit on the mute helper. | Electrical amplifier mapping is unread. Linux never sent `0x83`/`0x84`. |
| B. Allwinner digital audio into a separate Bluetooth/audio processor | UART2 460800 cannot carry 48 kHz stereo 16-bit PCM. Saved captures are short control frames. | No I2S or other digital audio link from Allwinner to the Bluetooth chip is identified. PD7-PD11 stay LCD pins. |
| C. Bluetooth has its own analog output; AuxDevice selects Bluetooth versus Allwinner | Factory Bluetooth switch-in selects AuxDevice source `0x50`. Media selects `0x49`. Public AC6925-class parts have a stereo DAC and AUX inputs. | This radio's Bluetooth chip mark is unread. `0x50` is a factory software source byte, not a measured analog net. |
| D. MCU controls shared amplifier mute or standby | Factory boot raises PE2, sends `0x82`, then mute `0x83`. Later ON requests select `0x84`. Shutdown requests mute. | MCU firmware and electrical effect are unread. Passive RX cannot prove mute. |
| E. MCU controls a separate routing IC | AuxDevice `0x44` is a live I2C slave with PT2313/TDA7313-class bytes. Factory source select is Allwinner I2C, not an MCU UART command in the recovered path. | No evidence that the MCU writes AuxDevice. |
| F. Combination | Factory software uses Allwinner codec and media playback, AuxDevice source select, CAR-KIT UART status, and MCU mute/enable candidates together. | Shared speaker wiring, PE2 load, A5 and chip identity remain unread. |

Working software model: Allwinner headphone analog into AuxDevice stereo input for media `0x49`; Bluetooth analog into another AuxDevice input selected by `0x50`; MCU UART for CAR-KIT status and candidate mute/enable; PE2 as a factory GPIO of unknown load. This is not an electrical schematic.

## Bluetooth hardware identity

Confirmed:

- Platform `ZCD7106-6925C-V2.0`, MCU string `V129.49`, Allwinner F1C-series.
- Factory Bluetooth name `CAR-KIT`. Company id `0x05D6` is JieLi.
- Linux HCI is absent. Factory Bluetooth uses `UART_COM` on UART2 at 460800.
- Abe observed CAR-KIT advertisement before Linux boot and with defective SD images.

Hypothesis only:

- `6925C` may name a JieLi AC6925C / BR21-class part. Public BR21 notes list AC6925C as QSOP24 with a stereo DAC. Public AC692X notes describe AUX analog input and a MUTE pin on speaker reference designs. Those notes do not identify this motherboard.
- MCU V129.49 and the Bluetooth processor may be the same chip or two chips. No photograph or marking from this radio confirms either.

Bluetooth advertisement without Linux does not prove that PE2 powers the Bluetooth processor. 0100 left PE2 at mux 7, data 0, while CAR-KIT can still advertise on factory or failed-SD boots.

## Factory Bluetooth audio path

Independent ARM dumps:

- `app_root` `0x12340` reads ioctl 9 mode through slot `0x6F4`, then slot `0x63C`. When that second value is 1, `0x12370` clears inhibit, `0x12380` requests audio ON, and `0x12390` selects source `0x50`.
- `app_root` `0x1249C` reads ioctl 8 through slot `0x67C`. Value 4 calls `0x12340`. Other values write Bluetooth-derived app state.
- `app_root` `0x1878` reads selector byte `+8`. Value 2 selects `0x49`. Any other value selects `0x50`. Both then request enable 1.
- `app_root` `0xB864` uses Bluetooth volume plane slot `0x6E4` when app state is at least 4, then enable 1 and AuxDevice volume. Lower state requests mute.
- Desktop `0x8408` accepts `0x41`, `0x42`, `0x43`, `0x49` and `0x50`, then AuxDevice ioctl 4.
- Desktop `0xD8FC` selects host `0x83` or `0x84`.
- The Bluetooth switch-in window does not open `b:\AUDIO\PLAY`. That string exists elsewhere for media. Factory `init` still loads `audio.drv` globally.

Factory Bluetooth cabin audio is therefore modeled as CAR-KIT plus AuxDevice `0x50` plus the mute helper. Whether the Allwinner codec must generate PCM for Bluetooth playback is not proven. The recovered Bluetooth switch-in path does not start Allwinner PLAY.

UART cannot carry ordinary stereo PCM: 48 kHz, 16-bit, stereo needs 1,536,000 bit/s. UART2 460800 8N1 carries about 368,640 payload bit/s. Saved 0100 `0x30` length 22 and `0x31` length 51 are metadata-sized.

## MCU traffic, 0095 through 0100

| Boot | Frames | Mix | First non-clock |
|---|---|---|---|
| 0095 | 33 | all `0x12` | none |
| 0096 | 4955 | mixed from the start | `0x13` |
| 0097 | 2339 | all `0x12` | none |
| 0098 | 2446 | mixed after AUDIO | `0x14` |
| 0099 | 972 | all `0x12` | none |
| 0100 | 2798 | mixed after AUDIO | `0x14` at 00:05:01 during FM |

0100 commands: `0x12` 1717, `0x13` 350, `0x14` 144, `0x15` 242, `0x30` 1, `0x31` 1, `0x33` 172, `0x34` 171. No host-direction frames. `0x15` payloads are not published. Mixed traffic is receive-only MCU or Bluetooth status. It does not identify amplifier enable. Clock-only boots still had cabin silence, so mixed traffic is not required for the Linux silence result.

V7.33 ioctl 2 compares `0x81`, `0x8D`, `0x95`, `0x9B`, `0x9F`, `0xAA`, `0xD0` and `0xD2`. It has no `0x83` or `0x84` special case. Receive `0x14` handler is `0x1608`. Historical V5.17 handler `0x082C` is not the V7.33 address. If stored Bluetooth state becomes at least 3 from a previous state below 3, V7.33 sends host `0x94`. That automatic send is factory driver behavior. Linux diagnostics do not transmit.

## AuxDevice 0x49 and 0x4D

`0x49 XOR 0x4D = 0x04`. Factory ioctl 9 with saved flag 0 ORs `0x44`, so `0x49` becomes `0x4D`. On the PT2313/TDA7313/TM2313 class map, `0x49` is stereo 2, +7.5 dB, loudness ON, and `0x4D` is the same input and gain with loudness OFF. Bit 2 is the class loudness bit. The chip mark is unread, so loudness is not exclusive until the part is identified. 0100 wrote `0x49` on ordinary routes and `0x4D` on MOD9. Both were silent. 231 AuxDevice acknowledgements, 0 NACK. After each route the helper restored `0x49` and centered speakers before the next plan. No later overwrite occurred before RUNNING.

Balance and fade plans matched factory prefixes `0x80`/`0xC0`/`0xA0`/`0xE0` and 0100 logs:

- BAL0 `80 C0 BF FF`
- BAL30 `9F DF A0 E0`
- FAD0 `9F C0 BF E0`
- FAD30 `80 DF A0 FF`

## Offline repair package

Installed 0100 remains on the card and was not rewritten. Offline repair archive `output/0100-route-repair`: initramfs `699C839521FECC46447306A6E52A5D0724A43197DB599799B25CA7D8E86E5E37` (5034704 bytes), boot script `83D66E5536368A00D002C10FB7E303FC5F711178CF2AE1900A654D1ED410B59A` (19434 bytes), menu `E7FEBEF806A629C023FCBA688F993426FECB9D03AFD3D41249810F4093841666`. `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. `RUN_0100_OFFLINE_OK`.

## What remains unread

Chip marks, PE2 load, A5, amplifier standby and mute pins, whether Bluetooth DAC feeds AuxDevice, MCU firmware, factory host TX during working speaker playback, and electrical effect of `0x83`/`0x84`.

## 0100 Bluetooth mute finding

0100 Bluetooth started after FM shutdown acknowledged master mute and all four speaker mutes. No later Aux acknowledgement or `plan-bt` appears. Source `0x50` was never written. That screen was not a valid Bluetooth audio-routing test. Factory reverse GPIO PE11 gates the recovered Bluetooth switch-in. PE11 is not PE2. See `zcd7106-0101-bt-isolation.md`.
