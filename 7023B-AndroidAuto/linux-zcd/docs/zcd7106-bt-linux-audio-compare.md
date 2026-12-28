# Bluetooth music versus Linux tone on 0102

Offline comparison of the heard Bluetooth path and the Linux AUDIO path from the saved 0102 return. No card write, MCU transmit, GPIO write or gain change was made. Sustained Linux AUDIO tone FAIL stands. Do not repeat 0102.

## Heard Bluetooth path

Abe marked factory restore plus MCU `0x84` HEARD. The two restore-only stages were NOT HEARD.

Saved sequence:

1. CAR-KIT connected and music playing.
2. Protective mute wrote AuxDevice `0x3F 0x9F 0xBF 0xDF 0xFF`.
3. Factory restore wrote source `0x50` twice, centered speakers, bass `0x67`, treble `0x77`, volume byte `0x13`, then modifier `0x54`.
4. MCU `0x83` then `0x84` completed at 00:13:37 and 00:13:38 radio-log time.
5. Snapshots before that test show PCM closed, `DAC_DPC=0`, headphone switch Off, `OM_DACA=0x33048400`.
6. PE2 stayed observe-only, mux 7, data 0.

Factory software selects Bluetooth source `0x50` at `app_root` `A12390` through desktop slot `0x600`. That setter writes ioctl 4, then attempts ioctl 9 if the initial handle opened. Saved settings flag 0 turns `0x50` into `0x54`.

Bluetooth music was heard while the Allwinner DAC path was off. That is evidence that Bluetooth analog can reach the cabin without Linux PCM. It is not a voltage measurement.

## Linux AUDIO path

After Bluetooth cleanup the menu muted again, then:

1. Factory analog method 1 wrote `OM_DACA=0xCC068614`.
2. Headphone switch was turned On and volume 20 applied.
3. `plan-vol` wrote raw source `0x49` twice, speakers, tone and volume 20. The log has no `0x4D`.
4. MCU `0x84` completed at 00:14:44.
5. The player accepted 96,000 frames, recorded `drain=OK`, and first-running showed PCM ACTIVE with `OM_DACA=0xCCE48414`.
6. Abe later reported only a blip.

[Music message 0](MCU_STEERING_MUSIC.md) at `A65A0C` selects `0x49` through the same slot `0x600`, so factory media would also apply ioctl 9. With saved flag 0 that modifier is `0x4D`. Linux 0102 AUDIO skipped that factory modifier. 0100 had already written `0x4D` on the MOD9 route without MCU `0x84`, and both `0x49` and `0x4D` stayed silent. The missing modifier is therefore a real factory difference, and it is not by itself a proven cause of the 0102 blip.

## What the comparison supports

| Stage | Factory Bluetooth | 0102 Bluetooth heard | Factory media | 0102 Linux AUDIO |
|---|---|---|---|---|
| AuxDevice source | `0x50` then ioctl 9 `0x54` | same restore, acknowledged | `0x49` then ioctl 9 `0x4D` | raw `0x49` twice, no `0x4D` |
| SoC DAC / headphone | not required by the heard path | PCM closed, headphone Off | PLAY path uses the SoC codec | DAC RUNNING, headphone On |
| MCU mute/unmute | factory `0x83`/`0x84` sequences | heard in the `0x84` stage only | startup/restore requests exist | `0x84` completed, still only a blip |
| PE2 | factory software high at init | observe-only data 0 | same factory init | observe-only data 0 |
| UART PCM | unsupported by baud and captures | music heard with MCU status traffic only | same | no PCM frames |

Most likely explanation for Linux media silence: the speakers and MCU unmute path can work, as Bluetooth hearing showed, while the Allwinner headphone analog path is not sustaining into AuxDevice media input `0x49`. The blip is consistent with a path or unmute transient. Electrical levels were not measured. UART is treated as control and status only.

Public PT2313 and TM2313 datasheets match the same I2C slave and the `0x49` example. Nearby ZCD7106 dump pages list TM2313. This radio's chip mark is still unread. AuxDevice jump recount with ARM PC+8 matches desktop first-open ioctl 1 and source ioctl 4. See [remaining research](zcd7106-remaining-mcu-research.md).

A later approved diagnostic, if one is built, should keep volume 20, keep PE2 observe-only, and change one factory media difference at a time. Do not send `0x82`, `0x98`, `0x99`, `0x9A`, `0x9C`, `0x9E` or `0xB9` from this comparison. Do not send Abe to the car until a later write is approved.
