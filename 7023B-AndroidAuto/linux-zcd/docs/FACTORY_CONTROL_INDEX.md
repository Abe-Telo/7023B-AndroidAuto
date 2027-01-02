# 7023B factory control index

Use this page first. Target ZCD7106-6925C-V2.0, MCU V129.49, factory UART_COM V7.33, 2007 Toyota Highlander. Original radio SPI SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. The backup contains the host software. It does not establish the separate MCU's internal firmware or the circuit wiring.

## Reference and update rule

Start with this radio's hash-verified SPI backup before donor projects or a nearby dump. Reuse confirmed sequences, including state, timing, payload, mute, restore and failure behavior. Distinguish UART direction, AuxDevice bytes, Linux codec fields, GPIO, LRADC and application key codes. Keep factory software evidence, the installed package, offline verification and owner-confirmed physical behavior separate.

The [wire inventory](MCU_UART_V733.md) and [machine-readable table](MCU_UART_V733.csv) cover 38 host TX and 26 MCU RX entries, 63 distinct numbers. Keep one row per direction and command. Record the factory offset, payload, Linux consumer, package, observed reply and human result separately. Use [handler traces](MCU_UART_V733_DEEP.md), [BT controls](MCU_BT_UI_TRACE.md) and [key tables](MCU_STEERING_MUSIC.md) before inferring missing semantics.

Do not infer an MCU command from a similar radio or make every recovered command executable. Keep updates, resets, deletion and identity changes out of ordinary controls. Preserve backups and private data. No hardware writes or transmissions during offline review. Older notes must not override a newer verified finding.

## 0109 installed

`ZCD7106-20270101-0109` is on the card. Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` (5815714 bytes). Live p2 `B38373DACEAD9BC2225BB3D98F283A2C0F4B7CEBECE53716FB75A295FD7D4A9E`. Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` at p2 `/boot/zcd-wifi-0108.tar.gz`. Preserved p3 `0150C863C9F47201344EEF841745D617CD3134979A164C5BD3B7C94116BECED3`. 0108 remains as recovery initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5`. The radio has not booted 0109. Radio results remain unconfirmed. See [zcd7106-0109-live.md](zcd7106-0109-live.md).

## 0109 final offline package

`ZCD7106-20270101-0109` is rebuilt from one integrated source that includes `bc0ac61`, `f0f8e28`, `fbf7b01`, Codex `caa2aba` and `dce4786`, plus later Factory Audio helper packaging, live Wi-Fi staging wait, and parent-directory pack order for splash and art. Initramfs `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6` (5815714 bytes). Packaged worker `8C317878209532D2A7BD77B5B6201D7F07EE70D38E72CCA4DE232EDA9779B769`. See [0109 offline notes](zcd7106-0109-offline.md) and [0109 staging review](0109-wifi-review.md). Intermediate initramfs `193C4A820A2A0D4259AD0F759BD222279756A8F93019C19921D1244318272BF8`, combined `0183FF24` and `58711CF596744B00C050F928C6AF902CAF9A944D6586030B7013A1A01FD97EB5`, and earlier `855744713B0E4D6A80D8492D076AE6BEC88BC4102BD6375C7B3732B3126B690B` are not the final package. This offline note is historical. 0109 was later installed.

## Installed baseline

0109 is on the card. The later 0108 return remains recorded: build `ZCD7106-20261231-0108`, live p2 `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A`, classified return p3 `F0288F45A1AF2D11561406E8E486C4FE1BD000A1C02BDFCA391DA2961CD88138`. Install preserved later unclassified p3 `0150C863C9F47201344EEF841745D617CD3134979A164C5BD3B7C94116BECED3`. 0108 remains as recovery. See [zcd7106-0108-return.md](zcd7106-0108-return.md) and [zcd7106-0108-return-codex.md](zcd7106-0108-return-codex.md). T3U enumeration passed. Staging failed before driver loading. Android Auto runtime verification passed twice. Projection and Linux cabin tone remain unconfirmed.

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

0107R3 offline package lives in `f1c200s-linux-zcd/output/0107r3`. Initramfs `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` (5829876 bytes) after the gain-recovery fault lock. Previous 0107R3 initramfs `ADE12B919F8562DF639C28AD68C269306DB4EAF1873E2417A637F5EE8130419D` is superseded and preserved. See [zcd7106-0107r3-offline.md](zcd7106-0107r3-offline.md).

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
| Panel | KEY_IC profile 0 at `0xE0A03BC0`, 32 entries. RX `0x10`/`0x11`, types 0/1. PREV `0x03`/`0x13` → `0x215`, NEXT `0x04`/`0x14` → `0x216`. Payload byte 0 is type. Payload byte 5 is index. Type 2 table `0xE0A04340` uses the low nibble of payload byte 5. Type 4 is address-dependent IR. Type 5 press is `0x22A` with no release | 0108 recorded no `0x10`/`0x11`. Volume encoder moved saved volume through 24, 30, 35 and 39. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound until learned. Steering remote stays separate. 0108 records extra types as evidence only. |
| Headlights | `app_root` `0xBAB8`. LRADC 0–35 and 46–57 ON, 36–45 and 58–63 OFF | 0107R2 owner confirmed detection and automatic day/night. 0108 checkpoints stayed LRADC 31–32. High beam unknown. |
| Reverse | PE11 active low, TVD input 1 | 0107R2 video showed automatic fullscreen and return. 0108 `reverse.log` recorded `reverse=1`, camera preview on `/dev/video3`, then cancel. Checkpoints stayed `reverse=0`. Owner did not report the camera this trip. PE11 stays input-only. |
| Local audio | Factory PLAY cache and gain. Linux production DVOL 43, mixer 20, HPVOL 20 | 0108 Factory Audio Test A–H ran with no `heard` result. Owner reported faint sound, pops and H radio buzz. Linux cabin tone stays unconfirmed. 0109 offline redesign keeps the test at Settings → Sound, uses continuous PCM, and splits FM alone / FM plus digital silence / FM plus Linux tone. PLAY STRONG unavailability is shown on screen. Production gain stays DVOL 43, mixer 20, HPVOL 20. |
| Android Auto | Saved 0107R2 p2 OSTree deployment holds LEHU 0.3.0 and the 92-entry runtime manifest | 0108 LEHU runtime check passed in 36632 ms and 46098 ms. `Hosts 1 / devices 1 / AOA no`. `/etc/zcd-aa/allow-wired` stayed absent. Not projection. |
| Splash and Home art | Toyota ZSP1 splash. Packaged `highlander.zrgb` | 0108 runtime still logged splash and art `errno=2` and used builtin art, `art=2`. Splash preference `logo=0`. 0109 packs independent `/etc` copies first. Radio splash and art remain untested on 0109. |
| System | Preferences, bounded checkpoints, FM presets, factory recovery | Original firmware and SD recovery remain separate. Do not write SPI or MCU firmware. |

## Next work

- Preserve earlier physical passes. Do not repeat a completed test.
- 0109 is on the card and has not booted. Radio results remain unconfirmed. Do not send Abe to the car until a later instruction.
- Physical `0x10`/`0x11`, Linux cabin tone, live splash errno and live art load stay open. Do not classify owner pops, faint sound or H buzz as working Linux cabin audio.
- Do not send MCU `0x80`. Do not default knob push to `0x0B`. Do not assign unverified panel inputs.
- Preserve historical reports and recovery artifacts. Record build id, SHA-256, size, boot magic and whether a test should be repeated.

## 0108 Wi-Fi and SSH candidate

[Build and test notes](../tools/wifi/README.md). Based on 1c88f85, locally built only. USB 2357:012d, rtw88_8822bu and separate verified p2 runtime, no factory MCU command. Local 0108 candidate3 SHA-256 initramfs a95129731f41fb2a056dfbc913eae9caed51f9861486aa96371da1984c3e4558, wireless kit 56fccb71736770dd66631807fdf29a6463c534f4df2242d2ca80e609ccf0ad52. Network UI and restricted SSH verified in isolation. Scan, reconnect and DHCP tests used fixtures. No evidence yet for USB power, actual wireless service or performance on the radio. Keep /var/log/.highlander-network out of exports. Earlier vehicle passes stand.

## 0107R3 physical return and 0108 candidate 4 (offline, supersedes candidate 3)

0107R3 76efc7ed booted. Owner confirmed light sensing but reported a dark screen. Saved preferences ended Always Day 40 / night 80, volume 14 Bluetooth, logo disabled. Earlier checkpoints followed headlights. No request for zero or measured PWM. Exact last tap unknown. Back had 28 hits and reverse transitions persisted. File artwork and splash lookup failed despite archived files. art=2 indicates embedded Home fallback.

0108 migrates low brightness to Automatic 100/80 in memory on load, uses explicit 70/80/100 choices and Restore Auto, and logs backlight readback. A second splash copy under /etc preserves the logo preference. Runtime file lookup cause remains unknown.
ARM host rendering with copied preferences, display fixture, UI suites 84/76/163, panel 35 and Wi-Fi reconnect and SSH tests passed. Full diagnostics were on candidate 3. Physical brightness, splash, adapter association and SSH remain untested on 0108.
Local candidate4 boot archive 5789298 bytes SHA256 59c04bbf35a740794c8b7eaeab9ccf77f7111080ce74767691a7f06e3067de61
Required Wi-Fi archive SHA256 56fccb71736770dd66631807fdf29a6463c534f4df2242d2ca80e609ccf0ad52

## 0108 panel evidence and Test Mapping repair (offline)

Independent SPI review of Codex `d9f86ac` confirmed KEY_IC type 2 table `0xE0A04340`, RX `0x10` K1360 to K1520, RX `0x11` K12B0–K12C0, and the low nibble of payload byte 5. Index 0 is PREVIOUS `0x215`. Index 2 is NEXT `0x216`. Indices 1 and C are mute candidate `0x224`. Type 5 press is `0x22A` with no type 5 release. Type 4 decoding is address-dependent IR. See [factory panel evidence](0105R2-factory-panel.md) and [0108 offline notes](zcd7106-0108-offline.md).

0108 records those extra frames in `panel-rx.log` and does not bind them. Linux media keys already use type IDs 2 through 4. This vehicle has no steering-wheel buttons. Binding type 2 NEXT/PREVIOUS into normal operation would confuse remote, Linux and other MCU events. Knob push, knob hold and MODE/HOME/POWER stay separate. Volume rotation, headlights and `invert_x 1` stay unchanged.

GitHub main Test Mapping runs the selected role without a saved mapping. Saved 0107R3 `ui.log` shows map-page `maptest` at 596765 followed by MCU `0x8A`. Codex `d9f86ac` renamed the buttons and left that action ungated. 0108 refuses Test Mapping until a stable mapping is saved. Panel logs persist to `/var/log/zcd-ui` during production and on shutdown.

Intermediate 0108 package `ZCD7106-20261231-0108` initramfs `585A06560818F50247E5281AF245A77AFC034DFD238EEE33E9AE7381B836EE84` (5806943 bytes) is preserved. Finished initramfs is `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5`. Pre-AA 0108 `23571B606C1A5C88A2D2990C39279BC899B260296CD7927881676D919B649E84` and pre-panel 0108 `B2C8CA40EE3364B7E6162DFD58F912AD1E41DE413AF5B2182A14C9082C9067CD` are preserved. Card not written.

### 0108 Android Auto follow-up

[Asynchronous check and wired readiness](0108-wired-check.md). Saved 0107R2 p2 verified in isolation. LEHU starts as far as missing DRM. No phone session, USB transmit or live projection. This 0108 tree keeps the panel evidence work, Test Mapping gate, gain-fault mute, Wi-Fi, SSH and display recovery. `/etc/zcd-aa/allow-wired` stays absent. `Phase::Identified` and `/tmp/zcd-aa-connected` are not a first frame.

0108 now includes [background verification and startup timing](0108-wired-check.md#warm-start-follow-up-on-codexaa108). Under five seconds remains a target. No live permit or physical projection result.

## 0108 finish offline package

Finished offline `ZCD7106-20261231-0108`. Initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes). Wi-Fi kit unchanged `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52`. Packaged panel service `537353B6434387FDEFD019E5F37F8FF61B668DADFE19E1FC31A97EC7C3BB3D39`. Intermediate 06108ba `585A06560818F50247E5281AF245A77AFC034DFD238EEE33E9AE7381B836EE84` is preserved. Type 5 `0x22A` is logged as `TYPE5_22A`. SHA256SUMS includes `wpa_supplicant`. This finish note is historical. 0108 was later installed and has booted. See [0108 return](zcd7106-0108-return.md).

### 0108 front USB evidence

[Independent host and power audit](0108-usb-power.md). Saved Linux host and OnePlus high-speed enumeration confirmed. Factory host driver queries VBUS GPIO settings absent from usbc0. T3U 2357:012d static driver match. Direct adapter power, voltage and load margin remain unverified. No new MCU command or GPIO assignment.

## 0108 return timings and 0109 splash/art repair (offline)

0108 return `aa-times.log`: background check 36632 ms, manual check 46098 ms. Mounted-to-verified was 31.74 s then 39.97 s. The first manual tap was 218 s after the background pass, so the 0108 60-second cache did not apply. Splash and Home art files were in the initramfs. Runtime `errno=2` followed 0108 hard links and late `usr/share` names. See [0109 Android Auto startup](zcd7106-0109-aa-startup.md). AA-only 0109 initramfs `193C4A820A2A0D4259AD0F759BD222279756A8F93019C19921D1244318272BF8` is preserved and is not the final package. Final 0109 is `77CAE0FADC02BBF0C1CC45AC768A30F47F793EBEC465828C3C65BCC79C6717D6`. `/etc/zcd-aa/allow-wired` stays absent. 0109 is now installed. The radio has not booted 0109. Radio results remain unconfirmed.
