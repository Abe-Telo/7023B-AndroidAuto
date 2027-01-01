# 7023B factory control index

Use this page first. Target ZCD7106-6925C-V2.0, MCU V129.49, factory UART_COM V7.33, 2007 Toyota Highlander. Original radio SPI SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. The backup contains the host software. It does not establish the separate MCU's internal firmware or the circuit wiring.

## Reference and update rule

Start with this radio's hash-verified SPI backup before donor projects or a nearby dump. Reuse confirmed sequences, including state, timing, payload, mute, restore and failure behavior. Distinguish UART direction, AuxDevice bytes, Linux codec fields, GPIO, LRADC and application key codes. Keep factory software evidence, the installed package, offline verification and owner-confirmed physical behavior separate.

The [wire inventory](../linux-zcd/docs/MCU_UART_V733.md) and [machine-readable table](../linux-zcd/docs/MCU_UART_V733.csv) cover 38 host TX and 26 MCU RX entries, 63 distinct numbers. Keep one row per direction and command. Record the factory offset, payload, Linux consumer, package, observed reply and human result separately. Use [handler traces](../linux-zcd/docs/MCU_UART_V733_DEEP.md), [BT controls](../linux-zcd/docs/MCU_BT_UI_TRACE.md) and [key tables](../linux-zcd/docs/MCU_STEERING_MUSIC.md) before inferring missing semantics.

Do not infer an MCU command from a similar radio or make every recovered command executable. Keep updates, resets, deletion and identity changes out of ordinary controls. Preserve backups and private data. No hardware writes or transmissions during offline review. Older notes must not override a newer verified finding.

## Installed baseline

0107R3 remains on the card. Build `ZCD7106-20261230-0107R3`. 0107R2 recovery remains on p2. 0107R4 is prepared offline and is not installed.

| Evidence | SHA-256 |
|---|---|
| Live p2 | `A84EB697A2F0B2F57A76E2B9723A961765BA3764AA9081B8968C53C177C6B5E4` |
| Installed 0107R3 initramfs | `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` |
| Live FAT script | `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` |
| 0107R2 recovery initramfs | `EDC98F99148F1E00378A7FDA8DE82AAA2EBAEC0B7BC19B76C02F2EC2F21447D6` |
| p3 after 0107R3 return | `91746B885A3B5A13BBD06793A10F7C4C7F4E3D40D8D0FA01289D89E6E8946654` |

0107R3 booted. Read-only return kept p2 and the FAT script unchanged. Owner-confirmed on that return: headlights work. Production `ui.log` persisted. Back touch recorded 28 hits. Reverse enter and exit were logged. Saved `day_bri=40` and Always Day left the last checkpoint at brightness 40. The owner reported a fully dark screen. Software never requested brightness 0. Live `max_brightness=8` maps UI 40 and 50 to sysfs 4 / duty 32. Highlander file art and splash still failed with errno 2. Physical `0x10`/`0x11` and Linux cabin tone remained untested. 0107R2 owner-confirmed Bluetooth music, volume encoder, automatic day/night and reverse camera stay preserved from that earlier return.

0107R4 offline package lives in `f1c200s-linux-zcd/output/0107r4`. Initramfs `BA9A3CC70B3DEA8FFB0BCC701F75D2A8F4FEA8C12C8F58ECCA3749057BEB9A63` (5830808 bytes). See [zcd7106-0107r4-offline.md](zcd7106-0107r4-offline.md). The installed 0107R3 package in `f1c200s-linux-zcd/output/0107r3` is preserved. Do not write the card until Abe approves that write.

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
| Reverse | PE11 active low, TVD input 1 | 0107R2 video showed automatic fullscreen and return. 0107R3 `reverse.log` recorded enter and exit. PE11 stays input-only. |
| Local audio | Factory PLAY cache and gain. Linux production DVOL 43, mixer 20, HPVOL 20 | No sustained Linux cabin tone confirmed. Factory Audio Test selects Code A–H separately from PLAY NORMAL or PLAY STRONG. Incoming and active calls finish speaker cleanup before the telephone route. A failed production-gain restore keeps a hardware mute lock until recovery succeeds. Original volume, source and mute stay saved separately. Elevated codes refuse the strong signal. Production gain stays unchanged. |
| Android Auto | Saved 0107R2 p2 OSTree deployment holds LEHU 0.3.0 and the 92-entry runtime manifest | Read-only discovery and integrity checks are packaged. Projection stays disabled until USB host, DRM, Cedrus, memory, touch ownership, permissions and camera handoff are satisfied. |
| Splash and Home art | Toyota ZSP1 splash. Packaged `highlander.zrgb` | 0107R3 live art and splash still failed with errno 2. Host renders show the silver Highlander and builtin fallback. |
| Backlight | Live 12 MHz DTB `pwm-backlight`, `max_brightness=8`. Factory `lcd_pwm` is PE12 | 0107R3 floor 40 maps to duty 32. Owner reported a fully dark screen. 0107R4 raises the floor to 60, which maps to sysfs 5 / duty 64. Saved `day_bri`/`night_bri` below 60 clamp to 60 on pref load. This repair is not installed. |
| System | Preferences, bounded checkpoints, FM presets, factory recovery | Original firmware and SD recovery remain separate. Do not write SPI or MCU firmware. |

## Next work

- Preserve earlier physical passes. Do not repeat a completed test.
- 0107R4 packages the verified Highlander backlight floor of 60. Live `max_brightness=8` maps 60 to sysfs 5 / duty 64. Saved `day_bri`/`night_bri` below 60 clamp to 60 on pref load. This package is offline and is not installed. Do not write the card.
- 0107R3 remains the installed package until Codex review and Abe approve a named 0107R4 write.
- Physical `0x10`/`0x11`, Linux cabin tone, live splash errno and live art load stay open.
- Do not send MCU `0x80`. Do not default knob push to `0x0B`. Do not assign unverified panel inputs.
- Preserve historical reports and recovery artifacts. Record build id, SHA-256, size, boot magic and whether a test should be repeated.
