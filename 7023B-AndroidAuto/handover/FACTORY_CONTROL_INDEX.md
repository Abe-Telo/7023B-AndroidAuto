# 7023B factory control index

Use this page first. Target ZCD7106-6925C-V2.0, MCU V129.49, factory UART_COM V7.33, 2007 Toyota Highlander. Original radio SPI SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. The backup contains the host software. It does not establish the separate MCU's internal firmware or the circuit wiring.

## Reference and update rule

Start with this radio's hash-verified SPI backup before donor projects or a nearby dump. Reuse confirmed sequences, including state, timing, payload, mute, restore and failure behavior. Distinguish UART direction, AuxDevice bytes, Linux codec fields, GPIO, LRADC and application key codes. Keep factory software evidence, the installed package, offline verification and owner-confirmed physical behavior separate.

The [wire inventory](../linux-zcd/docs/MCU_UART_V733.md) and [machine-readable table](../linux-zcd/docs/MCU_UART_V733.csv) cover 38 host TX and 26 MCU RX entries, 63 distinct numbers. Keep one row per direction and command. Record the factory offset, payload, Linux consumer, package, observed reply and human result separately. Use [handler traces](../linux-zcd/docs/MCU_UART_V733_DEEP.md), [BT controls](../linux-zcd/docs/MCU_BT_UI_TRACE.md) and [key tables](../linux-zcd/docs/MCU_STEERING_MUSIC.md) before inferring missing semantics.

Do not infer an MCU command from a similar radio or make every recovered command executable. Keep updates, resets, deletion and identity changes out of ordinary controls. Preserve backups and private data. No hardware writes or transmissions during offline review. Older notes must not override a newer verified finding.

## 0109 installed

`ZCD7106-20270101-0109` is on the card. Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` (5815714 bytes). Live p2 `B38373DACEAD9BC2225BB3D98F283A2C0F4B7CEBECE53716FB75A295FD7D4A9E`. Preserved p3 `0150C863C9F47201344EEF841745D617CD3134979A164C5BD3B7C94116BECED3`. 0108 remains as recovery. The radio has not booted 0109. See `linux-zcd/docs/zcd7106-0109-live.md`.

## 0109 final offline package

`ZCD7106-20270101-0109` is rebuilt from one integrated source that includes Codex `caa2aba` and `dce4786`. Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` (5815714 bytes). Packaged worker `8C317878209532D2A7BD77B5B6201D7F07EE70D38E72CCA4DE232EDA9779B769`. Intermediate `193C4A82`, `0183FF24` and `58711CF5` are not the final package. This offline note is historical. 0109 was later installed. See `linux-zcd/docs/FACTORY_CONTROL_INDEX.md` and `linux-zcd/docs/zcd7106-0109-offline.md`.

## Installed baseline

0109 is on the card. The later 0108 return remains recorded: build `ZCD7106-20261231-0108`, live p2 `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A`, classified return p3 `F0288F45A1AF2D11561406E8E486C4FE1BD000A1C02BDFCA391DA2961CD88138`. Install preserved later unclassified p3 `0150C863C9F47201344EEF841745D617CD3134979A164C5BD3B7C94116BECED3`. 0108 remains as recovery. See `linux-zcd/docs/zcd7106-0108-return.md` and `linux-zcd/docs/zcd7106-0108-return-codex.md`.

| Evidence | SHA-256 |
|---|---|
| Live 0109 p2 | `B38373DACEAD9BC2225BB3D98F283A2C0F4B7CEBECE53716FB75A295FD7D4A9E` |
| 0109 initramfs | `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` |
| Preserved install p3 | `0150C863C9F47201344EEF841745D617CD3134979A164C5BD3B7C94116BECED3` |
| 0108 recovery initramfs | `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` |
| Pre-write 0108 p2 | `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A` |
| 0108 return p3 | `F0288F45A1AF2D11561406E8E486C4FE1BD000A1C02BDFCA391DA2961CD88138` |
| 0107R3 recovery initramfs | `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` |

0107R2 return is recorded in [zcd7106-0107r2-return.md](zcd7106-0107r2-return.md). Owner-confirmed on that return: Bluetooth cabin music, volume encoder, headlight detection, automatic day/night, reverse camera automatic/fullscreen/immediate/return. Highlander art, splash, Back touch, physical `0x10`/`0x11`, second-boot `ui.log` persistence and Linux cabin tone remained failed or untested as recorded there.

0107R3 offline package lives in `f1c200s-linux-zcd/output/0107r3`. Initramfs `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` (5829876 bytes) after the gain-recovery fault lock. Previous 0107R3 initramfs `ADE12B919F8562DF639C28AD68C269306DB4EAF1873E2417A637F5EE8130419D` is superseded and preserved. See [zcd7106-0107r3-offline.md](zcd7106-0107r3-offline.md). Do not write the card until Abe approves that write.

## Controls and integration

| Function | Factory evidence or signal | Latest physical evidence |
|---|---|---|
| UART2 | ttyS2, 460800, `55 AA`, payload length, command, payload, checksum | Validated across boots. Keep commands and raw audio on separate paths. |
| Speaker path | MCU TX `0x83` mute, `0x84` unmute. AuxDevice at I2C `0x44` restores source, speakers and level | 0102 Bluetooth heard after restore plus `0x84`. 0103R2 FM heard. No proof PE2 or A5 must be driven. |
| Source selection | AuxDevice BT `0x50`/`0x54`, FM `0x42`/`0x46`, media `0x49`/`0x4D`, AUX base `0x41`. Bit 2 set for loudness off | Bluetooth and FM physically heard. AUX switching implemented. Factory UART `0x96`/`0x97` LINE IN transitions stay separate. |
| Speaker settings | AuxDevice FL `0x80`, FR `0xA0`, RL `0xC0`, RR `0xE0`. User volume 0–39 | 0104 confirmed four speakers, balance, fade, volume, bass, treble, loudness and EQ. |
| Bluetooth | TX `0x88` toggle, `0x8A` next, `0x8B` previous. RX `0x14` status, `0x30`–`0x32` metadata, `0x33`/`0x34` duration and position | Music, controls, reconnect and metadata previously passed. 0107R2 video showed connected music. No album-art protocol is claimed. No seek control. |
| Calls | TX `0x85` end, `0x86` reject, `0x87` answer, `0x93` transfer, `0x8C` keypad. RX `0x14`/`0x15` state and number, `0x19` name buffer | Two-way calls passed 0104. 0107R2 telephone was untested this boot. |
| Clock | RX `0x12` calendar. TX `0x80` factory date/time builder | 0107R2 MCU year 2020 was rejected. Manual clock was selected and frozen at 14:02. 0107R3 rejects years outside 2024–2030, advances a selected manual clock, and does not transmit `0x80`. Phone sync remains a reader of a real phone-time file. |
| Panel | KEY_IC profile 0 at `0xE0A03BC0`, 32 entries. RX `0x10`/`0x11`, types 0/1. PREV `0x03`/`0x13` → `0x215`, NEXT `0x04`/`0x14` → `0x216`. Payload byte 0 is type. Payload byte 5 is index | 0107R2 still recorded no `0x10`/`0x11`. Knob rotation passed. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound until learned. Steering remote stays separate. |
| Headlights | `app_root` `0xBAB8`. LRADC 0–35 and 46–57 ON, 36–45 and 58–63 OFF | 0107R2 owner confirmed detection and automatic day/night. High beam unknown. |
| Reverse | PE11 active low, TVD input 1 | 0107R2 video showed automatic fullscreen and return. Saved checkpoints never recorded `reverse=1`. PE11 stays input-only. |
| Local audio | Factory PLAY cache and gain. Linux production DVOL 43, mixer 20, HPVOL 20 | No sustained Linux cabin tone confirmed. Factory Audio Test selects Code A–H separately from PLAY NORMAL or PLAY STRONG. Incoming and active calls finish speaker cleanup before the telephone route. A failed production-gain restore keeps a hardware mute lock until recovery succeeds. Original volume, source and mute stay saved separately. Elevated codes refuse the strong signal. Production gain stays unchanged. |
| Android Auto | Saved 0107R2 p2 OSTree deployment holds LEHU 0.3.0 and the 92-entry runtime manifest | Read-only discovery and integrity checks are packaged. Projection stays disabled until USB host, DRM, Cedrus, memory, touch ownership, permissions and camera handoff are satisfied. |
| Splash and Home art | Toyota ZSP1 splash. Packaged `highlander.zrgb` | 0107R2 splash missing and `art=0`. 0107R3 host renders show the silver Highlander and builtin fallback. Live 0107R3 radio boot is pending. |
| System | Preferences, bounded checkpoints, FM presets, factory recovery | Original firmware and SD recovery remain separate. Do not write SPI or MCU firmware. |

## Next work

- Preserve earlier physical passes. Do not repeat a completed test.
- 0109 is on the card and has not booted. Radio results remain unconfirmed. Do not send Abe to the car until a later instruction.
- Physical `0x10`/`0x11`, Linux cabin tone, live splash errno and live art load stay open. Do not classify owner pops, faint sound or H buzz as working Linux cabin audio.
- Do not send MCU `0x80`. Do not default knob push to `0x0B`. Do not assign unverified panel inputs.
- Preserve historical reports and recovery artifacts. Record build id, SHA-256, size, boot magic and whether a test should be repeated.
