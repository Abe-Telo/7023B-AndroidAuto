# 0098 independent amplifier lifecycle review

Independent review of Codex `149c727`, `f3007e9` and `640d129` against the immutable SPI backup and extracted firmware. Baseline GitHub main `16fd67b`. No SD access, UART transmit, GPIO write or gain change.

## Verdicts

`149c727` is accepted with limits. Init raises PE2, requests `audio.drv`, sends host `0x82`, then `0x51C` enters `0xA704`. Both font-result paths reach `0xA77C` and request mute. Init slot `0x628` loads are only `0x2A64`, `0x9C78`, `0xA23C` and `0xA77C`. `0x2A50` has no direct BL caller. It sits in the headbar callback registered at literal `0xE17026CC`. Event 7 with `+12 = 0x10002` reaches `0x2A50`. The volume setter uses the low byte. The ON test reloads the whole word. That site does not prove a boot unmute. Video-in `app_videoin` samples a Bluetooth-derived state twice and requests ON only when the sample is at least 4. Known app_root BL callers of the PE2 helpers remain `0x93A58` and `0x93CF0`. Indirect calls and MCU outputs are not excluded.

`f3007e9` is accepted with one correction to the earlier shared-path note. The restore at `0x5848` requires RAM byte `0x80` and record 0 `+0x120 == 1`. Both saved copies store zero at that gate. The only caller of `0x2DC8` is `0x58A8`. Desktop slot `0x20` / `0xCDAC` copies `0x246C` bytes from body `+0x2498` to `+0x2C` through ramdisk `slib.mod` memcpy. A modeled successful copy would change PLAY 57 to 60, Aux levels 18/23 to 20/25, and cached source `0x43` to `0x40`. Both profiles keep modifier 0. ON with inhibit clear still selects `0x84`. Live levels, live source and measured gain remain unknown. Earlier notes that treated `0x2F08` as ordinary startup restore overstated the saved-flag path. `0x2F08` is inside the gated function.

`640d129` is accepted for the named module only. Ramdisk `power.drv` has 100 bytes of text and no store, SWI or BL. That excludes this stub as a direct amplifier GPIO writer. It does not exclude init, other drivers, PE2 or the MCU.

## Additional modifier sites

Ordinary source selection still writes the raw source, then desktop `0x8408` applies ioctl 9 from the live flag. Besides `0x4670` and `0x39D90`, app_root also applies the modifier at `0x6E3F8`, `0x6E450`, `0x809B8` and `0x85A74`. `0x6E450` can apply flag 0. Linux 0097 ACKs remain raw `0x42` and `0x49`. Linux source bytes stay unchanged.

## MCU unmute and amplifier enable

Factory boot software requests mute after `0x82`. Later FM and media source selection request ON. `0x84` remains a missing Linux software request, not a proven electrical unmute. V7.33 still sends `0x83`/`0x84` on the generic ioctl 2 path and does not wait for ACK there. Factory mute helper still does not write AuxDevice. `audio.drv` `pa mute` strings are the SoC PA path. PE2 and A5 ownership remain unread. `power.drv` does not identify the amplifier circuit.

Computed unsent frames remain `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`. Do not transmit them.

## Package

Repaired offline 0098 is unchanged: initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes), player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Previous delay-poll archive `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` stays preserved. No rebuild was required. `PREDEPLOY_0098_OK` from the drain repair still stands. Not installed.

Do not write the card until Abe approves that write. Do not repeat 0097.
