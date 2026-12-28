# 0101 Bluetooth, MCU and amplifier isolation

Offline preparation, 2026-12-27. No SD write. No UART, I2C, MCU, Bluetooth, codec, amplifier or GPIO transmit. PE2 and A5 stay undriven. Gain stays at volume 20. Do not repeat 0100.

## Independent verdict on Codex `dade0a7`

Codex `dade0a7` on `codex/bt-handoff` is accepted. Base `26d814fb552043a173b07e7f0631de6ce4a77c1d` matches GitHub main at the start of this review.

Independently dumped ARM and configuration:

- `app_root` `0x12340` reads ioctl 9 through slot `0x6F4`, then slot `0x63C`. Compare to 1 at `0x12364`. Unequal skips to `0x1239C`.
- Equal path: `0x12370` slot `0x64C` argument 0, `0x12380` slot `0x628` argument 1, `0x12390` slot `0x600` argument `0x50`.
- Desktop `0x63C` is `0x2C70`. `0x644` is `0x2B98`. Strings `reverse_det` and `key_ic_para`.
- SPI `key_ic_para/reverse_det` is GPIO port 5, pin 11, mux 0. That is PE11, not PE2.
- `0x2C70` reads the stored handle and calls SVC `0x1008`. Returned zero maps to software result 1. Nonzero maps to 0. A missing handle returns −1.

Codex `audit_bt_reverse.py` passed on the SPI backup and the copied 0100 logs. Independent `audit_0101_independent.py` also passed.

## 0100 Bluetooth was not a routing test

Copied `menu.log` SHA-256 `3EC79C7E0210A47BADA7F42EB893D160012753ECB605FAD224D800619D09A33F`.

FM shutdown immediately before Bluetooth:

- line 3899 `plan-mute`
- lines 3906–3910 acknowledged `0x3F`, `0x9F`, `0xBF`, `0xDF`, `0xFF`
- line 3911 `plan-mute` rc=0
- line 5254 `STEP OK fm`
- line 5337 `MENU BLUETOOTH START`
- line 6271 play, 6709 pause, 7052 disconnect

After Bluetooth starts there is no later AuxDevice acknowledgement, no `plan-bt`, and no `zcd-aux` invocation. The whole log has no `cmd 0x50` write. Line 7397 only prints the factory sentence that Bluetooth uses source `0x50`.

`restore mute` on this diagnostic is another `plan-mute`, not a speaker restore. Between the FM mute acknowledgements and Bluetooth start, no other AuxDevice write appears. AUDIO `audio-commands.log` ends at the last AUDIO shutdown, before FM.

The 0100 Bluetooth screen is a listen-only UART observer. It does not configure Bluetooth audio output. Abe's silence on that screen is not a Bluetooth hardware verdict. Factory Bluetooth and factory speakers still work.

## PE11 reverse detection

Factory configuration names PE11 as `reverse_det`. That is software mapping, not a voltage measurement.

GPIO read 0 maps to software 1. Software 1 is required before factory Bluetooth switch-in clears inhibit, requests ON, and selects `0x50`. If PE11 is idle-low when reverse is inactive, that mapping would allow Bluetooth. Electrical polarity is unmeasured.

Other `0x63C` callers:

- `0x3D70` compares the result to 1.
- `0x94E0` and `0x9520` are the reverse UI path, with delay `0x5A`.

Dumped FM `0x309BC` selects `0x42` without `0x63C`. Dumped media `0x30B90` selects `0x49` without `0x63C`. Reverse state can inhibit the recovered Bluetooth switch-in. It is not shown as the FM or media source selector.

0100 never executed factory `0x12340`. A missing Linux reverse state did not cause the 0100 Bluetooth silence. The processor was already fully muted, and source `0x50` was never written.

Do not confuse PE11 with PE2.

## Factory Bluetooth route and `plan-bt`

Factory Bluetooth switch-in writes source `0x50` through desktop slot `0x600` after reverse software 1. Slot `0x600` is desktop `0x8408`. That setter writes ioctl 4, then always reads record 10 byte 4 and applies ioctl 9. Both saved settings copies store flag 0, so factory Bluetooth writes raw `0x50` and then `0x54`. The earlier snippet-only reading that ioctl 9 was unproven after `0x50` is superseded by the setter itself. See `zcd7106-0101-bt-speaker.md`.

`plan-bt --vol 20` dry-run is:

`50 50 80 C0 A0 E0 67 77 13 67 77`

That is first-open-style factory init with source `0x50`, centered speakers, default tone, and ordinary volume 20 (`0x13`). It is not the factory Bluetooth switch-in snippet. It does not send MCU `0x84`, does not drive PE2, and does not apply `bt_volume=25`. The UART command that applies Bluetooth volume is unrecovered. `plan-bt` is not a complete live implementation.

A restored Bluetooth processor route could carry Bluetooth analog without Allwinner PCM if the Bluetooth chip has its own DAC and AuxDevice selects that input. That remains a hypothesis until the chip mark and analog nets are identified. UART2 460800 cannot carry stereo PCM.

## Independent Bluetooth processor

Confirmed: platform `ZCD7106-6925C-V2.0`, factory name `CAR-KIT`, company id `0x05D6` JieLi, factory Bluetooth through `UART_COM` on UART2 460800, Linux HCI absent. Abe observed CAR-KIT even when a defective SD image prevented Linux boot.

Hypothesis only: `6925C` may name a JieLi AC6925C-class part. Public AC6925C notes describe Bluetooth, a stereo DAC, IIS, UART and independent power management. This radio's chip mark is unread. No preserved firmware string identifies AC6925C. Do not treat the public datasheet as installed-part proof.

Bluetooth advertisement without Linux weakens the claim that PE2 exclusively powers Bluetooth. PE2 can still be an amplifier prerequisite.

## 0100 MCU capture

`mcu-svc-rx.bin` SHA-256 `38A9BAB94A202090C2D01C92FD6A03D0D56D05C5A4A10959F6461D5F95E084D2`. 2798 frames: `0x12` 1717, `0x13` 350, `0x14` 144, `0x15` 242, `0x30` 1, `0x31` 1, `0x33` 172, `0x34` 171.

`0x14` pairs: `03 05` 24, `04 02` 20, `04 03` 20, `04 04` 40, `05 05` 40. Numeric names stay unassigned.

Window correlation, radio clock 1970-01-01:

- FM: first `04 02` 00:05:01, first `04 04` 00:05:16, first `03 05` 00:05:45
- search: `05 05` from 00:06:51
- connect: no `0x14` and no `0x15`
- play: first `04 03` 00:07:30, plus one `03 05`
- pause: `04 03` then `04 04`
- disconnect: `03 05` then `05 05`

V7.33 receive `0x15` handler is `0x16C4`, not the historical V5.17 `0x089C`. Length must equal `payload[0]+2`. All 242 reports have length 14 and first byte `0x0C`, so 11 counted bytes are copied into the ioctl 10 buffer. Last payload byte is `00` 231 times and `01` 11 times. Ten `01` reports fall in FM 00:05:01–00:05:19. One falls at 00:07:30 during play. Payload bodies are unpublished. 0100 logs still contain the unredacted bodies and must not be published.

## MCU `0x84` and PE2

Factory mute is `0x83` `55 AA 01 83 00 7C`. Factory unmute is `0x84` `55 AA 01 84 00 7B`. Desktop `0xD8FC` selects those bytes. Bluetooth switch-in requests ON through `0x628` after reverse software 1. V7.33 ioctl 2 has no `0x83`/`0x84` special case and does not wait for ACK on the generic path.

`0x84` is not qualified for a controlled test. MCU firmware is unread. No factory working-speaker host-TX capture exists. Electrical effect is unknown. Transmit stays gated.

PE2 remains a factory GPIO of unknown load. Linux 0100 left it mux 7 data 0. A restored AuxDevice Bluetooth route still may need amplifier enable. PE2, MCU mute, A5 and AuxDevice stay separate until measured.

## 0101 diagnostic

Existing menu Bluetooth path, not a new WAV route:

- longer search/connect/play/pause/disconnect windows
- PE11 observe-only
- last Aux acknowledgements versus intended mute
- dry-run `plan-bt` at volume 20, live restore gated
- MCU `0x84` and PE2 stages disabled
- HEARD / NOT HEARD / REPEAT / SKIP after the Bluetooth listen; graphical SKIP ends the stage; text fallback also lists STOP
- PLAY on the phone is not treated as cabin proof
- MCU `0x15` and `0x19` logs redact payload bodies
- optional branding file defaults to generic, with Toyota as a selectable label only

Live Aux restore, `0x50` write, `0x84` and PE2 stay inactive until separately verified and approved.

## Branding

Factory `app_config` `logo_cnt=1`, `logo_type=0`, `PowerOffLogo=0`. `logo_type` 0 is ordinary logo, 1 is animation. No Toyota string is present in the SPI backup. Optional Linux branding stays independent of amplifier testing. Factory SPI is not written.

## Offline package

`run-0101-offline.sh` passed. Initramfs `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` (5038628 bytes). Boot script `990CBED76BE9E6BD96977BAED9DFED7AC36EAB5089DDBD8BA7A72F1CEE31F05B` (19434 bytes). Boot command `E65E0B8B1FA482C1694F6BB4328DBFE94CC220A84594A17757891127236173EF` (19362 bytes). Menu `F0EC86AD6BA9D84A21AC61A0B59125999CDCBD5BF277C7690C71B5F1F8926571`. Init `0150CC6C018A5BCA9A76267796946164291C22DF2B5EBED793166945BFFE3187`. `PREDEPLOY_0101_OK`. `PACKAGED_RUNTIME_OK`. `RUN_0101_OFFLINE_OK`. SPI hashes unchanged. The card is not written. Do not send Abe to repeat 0100.
