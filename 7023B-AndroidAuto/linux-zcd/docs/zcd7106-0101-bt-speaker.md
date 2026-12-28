# 0101 Bluetooth speaker-routing diagnostic

Offline preparation, 2026-12-27. No SD write. No UART, I2C, MCU, Bluetooth, codec, amplifier or GPIO transmit. PE2, PE11 and A5 stay undriven. Gain stays at volume 20. Do not deploy 0101. Do not repeat 0100.

The previous observer-only 0101 package is preserved:

- initramfs `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` (5038628 bytes)
- boot script `990CBED76BE9E6BD96977BAED9DFED7AC36EAB5089DDBD8BA7A72F1CEE31F05B` (19434 bytes)
- menu `F0EC86AD6BA9D84A21AC61A0B59125999CDCBD5BF277C7690C71B5F1F8926571`

That observer package dry-ran `plan-bt` and never restored speakers or selected a live Bluetooth source.

## Factory Bluetooth-to-speaker sequence

Independently dumped from this radio's SPI backup.

Bluetooth switch-in at `app_root` `0x12340`:

1. Slot `0x6F4` reads the current ioctl 9 byte.
2. Slot `0x63C` reads reverse software state from `key_ic_para` / `reverse_det` / PE11.
3. Software result 1 is required. Unequal skips the switch-in.
4. Slot `0x64C` clears inhibit.
5. Slot `0x628` requests ON. Desktop `0xD8FC` selects `0x84` when inhibit is clear and the selected level is nonzero.
6. Slot `0x600` selects source `0x50`.

Desktop slot `0x600` is `0x8408`. It accepts `0x41`, `0x42`, `0x43`, `0x49` and `0x50`, writes ioctl 4, caches the source at `0x8264`, reads record 10 byte 4 at `0x831C`, and always applies ioctl 9 at `0x83AC`. AuxDevice ioctl 4 follows `0x184` -> `0x10` -> `0xA00` and writes the source once. AuxDevice `0xE04` ORs `0x44` when that flag is 0 and `0x40` when it is nonzero. Both saved settings copies store flag 0. Factory Bluetooth therefore writes raw `0x50` and then `0x54`. The live runtime flag remains unconfirmed.

The separate first-open routine `0xF20` is ioctl 1 / wrapper `0x0`, not ordinary Bluetooth source switching. If state byte `+2` is zero, `0xF20` writes the source twice. If that byte is nonzero, it writes the source once. Then `0xF60` restores speakers through `0xD4C`, `0xF6C` restores tone through `0xB84`, `0xF78` restores master volume through `0xA28`, and `0xF88` returns through tone `0xB84`. `MInit` clears state `+1` only. The recovered file loaders can copy a saved `+2` byte, but this SPI image has no `aux_para` file and no direct caller of those loaders. First-open on this image is therefore expected to see `+2 == 0` and write the source twice, unless a later USER file is created and loaded by a still-unrecovered path. Ordinary Bluetooth playback uses `0x8408` and therefore one source write plus the modifier. Desktop `0x8330` is a different setter that uses ioctl 1.

`0x54` is tested first because factory source switching always applies ioctl 9 and both saved flags are zero. Raw `0x50` is the one-variable follow-up only after an explicit NOT HEARD.

`0x50` is the factory Bluetooth input selector in this firmware. Media uses `0x49`. Whether `0x50` carries media, a phone call, or both is not proven from the source byte alone. Factory volume path `0xB864` uses alternate volume when app state is at least 4. Record 10 stores ordinary level 18 and alternate level 23. Factory `bt_volume=25` is present in `app_config`. The diagnostic stays at conservative volume 20.

Alternative `app_root` `0x1878` selects `0x49` or `0x50` and then requests ON. That order is source then ON, opposite the switch-in order ON then source.

Allwinner PCM is not shown as the Bluetooth path. UART2 460800 cannot carry stereo PCM. An independent Bluetooth DAC into AuxDevice remains a hypothesis until the chip mark and analog nets are identified.

## Speaker restoration bytes

`plan-bt --vol 20` and `plan-bt-raw --vol 20`:

`50 50 80 C0 A0 E0 67 77 13 67 77`

That is first-open factory init with source `0x50`, centered speakers, bass `0x67`, treble `0x77`, and ordinary volume 20 (`0x13`). It does not apply ioctl 9.

`plan-bt-factory --vol 20` appends the saved-flag modifier:

`50 50 80 C0 A0 E0 67 77 13 67 77 54`

That combined sequence is a diagnostic reconstruction. It is not a captured factory bus transaction. Factory Bluetooth switch-in itself selects `0x50` once through ioctl 4 and then applies ioctl 9. Speaker restoration is included because 0100 left the four speaker channels fully attenuated.

Restoring only master volume after `0x3F`/`0x9F`/`0xBF`/`0xDF`/`0xFF` leaves the four speaker channels muted. Protective mute runs before each source change. Rollback after cancel, timeout, failure or finish restores that mute plan.

`0x54` is factory-software verified as the subsequent Bluetooth modifier on this radio's saved flag. The live diagnostic default still does not apply it, because hardware execute stays disabled until a named approval.

## Guided speaker test

The revised menu adds `BLUETOOTH SPEAKER TEST` and keeps the observer separately.

Default packaged boot does not set `ZCD_BT_SPEAKER_EXECUTE` or `ZCD_AUX_EXECUTE`. The speaker path then displays `SIMULATION ONLY — AUDIO ROUTE NOT APPLIED` and classifies the hearing answer as simulation, not a live speaker test.

If those two flags are later set after named approval, the live path can:

1. Record codec, mute, MCU receive and PE2/PE11 evidence.
2. Ask the owner to connect CAR-KIT and play phone music, without requiring a specific MCU response.
3. Apply protective mute, then `plan-bt-factory` at volume 20.
4. Open a 25-second listen window and preserve HEARD / NOT HEARD / REPEAT / SKIP / STOP.
5. Apply raw `0x50` without the modifier only after an explicit NOT HEARD, then listen another 25 seconds.
6. Restore protective mute and save both route answers.

Skipped connection or playback confirmation does not start routing. Failed setup aborts the hearing prompt. REPEAT is available on both listen stages. HEARD stops further route testing.

MCU `0x84`, PE2 drive, PE11 drive and A5 stay disabled in both modes.

## MCU 0x84 qualification

| Category | Status | Missing evidence |
|---|---|---|
| FACTORY SOFTWARE VERIFIED | yes | none for the software select and frame bytes |
| TRANSPORT VERIFIED | no | no factory working-speaker host-TX capture |
| HARDWARE EFFECT VERIFIED | no | MCU V129.49 unread; electrical unmute unmeasured |
| PREREQUISITES VERIFIED | no | `0x82`/`0x99`, reverse state and Linux cold-boot omit factory TX |
| RECOVERY VERIFIED | no | no proven recovery after a mistaken unmute |
| READY FOR SEPARATE APPROVAL | no | transport, hardware, prerequisites and recovery remain open |
| UNRESOLVED | yes | whether `0x84` is amplifier unmute, Bluetooth audio, or both |

Frames remain `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`. Offline fixtures construct those bytes and refuse transmit selection.

## Remaining blockers for cabin sound

Even a later authorized Aux restore can still leave the cabin silent if MCU unmute, PE2, amplifier enable, or the unread Bluetooth analog path is required. Factory software raises PE2 before init, requests mute after PE2 high, then later requests ON and source `0x50`. Both Aux restore and MCU unmute/PE2 may be required. None of those electrical links is proven.

Do not recommend a car trip that only observes Bluetooth while leaving the speakers muted.

## Revised offline package

The previous speaker-route package is preserved separately:

- initramfs `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2` (5042966 bytes)
- boot script `884B3AE426EE63EC243355E239C51DCAAF46AB6A9DC777A76C619401AE954AC9` (19434 bytes)

Current revised package, still offline and not installed:

Initramfs `C3F0B912B7BEFF61ED3C5AFACC1C6075E4CEC98F8CEB937D2D63D54A916C0597` (5043812 bytes). Boot script `3D22FC42F8186CC25EA36AA328F6EFC9922A71AB89CAE05CD59094F1473764DF` (19434 bytes). Boot command `E65E0B8B1FA482C1694F6BB4328DBFE94CC220A84594A17757891127236173EF`. Menu `6FA8DA6D5FDC2A225F249CC05514038B1F9DE66E03661670D1F5D600B86F8A5C`. Helper `5BE01097E6F4FDA98D61965BEFA3D924707502AFC0E938D57E5F3A0ED7A89B57`. Init unchanged `0150CC6C018A5BCA9A76267796946164291C22DF2B5EBED793166945BFFE3187`. `PREDEPLOY_0101_OK`. `PACKAGED_RUNTIME_OK`. `RUN_0101_OFFLINE_OK`. SPI hash unchanged. The package is simulation-only unless both execute flags are later set after named approval. The card still holds 0100 and was not written.
