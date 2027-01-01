# ZCD7106 0108 offline package

Offline only. The SD card was not written. SPI and MCU firmware were not written. No UART, MCU, amplifier or codec command was transmitted. MCU `0xB9` was not sent.

| Item | Value |
|---|---|
| Build | `ZCD7106-20261231-0108` |
| Location | `f1c200s-linux-zcd/output/0108` |
| GitHub main | `1b029aa` until PR 46 is merged |
| Initramfs `zcd-0103.cpio.gz` | `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes) |
| Wi-Fi kit `zcd-wifi-0108.tar.gz` | `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` (1303843 bytes) |
| Flag | `5CB2F562D6D5559DD588E9B44F494C32D2A487185E4D65CB773B3387F66781E9` |
| Boot script `f1c-boot-0103.scr` | `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` (19309 bytes) |
| Boot command `f1c-boot-0103.cmd` | `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes) |
| Packaged UI `zcd-highlander` | `262581A56E72A135E0CAFE17CF5638422EDD7400DD5E2EC80DFE6D188CD10FD1` (1180396 bytes) |
| Packaged panel service `zcd-panel-svc` | `537353B6434387FDEFD019E5F37F8FF61B668DADFE19E1FC31A97EC7C3BB3D39` (678284 bytes) |
| Packaged init | `B7DD7E5F5AD89BDD89A406632CFB30611CC7E77B1EBC6EBC7A5529B7C6015C3C` |
| Intermediate 06108ba initramfs | `585A06560818F50247E5281AF245A77AFC034DFD238EEE33E9AE7381B836EE84` preserved in `output/0108-06108ba` |
| Splash fallback | hard-linked `etc/toyota-fallback.zsp` |
| Highlander art fallback | hard-linked `etc/highlander-fallback.zrgb` |
| Touch cal | `invert_x 1` |
| Production gain | DVOL 43, mixer 20, HPVOL 20 |
| `/etc/zcd-aa/allow-wired` | absent |
| Preserved pre-AA 0108 initramfs | `23571B606C1A5C88A2D2990C39279BC899B260296CD7927881676D919B649E84` in `output/0108-pre-aa` |
| Preserved pre-panel 0108 initramfs | `B2C8CA40EE3364B7E6162DFD58F912AD1E41DE413AF5B2182A14C9082C9067CD` in `output/0108-pre-panel` |
| Preserved 0107R3 initramfs | `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` |
| Preserved candidate 4 initramfs | `59C04BBF35A740794C8B7EAEAB9CCF77F7111080CE74767691A7F06E3067DE61` |
| SPI backup | `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` |

This package continues the existing 0108 integration. It adds KEY_IC extra-type evidence logging, Test Mapping refusal without a saved mapping, production persistence of panel logs, and the accepted Android Auto readiness work: the check stays off the UI thread, LEHU can prepare in the background, and `nice()` is checked for `-Werror`. Unverified panel inputs stay unbound. Type 2 NEXT/PREVIOUS factory decoding is recorded and is not used as a production action. Knob push, knob hold and MODE/HOME/POWER stay individually distinguishable. Volume rotation and headlights stay as previously confirmed. `/etc/zcd-aa/allow-wired` stays absent. `Phase::Identified` and `/tmp/zcd-aa-connected` are not a first frame.

## Factory extra KEY_IC paths

Independent read of the hash-verified SPI backup:

- KEY_IC SHA-256 `d9b830883d15ce3993b9c0918558e5ddcbefe7217ca74975eefee5371de65268`.
- RX `0x10` type 2 branches at K1360 to K1520. RX `0x11` type 2 uses K12B0–K12C0.
- Both paths take the low nibble of payload byte 5 and index table `0xE0A04340`.
- Index 0 is PREVIOUS `0x215`. Index 2 is NEXT `0x216`. Indices 1 and C are mute candidate `0x224`.
- Type 5 press at K136C to K1608 emits `0x22A`. RX `0x11` K12C4 accepts type 4 only, so type 5 has no release path.
- Type 4 press K1530 and release K12C4 combine payload bytes 1 and 2 as an address, mask payload byte 5 with `0x7F`, and select IR tables `0xE0A02F40`, `0xE0A03640`, `0xE0A03040`, `0xE0A03840`, `0xE0A02E40` and `0xE0A04364`. This is address-dependent IR decoding, not a front-panel table.

The type 2 table matches the factory steering assignment table already recorded in `MCU_STEERING_MUSIC.md`. This Highlander has no steering-wheel buttons. Physical origin of type 2, type 4 and type 5 packets on this radio remains unconfirmed. Linux media keys already encode type IDs 2 through 4 from `2+(ie.code>>8)`. Binding factory type 2 into normal NEXT/PREVIOUS would confuse those Linux events, remote IR, and other MCU frames. Extra candidates stay on the evidence log and never enter the action queue.

## Test Mapping

GitHub main `1b029aa` runs `apply_panel_role(g_learn_role)` from Test Mapping whenever a learn role is selected. Saved 0107R3 `ui.log` shows a map-page `maptest` at 596765 followed immediately by MCU `0x8A`. Codex `d9f86ac` renamed the buttons and did not gate the action. 0108 refuses Test Mapping unless that role already has a saved stable mapping.

## Log persistence

`panel-rx.log`, `panel-samples.log` and `panel-actions.log` copy to `/var/log/zcd-ui` every 15 seconds during production, on Save logs, on safe shutdown, and from the launcher before helpers stop. A new boot rotates the previous copies to `*.prev-boot`.

## Offline validation

`UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=182 failed=0`, `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=43 failed=0`, `PANEL_EXTRA_OK`, `PANEL_EXTRA_REPLAY_OK`, `REAL_PREFS_REPLAY_OK`, `ARM_RENDER_REAL_PREFS_OK`, `PROBE_OK`, `WIFI_PROFILE_AND_RECONNECT_OK`, `WIFI_SSH_AUTH_STOP_OK`, `SUPERVISOR_SCAN_JOIN_RESTART_REPLUG_OFF_FORGET_OK`, `NETWORK_UI_95_KEYS_OK`, `WPA_SUPPLICANT_SHA256SUMS_OK`, `MISSING_WIFI_ARCHIVE_OK`, `TEST_0108_EXTRA_OK`, `AA_UI_RESPONSIVE_PACKAGED_TREE_OK`, `AA_RUNTIME_CHECK_OK`, `LEHU_P2_OFFLINE_OK`, `PACKAGE_TESTS passed=444 failed=0`, `RUN_0108_OFFLINE_OK`. Unpacked 14469249 bytes. Type 5 is logged as `TYPE5_22A`. Boot and UI now log splash and art path presence. These results are not vehicle verification. 0108 was later installed and has booted; see `zcd7106-0108-live.md` and `zcd7106-0108-return.md`. Do not send Abe to the car. See `FACTORY_CONTROL_INDEX.md` and `FEATURE_STATUS_0108.md`.
