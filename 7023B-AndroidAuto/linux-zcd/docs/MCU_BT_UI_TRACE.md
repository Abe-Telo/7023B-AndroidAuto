# Factory Bluetooth actions from named controls

Use this table for **host intent** on ZCD7106-6925C-V2.0. The SPI contains the host application and UART_COM V7.33. MCU V129.49 execution and physical effects remain unverified for these rows. No new sends. The 0102 heard baseline remains factory Bluetooth restore plus 84. Play/pause (88) is a transport control, independent of speaker unmute.

## Trace

Hex offsets A and D are decoded app_root.axf and desktop.mod offsets. A100F8 looks up artwork through B3A4C and A10174 looks up text through B3BF8. Resolve IDs in theme.bin at SPI 277F54 and lang.bin at 221E14. Follow the selected button branch to the desktop slot, subtract E1F00000 from its pointer and follow the command load to D00C. Payload is 00 except for 8D.

| TX | Factory control | A draw index load → A dispatch | Slot → D command load |
|---|---|---|---|
| 8B | MUSIC_PREV | 179EC → 179FC | 6C4 → 8BB8 |
| 88 | MUSIC_PLAY_PAUSE | 17AFC → 17B20 / 17B44 | 6BC / 6C0 → 8B54 / 8B94 |
| 8A | MUSIC_NEXT | 17A68 → 17A78 | 6C8 → 8BD8 |
| 87 | CALL_IN_ANSWER | 17BB0 → 17BE0 | 684 → 8984 |
| 86 | CALL_IN_HANGUP, incoming status 4/7 | 17C4C → 17C7C | 68C → 89C4 |
| 85 | CALL_HANGUP, also incoming panel after status changes to 5/6 | 16180 → 161B0 or 17C4C → 17CAC | 688 → 89A4 |
| 93 | CALL_SWITCH while speaking | 1621C → 1623C | 69C → 8A44 |
| 8C | Keypad digit, `*` and `#` while panel ID is 7 | 1647C / 16FF4 → 1283C | 694 → 8A24 |
| 8D | CALL_ANSWER on keypad, dial string | 16108 → 127C0 → 12804 / 12828 | 690 → 8A04 |
| 8F | Same keypad button, both lengths zero | 16108 → 127C0 → 127F4 | 698 → 89E4 |
| 90 | Get book | 17198 → 171D4 | 6A4 → 8A84 |
| 91 | Get record | 17404 → 174B0 / 174D0 / 174F0 | 6AC / 6B0 / 6B4 → 8AC4 / 8AE4 / 8B04 |
| 92 | Clear book / Clear record confirmation workflow | 1731C / 176F8 via dialogs 9402 / 9403 and handlers 1A5B0 / 1A5D4 → 1AD4C / 1AE80 | 6A8 → 8AA4 |

Both 88 wrappers check opposite sides of BT state 5 and send identical bytes. No separate play and pause bytes follow. The three 91 wrappers likewise encode no category. Redial for 8F, transfer direction for 93 and remote deletion for 92 are unproven. Do not probe these operations on a paired phone.

## RX 14 and the two state variables

C9F54 selects a panel (4 is music, 7 is the keypad). C9F50 holds the local display status. A15434–15454 indexes the language IDs at B3DC8. Local 4 means Call In. Confusing these two variables reverses the interpretation of several buttons. Keypad `0x8C` sends require panel ID 7. Slot `0x6D0` sends the Bluetooth name `0x95`. Slot `0x6CC` is a handle getter.

* A1249C–12504 reads the first byte via slot 67C, ioctl 8. Value 5 maps to local 3 Play, 3 to 2 Connection and values through 2 to 0 No Connection.
* Value 4 delegates to A12340, slot 6F4, ioctl 9. On the incoming branch with prior status through 4, second byte 2 selects 4 Call In or 7 NO. depending on number availability. Values 3 and 6 select 5 Call Out, value 4 selects 6 Speaking. These are display decisions. Playback status alone cannot certify cabin sound.

Saved 0102 has 224 valid RX 14 reports. The first two bytes are 05 05 (120 Play), 03 05 (13 Connection), 04 03 (44 Call Out) and 04 04 (47 Speaking). Saved 0100 also has 20 reports of 04 02 (incoming branch). Counts represent repeated reports, not distinct calls or songs. Neither boot establishes the effect of TX 85–93.

## RX 16/17 record types

A10D34 routes joined types 2/3/4 to A108FC / A10A64 / A10BCC. The shared list pointers C9F70 / C9F74 / C9F78 match the tab lists at A175C8 / A17600 / A17638. A147AC–148DC draws text indices 6/7/8 for Dialed / Received / Missed respectively. This supports that type order. Type 0 → A1047C is a phonebook candidate. No paired records in the inventory captures establish live contents.

## Reproduce

Run `python3 tools/audio/audit_bt_ui.py /path/to/spi-original.bin` from linux-zcd. The check pins the SPI and modules, resolves named controls, checks selected ARM instructions and verifies status and history labels. Intermediate branch conditions and list associations are manual disassembly findings. No foreign dump was used. See [source comparison](MCU_SOURCE_COMPARISON.md).
