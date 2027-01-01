## Factory-first engineering for the 7023B Highlander

Start with `7023B-AndroidAuto/linux-zcd/docs/FACTORY_CONTROL_INDEX.md` in the active checkout. Read the current state and relevant evidence there before reopening an investigation. Treat dated handovers as history unless they describe the build in use.

Use this radio's hash-verified original SPI backup first for missing functions and regressions. Reuse confirmed sequences, including state, timing, payload, mute, restore and failure behavior. Distinguish UART direction, AuxDevice bytes, Linux codec fields, GPIO, LRADC and application key codes. Record evidence in the shared index and linked UART inventory as work progresses. Preserve existing physical passes unless contradictory evidence is tied to that function and build. A skipped or inaccessible test is untested.

Keep factory software evidence, implementation in the installed package, offline verification and owner-confirmed physical behavior separate. Do not infer an MCU command from a similar radio or make every recovered command executable. Keep updates, resets, deletion and identity changes out of ordinary controls. Preserve backups and private data. No hardware writes or transmissions during offline review. Older notes must not override newer verified findings.

## 2027-01-01 0108 return

The radio booted `ZCD7106-20261231-0108`. Read-only return: p2 stayed `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A`, FAT script stayed `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1`, p3 is now `F0288F45A1AF2D11561406E8E486C4FE1BD000A1C02BDFCA391DA2961CD88138`. Boot magic unread. Wi-Fi page reported package missing or invalid while the returned archive still matches. T3U enumerated with no driver. Android Auto LEHU check passed in 36632 ms and 46098 ms. Factory Audio Test A-H ran with no heard result. Owner reported faint sound, pops and H radio buzz. Linux cabin tone stays unconfirmed. Art lookup still `errno=2`. Do not repeat 0108 until Codex reviews this return. Do not rewrite the card. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0108-return.md`.

## 2027-01-01 authorized 0108 install

The card now holds `ZCD7106-20261231-0108`. Initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes). Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52`. Boot script `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1`. Live p2 `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A`. p3 `91746B885A3B5A13BBD06793A10F7C4C7F4E3D40D8D0FA01289D89E6E8946654`. Boot magic `eGON.BT0`. 0107R3 remains as recovery. `/etc/zcd-aa/allow-wired` stayed absent. SPI hashes unchanged. Card safely ejected at 12:34 PM ET. This install note is historical. The later radio boot is recorded in the 0108 return note above. See `linux-zcd/docs/zcd7106-0108-live.md`.

## 2027-01-01 0108 finish offline package

`ZCD7106-20261231-0108` was finished offline. Initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes). Boot script `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` (19309 bytes). Boot command `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes). Packaged UI `262581A56E72A135E0CAFE17CF5638422EDD7400DD5E2EC80DFE6D188CD10FD1` (1180396 bytes). Packaged panel service `537353B6434387FDEFD019E5F37F8FF61B668DADFE19E1FC31A97EC7C3BB3D39` (678284 bytes). Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52`. Intermediate 06108ba initramfs `585A06560818F50247E5281AF245A77AFC034DFD238EEE33E9AE7381B836EE84` is preserved. `/etc/zcd-aa/allow-wired` stays absent. SPI hashes unchanged. The SD card was not written. Last recorded boot magic remains `eGON.BT0`. The card still holds 0107R3.

Type 5 `0x22A` is logged as `TYPE5_22A`. Boot and UI log splash and art path presence. SHA256SUMS includes `wpa_supplicant`. Production gain stays DVOL 43, mixer 20, HPVOL 20. PE11 stays input-only. PE2 stays undriven. Do not send MCU `0x80` or `0xB9`. Front USB-A stays unplugged until the four contact voltages are measured.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=182 failed=0`, `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=43 failed=0`, `WPA_SUPPLICANT_SHA256SUMS_OK`, `PACKAGE_TESTS passed=444 failed=0`, `RUN_0108_OFFLINE_OK`. Unpacked 14469249 bytes. These results are not vehicle verification. This finish note is historical. 0108 was later installed. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0108-live.md` and `linux-zcd/docs/FACTORY_CONTROL_INDEX.md`.

## 2027-01-01 0108 Android Auto readiness combine

`ZCD7106-20261231-0108` continues the existing 0108 integration offline. Initramfs `585A06560818F50247E5281AF245A77AFC034DFD238EEE33E9AE7381B836EE84` (5806943 bytes). Boot script `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` (19309 bytes). Boot command `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes). Packaged UI `262581A56E72A135E0CAFE17CF5638422EDD7400DD5E2EC80DFE6D188CD10FD1` (1180396 bytes). Packaged panel service `C3A1242D851DC91373996C91445089DEB6C2E3880C80A059F7B4040F1ABD17FE` (678284 bytes). Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52`. Pre-AA 0108 initramfs `23571B606C1A5C88A2D2990C39279BC899B260296CD7927881676D919B649E84` is preserved. `/etc/zcd-aa/allow-wired` stays absent. SPI hashes unchanged. The SD card was not written. Last recorded boot magic remains `eGON.BT0`. GitHub main stays `1b029aa`.

The Android Auto check stays off the UI thread. Back and Home cancel it. Background prepare stays gated. `Phase::Identified` and `/tmp/zcd-aa-connected` are not a first frame. Panel evidence, Test Mapping gate, gain-fault mute, Wi-Fi, SSH and display recovery stay. Production gain stays DVOL 43, mixer 20, HPVOL 20. PE11 stays input-only. PE2 stays undriven. Do not send MCU `0x80` or `0xB9`.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=181 failed=0`, `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=42 failed=0`, `PANEL_EXTRA_OK`, `PANEL_EXTRA_REPLAY_OK`, `AA_UI_RESPONSIVE_PACKAGED_TREE_OK`, `AA_RUNTIME_CHECK_OK`, `PACKAGE_TESTS passed=444 failed=0`, `RUN_0108_OFFLINE_OK`. Unpacked 14468915 bytes. These results are not vehicle verification. Do not install 0108 until Abe approves that write. Do not send Abe to the car. Do not merge. See `linux-zcd/docs/zcd7106-0108-offline.md` and `linux-zcd/docs/FACTORY_CONTROL_INDEX.md`.

## 2027-01-01 0108 panel evidence and Test Mapping repair

`ZCD7106-20261231-0108` continued the existing 0108 integration offline. Initramfs `23571B606C1A5C88A2D2990C39279BC899B260296CD7927881676D919B649E84` (5805645 bytes). Boot script `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` (19309 bytes). Boot command `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes). Packaged UI `ED48FB7FBA1B44DB79C63B4BAC46979E1B7CDA0060C570EC8A02C3304724C8E5` (1172044 bytes). Packaged panel service `C3A1242D851DC91373996C91445089DEB6C2E3880C80A059F7B4040F1ABD17FE` (678284 bytes). Wi-Fi kit `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52`. Pre-panel 0108 initramfs `B2C8CA40EE3364B7E6162DFD58F912AD1E41DE413AF5B2182A14C9082C9067CD` is preserved. SPI hashes unchanged. The SD card was not written. Last recorded boot magic remains `eGON.BT0`. GitHub main stays `1b029aa`.

Codex `d9f86ac` is confirmed against the SPI backup for KEY_IC type 2 table `0xE0A04340`, RX `0x10` K1360 to K1520, RX `0x11` K12B0–K12C0, and the low nibble of payload byte 5. Index 0 is PREVIOUS `0x215`. Index 2 is NEXT `0x216`. Indices 1 and C are mute candidate `0x224`. Type 5 press is `0x22A` with no type 5 release. Type 4 is address-dependent IR. Extra types stay evidence only. Linux media keys already use type IDs 2 through 4. This vehicle has no steering-wheel buttons. Do not bind type 2 NEXT/PREVIOUS into normal operation. Knob push, knob hold and MODE/HOME/POWER stay distinct. Volume rotation, headlights and `invert_x 1` stay unchanged. Production gain stays DVOL 43, mixer 20, HPVOL 20. PE11 stays input-only. PE2 stays undriven. Do not send MCU `0x80` or `0xB9`.

GitHub main Test Mapping runs the selected role without a saved mapping. Saved 0107R3 `ui.log` shows map-page `maptest` at 596765 followed by MCU `0x8A`. Codex `d9f86ac` renamed the buttons and did not gate that action. 0108 refuses Test Mapping until a stable mapping is saved. `panel-rx.log`, `panel-samples.log` and `panel-actions.log` persist to `/var/log/zcd-ui` during production and on shutdown.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=181 failed=0`, `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=42 failed=0`, `PANEL_EXTRA_OK`, `PANEL_EXTRA_REPLAY_OK`, `PACKAGE_TESTS passed=444 failed=0`, `RUN_0108_OFFLINE_OK`. Unpacked 14460047 bytes. These results are not vehicle verification. Do not install 0108 until Abe approves that write. Do not send Abe to the car. Do not merge. See `linux-zcd/docs/zcd7106-0108-offline.md` and `linux-zcd/docs/FACTORY_CONTROL_INDEX.md`.

## 2026-12-31 0107R3 gain-recovery fault lock

`ZCD7106-20261230-0107R3` was rebuilt offline after Codex reviewed PR 41 at `c5645c7`. Initramfs `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` (5829876 bytes). Boot script `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` (19309 bytes). Boot command `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes). Packaged UI `A38DA99F89CD9DACC28C1874DBBE55F780962BD71EF2725F9DDE1F81F5B4312D` (1176792 bytes). Packaged panel service `68D99E391EC47AC676CB1B7807B2D5C01EEB61E052456244378666D491E498BA` (674052 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107R3 initramfs `ADE12B919F8562DF639C28AD68C269306DB4EAF1873E2417A637F5EE8130419D` is superseded and preserved. SPI hashes unchanged. The SD card was not written and still holds 0107R2. Last recorded boot magic remains `eGON.BT0`.

A failed Factory Audio Test gain restore now keeps a persistent hardware mute lock. Incoming calls, active calls, reverse, STOP, Back and source selection cannot unmute until production gain restoration succeeds and is verified. Original volume, source and mute stay saved separately. Successful recovery restores normal operation.

Production gain stays DVOL 43, mixer 20, HPVOL 20. Touch cal stays `invert_x 1`. PE11 stays input-only. PE2 stays undriven. Do not send MCU `0x80` or `0xB9`. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound until learned. Linux cabin tone stays unconfirmed. Android Auto projection stays disabled.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=163 failed=0`, `PANEL_UI_TESTS passed=35 failed=0`, `PACKAGE_TESTS passed=441 failed=0`, `PREDEPLOY_0103_OK`, `AA_LIFECYCLE_OK`, `AA_ARM_GUARD_OK`, `LEHU_P2_OFFLINE_OK`, `RUN_0107R3_OFFLINE_OK`. Unpacked 13396343 bytes, available RAM 26696 kB. These results are not vehicle verification. Do not install 0107R3 until Abe approves that write. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0107r3-offline.md` and `linux-zcd/docs/FACTORY_CONTROL_INDEX.md`.

## 2026-12-31 0107R3 telephone, failure and Android Auto discovery

`ZCD7106-20261230-0107R3` was rebuilt offline after Codex reviewed PR 41 at `82dd655`. Initramfs `ADE12B919F8562DF639C28AD68C269306DB4EAF1873E2417A637F5EE8130419D` (5829627 bytes). Boot script `4E5E021970F8119D70638588E90AC3DC530971BC89C5BA35AB48FD61C30D6468` (19309 bytes). Boot command `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes). Packaged UI `53AC5731FFE9D2A767989EC30E95A60A338F863D771AFE369ECEC8D5033F1137` (1172352 bytes). Packaged panel service `68D99E391EC47AC676CB1B7807B2D5C01EEB61E052456244378666D491E498BA` (674052 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107R3 initramfs `A570F4364176C9F10CF24544904392E0C2EAC55275B3FB8CD2557834F8766109` is superseded and preserved. SPI hashes unchanged. The SD card was not written and still holds 0107R2. Last recorded boot magic remains `eGON.BT0`.

Factory Audio Test finishes speaker cleanup before the telephone route. Incoming and active calls during every Code A–H profile restore the original user mute and source after the call. Player fork, executable and abnormal-exit failures restore production gain, source and mute. Failed gain restoration stays muted.

Saved 0107R2 p2 holds LEHU 0.3.0 `0D13232DF2A4A6BBFF69846F3F7377D7008444F8BA0E8A59685D46DA1FA2EB6A` and all 92 runtime manifest entries. The launcher discovers that read-only runtime. Projection stays disabled. Remaining blockers are USB host, DRM, Cedrus, memory, touch ownership, permissions and camera handoff. Those blockers do not delay the normal radio release.

Production gain stays DVOL 43, mixer 20, HPVOL 20. Touch cal stays `invert_x 1`. PE11 stays input-only. PE2 stays undriven. Do not send MCU `0x80` or `0xB9`. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound until learned. Linux cabin tone stays unconfirmed.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=138 failed=0`, `PANEL_UI_TESTS passed=35 failed=0`, `PACKAGE_TESTS passed=441 failed=0`, `PREDEPLOY_0103_OK`, `AA_LIFECYCLE_OK`, `AA_ARM_GUARD_OK`, `LEHU_P2_OFFLINE_OK`, `RUN_0107R3_OFFLINE_OK`. Unpacked 13391903 bytes, available RAM 26696 kB. These results are not vehicle verification. Do not install 0107R3 until Abe approves that write. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0107r3-offline.md` and `linux-zcd/docs/FACTORY_CONTROL_INDEX.md`.

## 2026-12-31 0107R3 Codex speaker-test repair

`ZCD7106-20261230-0107R3` was rebuilt offline after independent confirmation of Codex `4f75fbe`. Initramfs `A570F4364176C9F10CF24544904392E0C2EAC55275B3FB8CD2557834F8766109` (5820821 bytes). Boot script `E95433A3FB26A63EED916A5A289EB796AD87CD6F9FF09C94354CD5FF612312E7` (19309 bytes). Boot command `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes). Packaged UI `EF43A7D633698453D9A342DB390DEE71CBD57573E35E6C42EB605A8CC6985570` (1167992 bytes). Packaged panel service `68D99E391EC47AC676CB1B7807B2D5C01EEB61E052456244378666D491E498BA` (674052 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107R3 initramfs `BFA53511DF790DF03B75756E316A9E46D4F86AA0E3F5D5528D6EBEEA587BA77C` is superseded and preserved. SPI hashes unchanged. The SD card was not written and still holds 0107R2. Last recorded boot magic remains `eGON.BT0`.

Codex reproduced leftover speaker-test ownership after Back, a hearing record that followed the later STRONG selection, and STOP/NEXT recorded as unmarked silence. The repair restores ownership on every exit, keeps an immutable playback attempt, and records interrupted playback as interrupted. Factory Audio Test now selects Code A–H separately from PLAY NORMAL or PLAY STRONG. Elevated codes refuse the strong signal. Speaker-test volume stays 20. Reverse, held-finger, logging and timestamp repairs stay.

Android Auto still cannot start vehicle USB. The launcher verifies a stored component, libraries, hashes and RAM, then stops before USB negotiation. The component is not on the card. Front USB-A VBUS is unmeasured.

Production gain stays DVOL 43, mixer 20, HPVOL 20. Touch cal stays `invert_x 1`. PE11 stays input-only. PE2 stays undriven. Do not send MCU `0x80` or `0xB9`. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound until learned. Linux cabin tone stays unconfirmed.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=110 failed=0`, `PANEL_UI_TESTS passed=35 failed=0`, `PACKAGE_TESTS passed=438 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0107R3_OFFLINE_OK`. Unpacked 13375459 bytes, available RAM 26696 kB. These results are not vehicle verification. Do not install 0107R3 until Abe approves that write. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0107r3-offline.md` and `linux-zcd/docs/FACTORY_CONTROL_INDEX.md`.

## 2026-12-31 0107R3 Codex reverse, log, clock and speaker repair

`ZCD7106-20261230-0107R3` was rebuilt offline after independent confirmation of Codex `bc6f40b`, `87367d7`, `b580cf6` and `73559a9`. Initramfs `BFA53511DF790DF03B75756E316A9E46D4F86AA0E3F5D5528D6EBEEA587BA77C` (5817999 bytes). Boot script `536FB4069CEAEF075265CC1180FFEE1E7EF3DA7A56961E00F641036A263FFEF8` (19309 bytes). Boot command `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes). Packaged UI `DFAC096A2B270533ADC5034BCB2B674C0BEC14E6008B0CE72226A9261C1F0A46` (1163624 bytes). Packaged panel service `68D99E391EC47AC676CB1B7807B2D5C01EEB61E052456244378666D491E498BA` (674052 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107R3 initramfs `027753753C174C39684E612EAF2EB4A1871A8F671D7C48FBA545E99B7BF2924F` is superseded and preserved. SPI hashes unchanged. The SD card was not written and still holds 0107R2. Last recorded boot magic remains `eGON.BT0`.

Reverse discards touchscreen volume, mute and source changes. Touch publish and claim use an atomic queue. Persistent logs stay within 196608 bytes and rotate only on a new boot id. Diagnostic timestamps advance from a monotonic sample. Clock settings show the complete date. Highlander headlights sit on the illustrated front corners. Settings, Sound, Factory Audio Test plays the verified two-second Normal and Strong probes at production gain and restores the previous source. Android Auto remains fail-closed: LEHU is 6398776 bytes, the staged runtime is 19353003 bytes, the component is not on the card, and front USB-A VBUS is unmeasured.

Production gain stays DVOL 43, mixer 20, HPVOL 20. Touch cal stays `invert_x 1`. PE11 stays input-only. PE2 stays undriven. Do not send MCU `0x80` or `0xB9`. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound until learned. Linux cabin tone stays unconfirmed.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=94 failed=0`, `PANEL_UI_TESTS passed=35 failed=0`, `PACKAGE_TESTS passed=438 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0107R3_OFFLINE_OK`. Unpacked 13366417 bytes, available RAM 26696 kB. These results are not vehicle verification. Do not install 0107R3 until Abe approves that write. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0107r3-offline.md` and `linux-zcd/docs/FACTORY_CONTROL_INDEX.md`.

## 2026-12-30 0107R3 PR41 touch and privacy repair

`ZCD7106-20261230-0107R3` was rebuilt offline after PR 41 review repairs on `460f6a69cd91e26c6b6420363474c78db2fef4fb`. Initramfs `027753753C174C39684E612EAF2EB4A1871A8F671D7C48FBA545E99B7BF2924F` (5797446 bytes). Boot script `3B3499EC19DDF2678F39011F866B5DC1A05C214DABBC45AB130930808FFDA10E` (19309 bytes). Boot command `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes). Packaged UI `72E64238C61F1FB49AD6245CA0E4273C844ADA3A41DDDCFDB52CC3C7F1D315EA` (1135548 bytes). Packaged panel service `68D99E391EC47AC676CB1B7807B2D5C01EEB61E052456244378666D491E498BA` (674052 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. 0107R2 initramfs `EDC98F99148F1E00378A7FDA8DE82AAA2EBAEC0B7BC19B76C02F2EC2F21447D6` is preserved. SPI hashes unchanged. The SD card was not written and still holds 0107R2. Last recorded boot magic remains `eGON.BT0`.

Stale `/tmp/zcd-ui-touch.live` snapshots are consumed once so idle rendering is change-driven again. Phone long-press logging matches tap redaction. Production gain stays DVOL 43, mixer 20, HPVOL 20. Touch cal stays `invert_x 1`. PE11 stays input-only. PE2 stays undriven. Do not send MCU `0x80`. Knob push is not defaulted to `0x0B`. MODE/HOME/POWER stay unbound until learned.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `UI_0107R3_TESTS passed=71 failed=0`, `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=35 failed=0`, `PACKAGE_TESTS passed=437 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0107R3_OFFLINE_OK`. Unpacked 13331227 bytes, available RAM 26696 kB. These results are not vehicle verification. Do not install 0107R3 until Abe approves that write. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0107r3-offline.md` and `linux-zcd/docs/FACTORY_CONTROL_INDEX.md`.

## 2026-12-30 0107R3 offline package

`ZCD7106-20261230-0107R3` was first prepared offline. Initramfs `1092B40FFB27E76BE050C7FB3AF0653887514841B6E33523013DA2F3B62EF7FA` (5797442 bytes). Packaged UI `1461124770A031A077CE42A687D3B458DE67809BEB31A56AF27837E286D52749` (1135544 bytes). Superseded by the PR41 repair rebuild above.

## 2026-12-30 0107R2 return

The radio booted `ZCD7106-20261230-0107R2`. Read-only return: p2 stayed `CEE18F74084C9E8C2B29FB0BBB502D2F2A9C7D9C329A71CAFFDFFA361D77A6D6`, FAT script stayed `5CE916363C217A58F5D59B94EE83A4F9E63FCCDF11DED7F89DFA922F61DF04DC`, p3 is now `BD7C2B520B1A73CED89377FD97D27BDD7D1437D4C2FD31E975285C36772B85C3`. Boot magic unread. Bluetooth music, volume encoder, headlights, automatic day/night and reverse video passed. Highlander art `art=0`, splash missing, Back 0 hits, no `0x10`/`0x11`, frozen manual clock, second-boot `ui.log` not persisted. Do not repeat 0107R2. See `linux-zcd/docs/zcd7106-0107r2-return.md`.

## 2026-12-29 0107R1 focused diagnostics and leftover-gain recovery

`ZCD7106-20261229-0107R1` is prepared offline in `f1c200s-linux-zcd/output/0107r1`. Initramfs `C684204EEFC408665FE633D6CDF889F1405A7766DB9A3EBAB513E1C338184EC1` (5581041 bytes). Boot script `2C6D2D34CC8D5090E79B7627FA24304A3776D57667459AB24178636F36FED480` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `47F9E81B8F674E1675CAE57AB6B9C5E85EB49768D1E9F5B04AA7DBA256543897` (802244 bytes). Packaged panel service `62FBA567DD676BDFBD56AF57CA468F41019F5AB6135DB3D163E8511CAB2160B8` (674156 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107 hashes are superseded, not deleted: initramfs `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes), boot script `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC`. SPI hashes unchanged. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Codex `f909b70` is accepted with repairs and is not installed as-is. 0107R1 keeps restore-before-ask, conflicting confirmation as OBSERVED, removal of `0x88` and Bluetooth setup from gain comparison, removal of mute/knob/channel retests, matching ON/OFF calibration with `saw_on`, the focused remaining-checks menu, recovery comprehensive diagnostics, exit 2 and 4 routing, `invert_x 1`, factory PLAY cache, HPVOL 59, PLAY 30, the 88.88 dB model, HPCOM DTB comparison, and factory button profile/type-1 tables.

Abe clarified that Linux-generated audio has never produced a recognizable sustained cabin tone. Historical hearing answers stay as evidence. Linux speaker audio is not classified as working. Bluetooth music, FM, telephone, volume rotation and speaker settings remain working production features and are not mandatory diagnostic questions.

ADC/GPIO learning is observe-and-log only. A matched Linux media key or decoded MCU event is required. Unsuccessful attempts are logged. Knob tap and knob hold stay separate. FM mixed-tone questions run after gain restore and before `0x83`. Leftover `audio.gain` is recovered independently to DVOL 43, mixer 20 and HPVOL 20. Production gain is unchanged. Raised digital and analog gain are never combined.

Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=76 failed=0`, `PANEL_UI_TESTS passed=31 failed=0`, `PANEL_TESTS_OK`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=426 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `FOCUSED_GAIN_OK`, `GAIN_RECOVER_OK`. Unpacked 12990525 bytes, available RAM 26696 kB. `test_focused_gain.sh` is a stubbed test of the real gain script. It ran on host `sh` and again under packaged ARM BusyBox with qemu. Neither run is a live radio test. Do not install 0107R1 until Abe approves that write. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0107r1-offline.md` and `FEATURE_STATUS_0107.md`.

## 2026-12-29 0107 Factory Gain Comparison

`ZCD7106-20261228-0107` was rebuilt offline with Factory Gain Comparison after an independent review of Codex `07b5a89`. Initramfs `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes). Boot script `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `E4B8B86E1E37AB067D65FE010276D1B54C427BD02E0E4BF8E12B3760B7A8FFCD` (797820 bytes). Packaged panel service `326C417A8D47048FE52D05ED24CE42FBB5F15BE372F95F93FBA51A4EEDDC27EC` (673728 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107 hashes are superseded: initramfs `DD9BBD2A43FB012512F90B171A369116019E6D22D4592C6428C1EDDCC6CEB716` (5555150 bytes), boot script `A90D1FDB5E8E619244C4C7061E8F92D055C5EE5BFCCCEE51FEE14FD9D24831F9`. SPI hashes unchanged. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Factory PLAY cache discovery is substantially correct. Successful analog init writes HPVOL 59, then interface setup reads that hardware volume and replaces the cached PLAY level with 30. Default mapping sends PLAY 30 back to HPVOL 59. The ARM replay uses simulated memory and stubbed dependencies. It does not establish live factory registers. Linux production remains DAC mixer 20, raw DVOL 43, headphone 20. The suniv TLV model is nominal digital -49.88 dB, analog -43.00 dB, combined -92.88 dB against factory replay 0.00 / -4.00 / -4.00 dB. Difference 88.88 dB is a model, not cabin SPL. Saved 0105R2 samples remain preparation `OM_DACA=0xCC068614`, seven direct `0xCCE48414`, one mixer `0xFFE28214`, all `DAC_DPC=0x8002B000`. Production DTB still routes Headphone to HPCOM. Factory method 1 clears HPCOM and COMPTEN. The HPCOM comparison stayed offline and did not change the production DTB.

Settings, Diagnostics, Linux Audio, Factory Gain Comparison runs Bluetooth baseline, Linux reference, progressive digital DVOL 40 through 0 with HPVOL 20, progressive analog HPVOL 22 through 59 with DVOL 43, routing at reference gain, then confirmation. Raised digital and analog gain are never combined. Every step restores DVOL 43 and HPVOL 20. BLIP ONLY stays separate from HEARD. PCM completion is not cabin sound.

Offline validation: `INDEPENDENT_PLAY_CACHE_AUDIT_OK`, `GAIN_CACHE_REPLAY_OK`, `HPCOM_ROUTE_DIFF_OK`, `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=27 failed=0`, `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=75 failed=0`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=423 failed=0`, `PREDEPLOY_0103_OK`. Unpacked 12974679 bytes, available RAM 26696 kB. Do not install 0107 until Abe approves that write. Do not send Abe to the car. See `FEATURE_STATUS_0107.md`, `linux-zcd/docs/zcd7106-0107-offline.md` and `linux-zcd/docs/0107-factory-play-cache.md`.

## 2026-12-29 0107 panel, learning, and day/night

`ZCD7106-20261228-0107` was rebuilt offline with front-panel decode, production button handlers, button learning, optional factory SEL knob mode, headlight classification, automatic day/night, calibration, and diagnostics. Initramfs `DD9BBD2A43FB012512F90B171A369116019E6D22D4592C6428C1EDDCC6CEB716` (5555150 bytes). Boot script `A90D1FDB5E8E619244C4C7061E8F92D055C5EE5BFCCCEE51FEE14FD9D24831F9` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged UI `BF69F8DB73ED33106CCFD612A911690018972C0F1A049039B161D8D9818972F7` (797820 bytes). Packaged panel service `326C417A8D47048FE52D05ED24CE42FBB5F15BE372F95F93FBA51A4EEDDC27EC` (673728 bytes). Streamed player unchanged `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03`. Previous 0107 hashes are superseded: initramfs `FF45E14B74845E9A75DA2DE626DECAD9E723672F16307879F06BDAFA5F6E5FE8` (5237286 bytes), boot script `679F46323D6214651A919FBA11124B0F5A8076EC8A0E34DBC3D6EA3C49B159B8`. SPI hashes unchanged. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Factory profile-zero KEY_IC table `0xE0A03BC0` and type-1 table `0xE0A03940` were re-verified against the SPI backup. Payload byte 0 is table type. `0x10` is press and `0x11` is release. Hold time is press to release. Knob push is not defaulted to index `0x0B`. MODE/HOME/POWER stays unbound until learned. Saved 0103R2, 0104, 0105R2 and 0106 logs still contain no `0x10`/`0x11` events. The factory headlight classifier matches app_root `0xBAB8`. Saved LRADC 39 and 32 remain unconfirmed headlights because knob activity produced similar values. Automatic day/night stays off until calibration succeeds. High beam is not shown. PE2 stays undriven. PE11 stays input-only.

Offline validation: `PANEL_TESTS_OK`, `PANEL_UI_TESTS passed=27 failed=0`, `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=72 failed=0`, `VERIFY_0107_PANEL_OK`, `PACKAGE_TESTS passed=411 failed=0`, `PREDEPLOY_0103_OK`. Do not install 0107 until Abe approves that write. Do not send Abe to the car. See `FEATURE_STATUS_0107.md` and `linux-zcd/docs/zcd7106-0107-offline.md`.

## 2026-12-29 0107 offline package

`ZCD7106-20261228-0107` is prepared offline in `f1c200s-linux-zcd/output/0107`. Initramfs `FF45E14B74845E9A75DA2DE626DECAD9E723672F16307879F06BDAFA5F6E5FE8` (5237286 bytes). Boot script `679F46323D6214651A919FBA11124B0F5A8076EC8A0E34DBC3D6EA3C49B159B8` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Packaged streamed player `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes). Packaged UI `D007D7FDEAFF7E4659D5C5F54737F388559D1A5BCCB9F7BC8BCF2C2EA67E540E` (784404 bytes). Touch calibration is `invert_x 1`. SPI hashes stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. The 0106 package `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` is preserved. The SD card was not written. Last recorded boot magic remains `eGON.BT0`.

Codex `710c097` is partially confirmed and its touch, flicker and FINISH repairs are kept. `e731bd3` is partially confirmed: the streamed player is packaged and Linux cabin audio stays unconfirmed. `d43368c` is partially confirmed: `0x10`/`0x11` stay observe-only, payload byte 0 is table type, and no button is assigned. `6363e49` is partially confirmed and was not integrated as-is. 0107 keeps factory EQ User/Classic/Rock/Pop, hardware rollback, MCU result matching, discovered USB/SD without mounting the boot card, AUX `0x41`, four FM presets, phone-time before a valid MCU clock, logo-controlled splash, camera `show=1`, and 0105R2 PE11 evidence. Automatic reverse, panel buttons, LRADC headlights and Linux speaker audio remain unconfirmed. Offline validation: `UI_TESTS passed=84 failed=0`, `UI_0107_TESTS passed=72 failed=0`, `PACKAGE_TESTS passed=411 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not install 0107 until Abe approves that write. Do not repeat 0105R2 or the unchanged 0106 AUDIO test. See `linux-zcd/docs/zcd7106-0107-offline.md`.


## 2026-12-28 0106 return

The radio booted `ZCD7106-20261228-0106`. Read-only return at 11:24 PM ET: p2 stayed `EC6F75241AE9940AE5459EDFACACD1B94ADC27EFD18875A03324348F2BA6A623`, FAT boot script stayed `154027CC4C5E9493C217B40CC67042BFBE6FB61FD87A5C1F71325F938A35D449`, p3 is now `A086C99F65087B59E6AB5AE6880F9E3EB71B1CBF5C0F8BEDCC5B6E7657DEEB77`. Boot magic `eGON.BT0`. The 0106 results directory holds only a partial `ram-init.log` with the two p3 mount lines and no splash, menu-exit or sync line. Production UI logs stayed in RAM because the session did not finish cleanly. New `zcd-ui/prefs.conf` records `volume=16` and `source=Bluetooth`, which the UI writes after a tap or knob change. Videos show the Highlander home screen, working volume knob, Bluetooth connected with sound, delayed touch, a stuck Bluetooth Confirm dialog, and no reverse camera. The Toyota splash is not in the clips. Clock and date read 8:08 AM TUE, JAN 7. Do not rewrite the card. Do not repeat 0105R2. See `linux-zcd/docs/zcd7106-0106-return.md`.

## 2026-12-28 authorized 0106 install

Abe asked for an independent 0106 review and installation while Codex was unavailable. Independent review of PR 38 at `65bbcd0` found one blocking reverse-camera defect: the production UI redrew the Camera menu over `/dev/fb0` every 80 ms while PE11 stayed low. That repair keeps the camera on the framebuffer during reverse, restarts the preview if the child exits, and keeps the saved PE11 mux and pull until restore succeeds. PE11 is never driven. MCU commands stay on the 0103 profile. Ordinary volume stays at 20. Gain was not raised. PR 38 was not merged.

The installed package is `ZCD7106-20261228-0106`. Initramfs `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` (5225051 bytes). Boot script `154027CC4C5E9493C217B40CC67042BFBE6FB61FD87A5C1F71325F938A35D449` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `EB33534F2AA797C99596B136294FE85F461C3F6959AE40515F05E3E2EE12EFF6`. Precheck p3 `9CD05E97E8B4F2B7B9167B1314183C149CAF3D7A48A7F533CC08E4610A3C5B35` holds the 0105R2 logs and was preserved. Backups are in `output/0106-deploy`. The write completed at 11:13 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `EC6F75241AE9940AE5459EDFACACD1B94ADC27EFD18875A03324348F2BA6A623`. p3 unchanged. Boot magic `eGON.BT0`. Live flag and build ID `ZCD7106-20261228-0106`. All 24 packaged hashes matched. 0105R2 is kept on p2 as `zcd-0105R2.cpio.gz` and `zcd-0105R2.flag`. Earlier packages, p3 logs, kernel and recovery DTBs were preserved. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected at 11:14 PM ET. The radio has not booted 0106. Do not repeat 0105R2. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0106-live.md`.

## 2026-12-28 0105R2 return and 0106 PE11 reverse

The radio booted `ZCD7106-20261228-0105R2`. Read-only return at 10:10 PM ET: p2 stayed `EB33534F2AA797C99596B136294FE85F461C3F6959AE40515F05E3E2EE12EFF6`, p3 is now `9CD05E97E8B4F2B7B9167B1314183C149CAF3D7A48A7F533CC08E4610A3C5B35`. Boot magic was unread because `PhysicalDrive1` access was denied. The session ran about 36 minutes and FINISH was confirmed. Live camera saw 318 frames. PE11 was claimed as a pulled-up input and recorded low in Reverse and high again in Park. Parking lines stayed fixed. SIGNAL MONITOR recorded `angle=none`. The repaired Linux player reached RUNNING and drain OK. HEARD count is 0. MEDIA, MIXER and LONG were BLIP ONLY. LOUDNESS was NOT HEARD. PRE FAILED because the 3-second clip can end during the post-unmute hold. MCU transmits were `0x83` and `0x84` only. USB reported no devices. Do not repeat this 0105R2 session. See `linux-zcd/docs/zcd7106-0105r2-return.md`.

`ZCD7106-20261228-0106` was rebuilt offline so the production UI claims PE11 as that same pulled-up reverse input, shows the camera while PE11 stays low, and restores the saved mux and pull afterward. PE11 is never driven. Initramfs `1C24CF2DF78159A50EA0DC1C900CF3F3BF4D618E6937A5730603476E50EA0640` (5225412 bytes). Boot script `665670F0269A967F2D14E5F7C4C9F7C3C900283245B452D2EFF56D0DC1277F42` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Previous 0106 hashes are superseded: initramfs `EB98D9D2ABF19352C0AC2469F92ECFF8572A20C7AE739BA3A120970F3842C912` (5218745 bytes), boot script `3DEF37BD46B715068ABFE1F3B3A4EE24FAA004E05AD5904AE10FB45BF398B79F`. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. SPI hashes unchanged. The SD card was not accessed for this rebuild. Offline validation: `UI_TESTS passed=81 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 0106 Bugbot follow-up

`ZCD7106-20261228-0106` was rebuilt offline after Bugbot review of PR 38 at `55b7c3f`. Initramfs `EB98D9D2ABF19352C0AC2469F92ECFF8572A20C7AE739BA3A120970F3842C912` (5218745 bytes). Boot script `3DEF37BD46B715068ABFE1F3B3A4EE24FAA004E05AD5904AE10FB45BF398B79F` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). Six Bugbot findings were already repaired in `55b7c3f`. This rebuild applies call volume on call pages, adopts tuner frequency after seek and scan, requires a one-shot Bluetooth confirm when MCU evidence is stale, and caches home artwork. Previous 0106 hashes are superseded: initramfs `0AF7057D2623F25481526A2677F0E07961065E2E245DE1D7F37CC890C5CDDFFB` (5217812 bytes), boot script `35E3EC4915F23C92605F4A45299F3A5238059C29529EE1FC11DCA662FE985F09`. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. SPI hashes unchanged. The SD card was not accessed. Offline validation: `UI_TESTS passed=74 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 0106 Codex review repairs

`ZCD7106-20261228-0106` was rebuilt offline after Codex review of PR 38. Initramfs `0AF7057D2623F25481526A2677F0E07961065E2E245DE1D7F37CC890C5CDDFFB` (5217812 bytes). Boot script `35E3EC4915F23C92605F4A45299F3A5238059C29529EE1FC11DCA662FE985F09` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). The rebuild opens FM and Bluetooth routes, restores speaker attenuation on unmute, transfers MCU ownership around diagnostics, restarts production input helpers, opens the telephone route on answer, keeps the knob watcher alive, follows call-state screens, and loads the camera wrapper before preview. Previous 0106 hashes are superseded: initramfs `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes), boot script `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB`. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. SPI hashes unchanged. The SD card was not accessed. Offline validation: `UI_TESTS passed=70 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 0106 Highlander production interface

`ZCD7106-20261228-0106` is prepared offline in `f1c200s-linux-zcd/output/0106`. Initramfs `46776F5DC24E4B1C20006BD6E178E4ED6407AFF594DA09C07E5099A4F0ADC53B` (5217319 bytes). Boot script `17C4F86394D2F98864829397C1F9853AE03C305B7AC33DF0B0EAE98BF5DA7FFB` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes). Startup draws the factory Toyota splash, then the native 800x480 Highlander home screen. Settings, Diagnostics opens the packaged 0105R2 diagnostic and RETURN TO HOME. Missing UI or `/etc/zcd-ui-diag` falls back to diagnostics. The MCU service remains the exclusive UART2 owner. Latest physical return remains 0104. 0105R2 was installed and ejected at 8:17 PM ET; no newer radio return was present. 0105R2 initramfs remains `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52`. The SD card was not accessed. Offline validation: `UI_TESTS passed=56 failed=0`, `PACKAGE_TESTS passed=410 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`. Do not write the card until Codex review and a later write approval. See `linux-zcd/docs/zcd7106-0106-offline.md`.

## 2026-12-28 authorized 0105R2 install

Abe authorized installation of the exact reviewed `ZCD7106-20261228-0105R2` build from commit `2b471b3`, merged as `d0e4402`. Codex review passed. The artifacts in `output/0105r2` were unchanged. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). Boot script `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`. Precheck p3 `4A7ACE9E3DED3E10FEEB141D297F6FF164F94597048823A4012084369FFD6151` holds a later 0104 key-off boot and was preserved. Backups are in `output/0105r2-deploy`. The write completed at 8:12 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `EB33534F2AA797C99596B136294FE85F461C3F6959AE40515F05E3E2EE12EFF6`. p3 unchanged. Boot magic `eGON.BT0`. Live flag and build ID `ZCD7106-20261228-0105R2`. All 22 packaged hashes matched, and the splash, Highlander preset, CAMERA & STEERING menu, repaired audio player, live configuration, consent and STOP protections were verified. 0104 is kept on p2 as `zcd-0104.cpio.gz` and `zcd-0104.flag`. Earlier packages, p3 logs, kernel and recovery DTBs were preserved. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected. The radio has not booted 0105R2. Do not repeat 0104. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0105r2-live.md`.

## 2026-12-28 0105R2 CAMERA & STEERING diagnostic

`ZCD7106-20261228-0105R2` is prepared offline in `f1c200s-linux-zcd/output/0105r2`. Initramfs `CE2276E320672731B1B9FF83D353D72370463449754E315BBA3841B5492B6E52` (4189713 bytes). Boot script `21F2BE2BAA9C9F41C6A8AC2ABB2BBE6D858E0638C63D034FD442A1AD7366A3DC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It adds a CAMERA & STEERING menu to 0105R1 and keeps the existing 0105 work. The 0104, 0105 and 0105R1 outputs are unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R2. Offline validation passed: `PACKAGE_TESTS passed=415 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `AUDIT_0105R2_OK`.

CAMERA & STEERING opens from a camera icon on the main menu. It offers live camera, automatic reverse on PE11, the existing reverse input test, hands-free repeated steering cycles in Park and Reverse, a combined test, a live signal monitor, results and review, manual factory comparison entry, an original-radio checklist and the existing remote button test. Camera movement is a numeric luma difference computed in memory. No images are saved, no MCU command is sent by these tests and no steering angle or guidelines are generated. Direction stays unknown without evidence repeated in both cycles.

PE11 is unclaimed in the 12 MHz device tree. The new tests share the `r_pe11` input-only setup with pull-up and restore the saved mux and pull on every exit. PE11 is never driven.

Codex `8ba1116`, `7569f6f`, `df9f37c` and `ba94e08` were confirmed against the SPI backup, and `audit_sd_logo.py` printed `SD_LOGO_STATIC_OK`. The factory configuration loader reads only internal `d:\app_config.bin`. Wallpaper is a separate setting at group 0 `+0x14`. Hot insertion can start the `ePDKv100.img` updater. No manufacturer-specific vehicle settings were found beyond the artwork. The logo menu password check is at `app_root` `0x82F70`. The local kit's `bg_default6.bgd` matches SPI and only its preset JSON is committed.

Do not stage update images, `config.bin`, `app_config.bin` or `setting.bin`. Do not write the card until a later write is approved. The Highlander production UI stays separate. See `linux-zcd/docs/zcd7106-0105r2-offline.md`.

## 2026-12-28 0105R1 Toyota splash and factory configuration audit

`ZCD7106-20261228-0105R1` is prepared offline in `f1c200s-linux-zcd/output/0105r1`. Initramfs `475BFF41F963717BA9CF971F69D04A62479940CECF6036C8C0E0F10B29D597E8` (4171632 bytes). Boot script `24E0BAF0EF5D8F1832751B5A9E974B70CE00858DEAABAE9C26C86463E1CEA3D9` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). It keeps all 0105 diagnostic work and adds the Toyota startup splash; the 0105 output is unchanged. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105R1. Offline validation passed: `PACKAGE_TESTS passed=351 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Toyota splash: factory `apps/bg_default6.bgd` is AZ10-compressed 800x480 planar YCbCr 4:4:4 artwork. `tools/audio/extract_toyota_splash.py` converts it to a local `zcd-splash.zsp`. `zcd-ram-init` shows `/usr/share/zcd/splash.zsp` when a local build embedded it, otherwise `zcd-splash.zsp` from the FAT root, and falls back to the stage banner when neither is valid. There is no added delay, and the next diagnostic screen replaces it. The artwork stays out of git and GitHub; the local 0105R1 initramfs contains it.

Factory logos: `logo_cnt=1` limits the logo menu to MP5 and ENTER although 28 backgrounds exist. The logo menu password check is at `app_root` `0x82F70`. No supported external configuration or user menu exposes the other logos without changing internal SPI. Logo selection has no recovered link to steering, MCU, vehicle, reverse or camera configuration.

Configuration audit: all 59 application keys match `app_config.fex`; `output_format` and `PowerOffLogo` have no consumer. `panel_key=0` is one of 26 profiles. MODE, HOME, PREVIOUS, NEXT and the knobs have factory handlers, and no GPIO is configured for a knob push. No vehicle profile, steering-angle input, guideline renderer or CAN section exists. The factory USB phone link is mirroring and AUX2 and `app_test` are uncalled. The full table of used, disabled and unused settings is in `linux-zcd/docs/zcd7106-0105r1-offline.md`.

0105R1 adds no MCU command and no hardware write. Do not write the card until a later write is approved. The unchanged 0104 tests should not be repeated. See `linux-zcd/docs/zcd7106-0105r1-offline.md`.

## 2026-12-28 0105 offline package

`ZCD7106-20261228-0105` is prepared offline in `f1c200s-linux-zcd/output/0105`. Initramfs `09D11BF7DEE116C8B02C1BFCDF496E264104E3120780B5824E6FAE3C1FFA26AF` (4119035 bytes). Boot script `053E083B683994117033F89EE369EF4D7AD2749DDD79DA331DA43C2E82DFF627` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). The inner filenames keep their 0103 names. The SD card was not accessed or written and still holds 0104. Last recorded boot magic `eGON.BT0`. The radio has not booted 0105. Offline validation passed: `PACKAGE_TESTS passed=348 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`.

Real hardware requirement: 0105 executes the actual supported hardware operations on the radio. Offline simulation and mocked tests are for development validation only. The diagnostic image must not substitute simulated results, artificial playback, fake device states or hardcoded PASS results. Verified hardware functions should become reusable drivers and services that Codex's Highlander production interface can call. The Highlander UI stays separate for now. The final objective is a fully functional replacement head-unit operating system on this physical 7023B, including genuine Android Auto, Waze, Bluetooth, telephone, FM, camera, audio and vehicle controls.

Audio: Codex's PCM repair `402da3b`, BACK repair `c707423` and the mixer repairs are included. The ten 0104 playback attempts never reached active playback and are not hearing tests. Both mixer paths are corrected and every run verifies its running codec registers and PCM pointers. `f_daconfm` is now the AUDIO ISOLATION sequence A to I. Factory `audio.drv` clears DVOL to 0 when PLAY opens and maps saved PLAY volume 57 to HPVOL 59, while UI volume is applied on the AuxDevice. Linux had applied the UI start value 20 to both codec stages. Ordinary 0105 playback stays at DVOL 43 and HPVOL 20. The optional consented comparison raises only the DAC digital gain through DVOL 40, 32, 24, 16, 8 and 0, keeps HPVOL 20 and restores DVOL 43 after every step. Linux cabin audio remains unheard.

Front panel: factory `key_para.panel_key=0` selects profile 0 at KEY_IC `0xE0A03BC0`, indexed by MCU receive `0x10` and `0x11` payload byte 5. 0104 recorded no dedicated panel button events. 0105 records an idle baseline and three guided presses per button on one timeline across MCU, Linux input, GPIO, LRADC and touch. Panel tests are observe-only.

Other: `r_pe11` sets only PE11 as a pulled-up input and restores it. The camera renderer draws rows in cached memory. `v_lights` decodes the factory LRADC headlight state. `f_station` and `f_scan` add consented factory FM tuning and scanning with the new `zcd-fm-tuner`; the verified 106.7 helper is unchanged. The verified speaker mapping `0x80` front left, `0xA0` front right, `0xC0` rear left and `0xE0` rear right is packaged.

Codex review: `625e7a3` integrated; `86b21cd` measurements confirmed, with `0x6D10` reading `DAC_DPC` and `0x6D14` enabling the DAC; `bb8a3f8` UI preview reviewed only and not integrated.

The gain comparison, PE11 and new FM tuner writes need review and approval before installation. No new MCU command is added. Do not write the card until a later write is approved. Do not repeat the unchanged 0103R2 or 0104 tests. See `linux-zcd/docs/zcd7106-0105-offline.md`.

## 2026-12-28 0104 return

The radio booted `ZCD7106-20261228-0104` once in the 2007 Toyota Highlander. Initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes). Read-only return: p2 unchanged `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`, p3 now `4CA64397DB937407AD54998A6364878B043E737B2D222FB74C6A3BB9F5503C2B`, boot magic `eGON.BT0`. FINISH saved the results.

Abe confirmed the speaker channels: `0x80` front left, `0xA0` front right, `0xC0` rear left, `0xE0` rear right. Speaker, volume, tone and EQ checks passed. Bluetooth reconnection, metadata and navigation audio passed. Incoming calls, reject `0x86`, answer `0x87`, two-way call audio on the Bluetooth route with `0x84`, transfer `0x93` and end `0x85` passed. FM was heard. The color camera worked and its embedded guidelines stayed fixed in the stationary steering test. No steering or reverse signal was found; PE11 stays in mux 7. The knob's rotation was recorded. Knob push and the panel buttons recorded no dedicated events. LRADC moved between 39 and 32 during the headlights test, which remains a candidate. All 102 MCU commands were within the approved set.

All ten Linux playback tests failed before reaching active playback. The likely cause is tinyalsa 2.0.0 resetting the ALSA application pointer on each 1024-frame write. This adds no new cabin sound evidence, and the 0103R2 Linux cabin tone FAIL stands. Do not repeat the unchanged 0104 package. Repair the player before another Linux playback test. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-return.md`.

## 2026-12-28 authorized 0104 install

Abe authorized installation of the reviewed `ZCD7106-20261228-0104` build from commit `863b612`. The reviewed artifacts were unchanged. Initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes). Boot script `0CA110137932C811071ED8AEA8E8420BDBB5FD83F194EF0EFA8DD85706A45F13` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6`. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `CFD62501621261AFC88E36840B45447D4621AA91F9F70DE6E48D4E5959A92BE0`, p3 `46B48BB7CE2FC8EA882D53F321DA58DA9A6A8D1F6B6535B70CFDCC69BDDD2B41`. The write completed at 3:31 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `D9E5E9D912727B7A19BABE6BFFF2E1227CEFCB0A10ABD52C95331E07152C715C`. p3 unchanged. Boot magic `eGON.BT0`. Live flag `ZCD7106-20261228-0104`. All 18 packaged hashes matched and all 77 full stages are present. 0103R2 is kept on p2 as `zcd-0103R2.cpio.gz` and `zcd-0103R2.flag`. Earlier packages, p3 logs, kernel and recovery DTBs were preserved. Approved MCU commands remain `0x83` `0x84` `0x85` `0x86` `0x87` `0x88` `0x8A` `0x8B` `0x8C` `0x90` `0x91` `0x93` with the existing stage, call-state, consent and STOP checks. The known RESUME history issue is present in the installed package. The revised package in `output/0104-resume-fix` was not installed. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected. The radio has not booted 0104. Do not repeat 0103R2. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-live.md`.

## 2026-12-28 0104 Codex approval and RESUME correction

Vehicle: 2007 Toyota Highlander.

Codex independently approved 0104 source commit `863b612` for installation after 285/285 package tests including saved capture replay, 12/12 steering and camera tests and 11/11 audio player tests. Abe authorized that exact package. Approved `ZCD7106-20261228-0104` in `output/0104`: initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes), boot script `0CA110137932C811071ED8AEA8E8420BDBB5FD83F194EF0EFA8DD85706A45F13` (19295 bytes), boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6`.

Known issue in the approved package: RESUME after a reboot skips earlier completed tests but does not carry their records into the new boot's history, so a later boot offers those completed tests again. Earlier results remain in the `-prev-N` directories. A fresh single session is unaffected.

A correction was built before the installation request arrived. It is kept separately in `output/0104-resume-fix` for Codex review: initramfs `5160D6DE16F236433B16A19D7F8156DD88BF8137362F458B7D346A9A172274CB` (4098458 bytes), boot script `B8ADD4DF69A98FED3B98BFA97DE24CEAA5A2D00A208F55D71CF689F50AF287C3` (19295 bytes), `PACKAGE_TESTS passed=280 failed=0`. Installation is on hold until Abe chooses which package to install. Card not accessed and boot magic unread. No live hardware transmission.

## 2026-12-28 0104 telephone switching, speakers and resume

The silent 0103R2 call followed a STOP of `a_long`: cleanup `0x83` at 25:38, audio shutdown at 25:40, outgoing call at 25:42, conversation at 25:43 and call end at 26:26. No route or unmute followed. Factory `app_root` handles calls automatically: it clears mute, closes the current application, opens `app_bt` on source `0x50` and restores the previous application after the call. No host microphone route was found for calls.

0104 adds call scenarios during Bluetooth, FM, Linux audio, no audio and user mute, an outgoing call from the phone, two-way audio transfer and optional automatic call handling on the main menu and between tests. The previous source, volume and mute state are restored. Cleanup mute is lifted for a call. Intentional user mute is kept and STOP disables automatic handling. Both audio directions, music pause and resume, and caller number and name are asked separately.

Bluetooth: all ten non-play 0103R2 stages ended PASS and music was HEARD. Automatic connection is owner-reported, with the first MCU state already connected at 24.3 seconds. `b_auto` checks reconnection without manual selection. Candidate fields are `0x30` title, `0x31` artist, `0x32` album, `0x33` duration and `0x34` position, each confirmed separately in `b_meta`. `b_nav` records six navigation answers.

Speakers: Bluetooth music keeps playing through ten speaker settings. Expected locations come from the factory balance pad and are unverified. `speaker-channels.conf` saves the confirmed mapping. AuxDevice volume now spans the factory 0 to 39, starts at 20 and returns to 20. Codec gain stays at 20. Bass, treble, balance, fade, loudness and the four factory EQ presets are compared. Loudness is derived from base `0x50`, `0x42` or `0x49`.

`evidence.tsv` separates software commands, hardware responses and user answers. Progress is saved after every test and RESUME skips completed tests.

`ZCD7106-20261228-0104` in `output/0104`: initramfs `A2F18A6DF8195F106CE850B1DE0B34B77D65BCB06EDDD731344B12B9E10F93EE` (4097710 bytes), boot script `0CA110137932C811071ED8AEA8E8420BDBB5FD83F194EF0EFA8DD85706A45F13` (19295 bytes), boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes), init `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F`. These supersede the 0104 hashes below. `PACKAGE_TESTS passed=279 failed=0`. `EQ_0104_OK`. SPI hashes unchanged. Card not accessed and boot magic unread. No live hardware transmission. Abe has not seen this build. Do not repeat 0103R2. Codex should review this package before the next deployment. Do not write the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-offline.md`.

## 2026-12-28 0104 Bluetooth speakers, EQ and call route

Codex PR #25 and PR #26 findings from `linux-zcd/docs/0103R2-verified-status.md` are integrated into 0104. Loudness is derived from the unmodified Bluetooth source `0x50`, giving `0x50` on and `0x54` off. `zcd-aux plan-mod` refuses modified sources. Codec gain is held at 20 and only AuxDevice volume follows the request. The factory range is 0 to 39 and the diagnostic ceiling stays 20.

The new SPEAKERS AND EQ section uses Bluetooth music for four corner channels, balance and fade pairs, volume, bass, treble, loudness and the factory EQ presets Classic (+3, +1), Rock (+4, +6) and Pop (0, +4). Settings return to neutral after each test. The Linux-tone speaker steps were removed.

Factory `app_bt` uses source `0x50` and unmutes during calls. `p_audio` opens that route explicitly, logs route, volume and mute, and asks separately about the phone output, hearing the caller and being heard. Bluetooth controls that passed on 0103R2 and optional phone tests stay in their menus. A navigation voice test was added. Remote buttons remain optional and separate from the steering-angle test.

`ZCD7106-20261228-0104` in `output/0104`: initramfs `E3C7F357E628E914FAF6A5BF789EECEC1BF9D71BE7310872A1D01DD6242C62A8` (4086120 bytes), boot script `904BDEF2C2B4A7B418C09B3A77D65D769A1D56A9B19ECC2812333777E350EFC7` (19295 bytes), boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes), init `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F`. These supersede the 0104 hashes below. `PACKAGE_TESTS passed=232 failed=0`. `EQ_0104_OK`. SPI hashes unchanged. Card not accessed and boot magic unread. No live hardware transmission. Abe has not seen this build. Do not repeat 0103R2. Do not write the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-offline.md`.

## 2026-12-28 0104 steering angle and parking guidelines

Abe's vehicle has no steering-wheel buttons. Codex `c3fe4ab` was confirmed against the SPI backup and the 0103R2 logs. Factory `app_videoin` shows the TVD camera with a "Reversing" label, opened from desktop `reverse_det` on PE11. No guideline renderer, guideline graphic, steering-angle calculation or CAN support was found in the factory host firmware. Guidelines are most likely embedded in the incoming video. That remains a hypothesis.

0104 now shows full-color NV12 video with a grayscale fallback and replaces the wheel-button prompts in the full sequence with a 12-stage stationary STEERING ANGLE AND PARKING GUIDELINES test in park and reverse. Signals are recorded read-only with monotonic timestamps and summarized in `angle-report.txt`. Wheel buttons remain an optional menu. Camera snapshots need explicit permission and stay off git.

`ZCD7106-20261228-0104` in `output/0104`: initramfs `2DDFC4E19CC4BE8DFB3DC987645272660F2082ED9E0AFF259EF1AFEBDAFAC397` (4084086 bytes), boot script `19D59C920266E7E0BF80E56C4BC253FA518C34D914CDE8CB13C7DAFE7EBDC788` (19295 bytes), boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes), init `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F`. These supersede the pre-steering 0104 hashes below. `PACKAGE_TESTS passed=196 failed=0`. `REVERSE_0104_OK`. SPI hashes unchanged. Card not accessed and boot magic unread. Abe has not seen this build. Codex review is pending before installation. Do not write the card until a later write is approved. See `linux-zcd/docs/zcd7106-0104-offline.md`.
## 2026-12-28 0104 offline media path

Independent check of Codex `7057d0b` confirmed the saved 0103R2 play logs. Eleven player logs completed with `drain=OK`. Four repeats XRUNed at a 96000-frame WAV boundary: `a_pre`, `a_mute` and `a_knob` accepted 96000 frames, and `a_vol` accepted 192000. `a_long` became active, accepted 41990 frames, and STOP ended it with `xruns=0`. The earlier sentence that the sustained tone never started is wrong. Bluetooth music and FM 106.7 were HEARD. Completed Linux tones stayed NOT HEARD after factory media `0x49`/`0x4D`, MCU `0x84`, volume 20 and a clean drain. ALSA completion is not electrical proof.

0104 is prepared offline as `ZCD7106-20261228-0104` in `output/0104`. Initramfs `E3F55C5E202A9F244E29D166958C36A5E76BB2821BD5AB622F35F8A7FCC16C65` (4022659 bytes). Boot script `49E83DE070ED905E966BFA0819090A5E5323A4139AB4FD24735F2647AD6D83BF` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Init `5E5B5644F192DA38A859EE02E416FBBF1F0379446BF30026FBBDFE19B879976F`. The player now streams period chunks and wraps the WAV without a boundary gap. STOP after ACTIVE is classified as STOP. `f_daconfm` keeps the heard FM path and adds the Linux DAC. Front panel and telephone remain unfinished. `PACKAGE_TESTS passed=170 failed=0`. SPI hashes unchanged. Card not accessed. Volume 20. PE2 observe-only. Do not repeat 0103R2. Do not write the card until a later write is approved. Do not send Abe to the car. Linux cabin tone FAIL stands. See `linux-zcd/docs/zcd7106-0104-offline.md`.
## 2026-12-28 0103R2 return

Read-only return after the 0103R2 radio boot. The card was not written. p2 unchanged `CFD62501621261AFC88E36840B45447D4621AA91F9F70DE6E48D4E5959A92BE0`. p3 `46B48BB7CE2FC8EA882D53F321DA58DA9A6A8D1F6B6535B70CFDCC69BDDD2B41`. Boot magic unread. FAT script `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF`. SPI hashes unchanged. Earlier result directories remain. Bluetooth music HEARD with factory restore plus `0x84`. FM 106.7 HEARD rssi=101 stereo=1. Linux tones that completed were NOT HEARD with `drain=OK`. Camera preview PASS. USB detected `22d9:2765`. Front panel and telephone were not run. Steering was skipped with 0 events. MCU TX `0x83` 65, `0x84` 32, `0x88` 4, `0x8A` 1, `0x8B` 2. No telephone command. Volume 20. PE2 stayed data 0. Sensitive capture was allowed; those private files stay off git. FINISH save OK. Linux cabin tone FAIL stands. Do not repeat this session. Do not rewrite the card. See `linux-zcd/docs/zcd7106-0103-return.md`.
## 2026-12-28 authorized 0103R2 install

Abe authorized installation of the reviewed ZCD7106-20261228-0103R2 build. The reviewed artifacts were unchanged. Initramfs `4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436` (4022452 bytes). Boot script `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF` (19295 bytes). Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`, p3 `20F7CB9A830048C1154B28D515887CDCFD1DA630FF6BEB0B78B35E33F7A81507`. A first elevated attempt wrote nothing because the install log was locked. The completed write was at 12:08 PM ET. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `CFD62501621261AFC88E36840B45447D4621AA91F9F70DE6E48D4E5959A92BE0`. p3 unchanged. Boot magic `eGON.BT0`. Live flag `ZCD7106-20261228-0103R2`. All 18 packaged hashes matched. START FULL TEST includes MCU, Bluetooth, audio, FM, front panel, steering, camera, vehicle inputs, USB, telephone, review and optional key-off. Approved MCU commands remain `0x83` `0x84` `0x85` `0x86` `0x87` `0x88` `0x8A` `0x8B` `0x8C` `0x90` `0x91` `0x93` with the existing stage, call-state, consent and STOP checks. Earlier 0089 through 0102 packages and p3 logs were preserved. Kernel, 12 MHz DTB and recovery DTBs unchanged. Gain stayed at volume 20. PE2 stayed observe-only. SPI and MCU firmware were not written. SPI hashes unchanged. Card safely ejected. Radio test not run. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO blip FAIL stands. Do not repeat 0102. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0103-live.md`.
## 2026-12-28 0103R2 offline repair

Codex `1302a57` accepted the main 0103R1 repairs and found four more issues. 0103R2 honors STOP during camera preview and other helpers, validates the `0x15` call heartbeat, separates Bluetooth confidence from UART liveness, and blanks sensitive raw UART payloads unless `m_raw` is allowed. Saved 0100 has 20 incoming-call `04 02` reports and 52 `0x15` reports under that state. Build `ZCD7106-20261228-0103R2` in `output/0103R2`. Initramfs `4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436` (4022452 bytes). Boot script `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Init `129278BAB9A44C4A6CAFEB7A969B7060ED293FE170021DDB5F6CACD5CF821976`. `PACKAGE_TESTS passed=174 failed=0`. SPI hashes unchanged. Card not accessed, so boot magic was not read. Abe has not seen this build. Do not write the card until Codex reviews 0103R2 and Abe approves that write. Do not send Abe to the car. Do not repeat 0102. See `linux-zcd/docs/zcd7106-0103-offline.md`.

## 2026-12-28 0103R1 repair after Codex review

Codex `4b7a2c8` rejected 0103. Every finding was reproduced and accepted. Repaired build `ZCD7106-20261228-0103R1` in `output/0103R1`. Initramfs `B6973B2991256F3E990DEC978D20FBC6C7CA6545127EDE8BF885D6B275EC1D85` (4020944 bytes). Boot script `19A465E2702792CD51D2639FFD6250C9871EC6E398EE3FDF4641B5108518401A` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Init `ECF81B0BE59011E8DB405370DBA0FBD84A8AA44715B86B421795CEE19137BD01`. The live marker is exact, media and FM keep their factory routes while unmuted, STOP and SKIP stop hardware actions, and TX needs an active stage. Runtime TX: `0x83` `0x84` `0x85` `0x86` `0x87` `0x88` `0x8A` `0x8B` `0x8C` `0x90` `0x91` `0x93`. Call, keypad, phonebook and history commands need one-shot consent. `0x8D` and `0x8F` are closed. `PACKAGE_TESTS passed=145 failed=0`. `RUN_0103_OFFLINE_OK`. SPI hashes unchanged. Card not accessed, so boot magic was not read. Abe has not seen this build. Do not write the card until Codex reviews 0103R1 and Abe approves that write. Do not send Abe to the car. Do not repeat 0102. See `linux-zcd/docs/zcd7106-0103-offline.md`.

## 2026-12-28 0103 offline comprehensive diagnostic

0103 is prepared offline as a comprehensive factory hardware integration and validation diagnostic. Build `ZCD7106-20261228-0103`. Initramfs `B26FCB0B186A152064276A081900945DD66109889C3DE440058312B9087C7405` (5070902 bytes). Boot script `18B2C0F20E5B499282676CC95082B3515B9AB04761B52058A8081596A5D6E2EC` (19295 bytes). Boot command `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes). Init `5360FA8AAC4126A13FD3A698E54ED1196A5B0B856EE0A408425F07A4949D289A`. All 64 MCU entries are classified. Proposed later live TX: `0x83` `0x84` `0x85` `0x86` `0x87` `0x88` `0x8A` `0x8B` `0x93`. Optional only if Abe selects: `0x8C` `0x8D` `0x8F` `0x90` `0x91`. `0x9F` stays closed. SPI hashes unchanged. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO blip FAIL stands. Android Auto projection is not in the diagnostic initramfs. `RUN_0103_OFFLINE_OK`. `PREDEPLOY_0103_OK`. Card not written. Do not send Abe to the car. Do not repeat 0102. Codex reviews this package before any card write. See `linux-zcd/docs/zcd7106-0103-offline.md`.

## 2026-12-28 remaining MCU research

Remaining research against this radio's SPI backup, extracted factory firmware, saved 0102 logs and public sources closed the recovered slot-`0x620` and desktop `D00C` caller lists. Factory EQ and Loud stay on AuxDevice, not MCU `0xB9`. AuxDevice jump recount with ARM PC+8 matches desktop ioctl 1 and ioctl 4. No public V129.49 UART dictionary was found. Nearby dumps, JieLi HSC025A, FYT/Canbox and ElektrodaBot MCU claims stay unmatched. PR 20 merge was refused on this machine. Inventory coverage stays 64. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO still only blipped. Offline only. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card. See `linux-zcd/docs/zcd7106-remaining-mcu-research.md`.

## 2026-12-27 independent MCU progress review

Independent review of Codex `95ff11e` and `d7356b4` confirmed factory Bluetooth `0x85`–`0x93`, including `0x8A` next and `0x8B` previous. `0x8C` is the keypad character send while panel ID is 7. Panel ID and local display status remain separate. RX `0x14` mapping and RX `0x16`/`0x17` Dialed/Received/Missed lists match the factory code. Steering settings send previously omitted `0x9C` and `0x9E`. Inventory coverage is now 64 direction-specific entries. See `linux-zcd/docs/MCU_PROGRESS.md` and `linux-zcd/docs/zcd7106-bt-linux-audio-compare.md`. 0102 Bluetooth restore plus `0x84` remains the heard baseline. Linux AUDIO still only blipped. Offline only. Do not repeat 0102. Do not send `0x9C`, `0x9E` or `0xB9`. Do not write the card.

## 2026-12-27 independent MCU UART inventory

Independent review of Codex `95b8bb6` confirmed UART_COM V7.33 host `0xB9` as an ioctl 17 builder. No recovered UART_COM caller issues ioctl 17. Desktop ioctl 17 is radio send. orange.mod ioctl 17 is display. Do not guess EQ gains. Do not send `0xB9`. Authoritative table: `linux-zcd/docs/MCU_UART_V733.md`. Offline only. Do not repeat 0102. Do not rewrite the card.

## 2026-12-27 0102 return

Read-only return after the 0102 radio boot. Disk 0 and Disk 1 confirmed. Card not written. p2 unchanged `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. p3 `20F7CB9A830048C1154B28D515887CDCFD1DA630FF6BEB0B78B35E33F7A81507`. Boot magic unread. FAT script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. SPI hashes unchanged.

Abe reported hearing music, and a small AUDIO blip with no real tone. Bluetooth: factory restore without `0x84` NOT HEARD; raw restore without `0x84` NOT HEARD; factory restore plus MCU `0x84` HEARD; winner `factory-mcu`. First confirmed Linux-boot cabin music. AUDIO tap HEARD is preserved separately from Abe’s later blip report. Player accepted 96000 frames and recorded `drain=OK`. Source `0x49` acknowledged. Volume 20. Sustained Linux AUDIO tone FAIL stands. FM reception PASS rssi=98 stereo=1. Abe tapped FM SKIP. Cabin UNKNOWN. MCU TX 14 complete allowlisted `0x83`/`0x84` writes. PE2 stayed mux 7 data 0. Gain stayed 20. FINISH and SD SAVE OK. Do not repeat 0102. Do not rewrite the card. Do not raise gain. See `linux-zcd/docs/zcd7106-0102-return.md`.

## 2026-12-27 authorized 0102 install

Abe authorized installation of the verified 0102 diagnostic. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system. Precheck p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`, p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Wrote p2 at offset 8912896, size 536870912, and FAT `f1c-boot.scr`. Readback and live p2 `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. p3 unchanged. Boot magic `eGON.BT0`. Live initramfs `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35` (5045945 bytes). Live menu `E4D0C60120A0956FCBC25BBD93BF5D5DDAE6239042881B0FB0A4D2C44010E843`. Live MCU service `F9DE94D7BFDC3A2A0CD41600585B057E118984B0F32CAE5D885983A2EDF42581`. Live player `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Live init `C1BCBB091F89F373E13BCE64EC1DC035367FEEA1D15262D21F049F517D2CE00F`. Flag `ZCD7106-20261227-0102`. FAT script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. Hardware-test `/etc/zcd-live.conf` is live-capable. Kernel, 12 MHz DTB and recovery DTBs unchanged. Gain stayed at volume 20. PE2 and A5 stayed undriven. SPI hashes unchanged. Card safely ejected. Radio test not run. Cabin FAIL stands. Do not rewrite the card until a later write is approved. Do not repeat 0100. See `linux-zcd/docs/zcd7106-0102-live.md`.

## 2026-12-27 0102 live MCU and speaker diagnostic

Abe named authorization for the next controlled car test: live Bluetooth AuxDevice routing, four-channel speaker restoration, factory and raw Bluetooth source plans, factory MCU mute `0x83` `55 AA 01 83 00 7C` and unmute `0x84` `55 AA 01 84 00 7B`, Linux digital playback with MCU communication, and FM listening with MCU communication. Those frames match UART_COM V7.33 ioctl 2 generic builder serialization. Electrical amplifier enable is unproven and is the purpose of the experiment.

Hardware-test package `ZCD7106-20261227-0102` is live-capable. `/etc/zcd-live.conf` sets `ZCD_LIVE_PACKAGE=1`. Live execute flags are scoped to manually selected AUDIO, FM and Bluetooth speaker stages. Simulation config `/etc/zcd-live-sim.conf` keeps `ZCD_LIVE_PACKAGE=0`. Volume stays 20. UART2 TX is exclusive and allowlisted to `0x83`/`0x84` only. PE2 and A5 stay undriven. Do not send `0x0F`, `0x82`, `0x98`, `0x99` or `0x9A`. Do not modify MCU firmware, enter update mode, write SPI flash, raise gain, or transmit from the development computer.

Offline initramfs `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35` (5045945 bytes), boot script `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE` (19434 bytes), boot command `D908574A4C2D04B7D17C0C8F162AAF2237607C85CCBD04066C7182546C5D601F`, init `C1BCBB091F89F373E13BCE64EC1DC035367FEEA1D15262D21F049F517D2CE00F`, menu `E4D0C60120A0956FCBC25BBD93BF5D5DDAE6239042881B0FB0A4D2C44010E843`. `PREDEPLOY_0102_OK`. `PACKAGED_RUNTIME_OK`. `RUN_0102_OFFLINE_OK`. Preserved 0101 initramfs `C3F0B912B7BEFF61ED3C5AFACC1C6075E4CEC98F8CEB937D2D63D54A916C0597`. Card not written. Cabin FAIL stands. Installation waits for a separate write approval. See `linux-zcd/docs/zcd7106-0102-live.md`.

## 2026-12-27 0101 Codex Bluetooth repair integration

Independent review of Codex `6772549`, `52b5dfb` and `a966ab1` confirmed the factory ioctl 4 / ioctl 9 path, the F20 conditional source writes, and the 0100 mute leftover. Codex skip returns omitted cleanup, and the Codex tests did not cover SKIP, STOP, REPEAT, connection skip or live classification. Those defects are repaired. Revised offline 0101 initramfs `C3F0B912B7BEFF61ED3C5AFACC1C6075E4CEC98F8CEB937D2D63D54A916C0597` (5043812 bytes), boot script `3D22FC42F8186CC25EA36AA328F6EFC9922A71AB89CAE05CD59094F1473764DF` (19434 bytes), menu `6FA8DA6D5FDC2A225F249CC05514038B1F9DE66E03661670D1F5D600B86F8A5C`. Previous package `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2` (5042966 bytes) is preserved. Default boot remains simulation. MCU `0x84` and PE2 stay disabled. `PREDEPLOY_0101_OK`. Card not written. Cabin FAIL stands. Do not repeat 0100.

## 2026-12-27 0101 Bluetooth speaker-routing offline revision

Factory desktop source setter `0x8408` writes Bluetooth `0x50` and then always applies ioctl 9. Saved flag 0 maps that to `0x54`. `plan-bt` alone is incomplete. Revised offline 0101 adds BLUETOOTH SPEAKER TEST. Default boot stays simulation: live Aux apply needs both `ZCD_BT_SPEAKER_EXECUTE=1` and `ZCD_AUX_EXECUTE=1`, which the package does not set. Observer-only hashes stay preserved: initramfs `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` (5038628 bytes), boot script `990CBED76BE9E6BD96977BAED9DFED7AC36EAB5089DDBD8BA7A72F1CEE31F05B`. Revised initramfs `62BF1FE61B017D509D1CE0813CAE401ADAC671FF1528E855D52B6C4F6CCFB9F2` (5042966 bytes), boot script `884B3AE426EE63EC243355E239C51DCAAF46AB6A9DC777A76C619401AE954AC9` (19434 bytes), menu `49358E9DF8499CB455AD0025096F4C5533AEA1EAEC4ACF40143C9C27F0D73DC5`. `PREDEPLOY_0101_OK`. The card still holds 0100 and was not written. MCU `0x84` is not qualified. Do not send Abe to a muted observe-only Bluetooth trip. Do not raise gain, transmit MCU commands, or drive PE2, PE11 or A5. See `linux-zcd/docs/zcd7106-0101-bt-speaker.md`.


## 2026-12-27 0101 Bluetooth, MCU and amplifier isolation

Codex `dade0a7` was independently verified. 0100 Bluetooth was not a valid audio-routing test: FM shutdown acknowledged `0x3F`/`0x9F`/`0xBF`/`0xDF`/`0xFF`, no later AuxDevice write restored speakers, and source `0x50` was never selected. Factory reverse GPIO is PE11, not PE2. Offline 0101 initramfs `27782ABEE9458BCE2CFC5F92A8C270AE3D22FC2016C75905EA84A151FA72FE9D` (5038628 bytes), boot script `990CBED76BE9E6BD96977BAED9DFED7AC36EAB5089DDBD8BA7A72F1CEE31F05B` (19434 bytes). `PREDEPLOY_0101_OK`. `PACKAGED_RUNTIME_OK`. `RUN_0101_OFFLINE_OK`. The card still holds 0100 and was not written. Live Aux restore, `0x50`, MCU `0x84` and PE2 stay gated. Do not send Abe to repeat 0100. Do not raise gain, transmit MCU commands, or drive PE2 or A5.
## 2026-12-27 0100 MCU and Bluetooth architecture review

Independent offline review after Abe completed 0100 and reported still no sound. Abe also confirmed CAR-KIT Bluetooth starts even when a defective SD image prevents Linux from booting. That observation supports an independently operating MCU or Bluetooth subsystem. It does not prove Bluetooth audio reaches the speakers.

Codex `9eb0387` is confirmed against packaged 0100 menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Live AUDIO reused `_hit`, which also identifies the selected route. Codex renamed that live input to `_audio_touch_hit`. Independent review found the same collision on CONTROLS live volume and renamed it `_controls_touch_hit`. 0100 radio logs show no live mute or stop, so the collision did not trigger on that boot.

0100 START FULL TEST started and completed all ten AUDIO runs. Abe tapped NOT HEARD on every route and on the FAD30 repeat. Owner-reported silence is kept separate from those taps. Each run accepted 96000 frames and recorded `drain=OK`. AuxDevice acknowledged 231 writes. MOD9 wrote `0x4D`. Balance and fade plans matched factory arithmetic. PE2 stayed mux 7 data 0. MCU RX was 2798 mixed frames after AUDIO. First non-clock frame was `0x14` at 00:05:01 during FM.

`0x49 XOR 0x4D = 0x04`. The class map keeps the same input bits. Bit 2 is class loudness until the chip mark is read. Both routes were silent.

Working architecture is a combination: Allwinner headphone analog, AuxDevice source select, CAR-KIT UART status, and MCU mute/enable candidates. UART2 460800 cannot carry stereo PCM. `0x84` is not ready for a controlled test. PE2 remains a factory GPIO of unknown load. `6925C` / AC6925C remains a hypothesis. Offline repair initramfs `699C839521FECC46447306A6E52A5D0724A43197DB599799B25CA7D8E86E5E37` (5034704 bytes) is uninstalled. Card not written. No hardware transmit. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-bluetooth-mcu-audio.md`, `linux-zcd/docs/zcd7106-083-084-qualification.md` and `linux-zcd/docs/zcd7106-bt-audio-diagnostic.md`.
## 2026-12-27 0100 return

The card returned after the 0100 radio boot. Read-only. p2 unchanged `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Ten AUDIO runs accepted 96000 frames and drained. The hearing prompt appeared. Abe tapped NOT HEARD on every route. Cabin sound FAIL stands. Do not write the card, raise gain, transmit MCU commands, drive PE2 or A5, or send Abe to repeat 0100.

## 2026-12-27 authorized 0100 install

Abe approved installation of the verified 0100 diagnostic. The card now holds `ZCD7106-20261227-0100`. Installed p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. Initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes). Boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). p3 remained `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Boot magic `eGON.BT0`. The card was safely ejected. Gain was not raised. MCU commands were not sent. PE2 was not driven. SPI and MCU firmware were not written. The radio has not booted 0100. Cabin sound FAIL stands from the 0099 return. Do not rewrite the card until a later write is approved. Do not send Abe to repeat the 0099 AUDIO test or 0080 through 0098.

**0100 offline speaker investigation 2026-12-27** Codex `8b8460c` removed three `tail` uses. Independent replay accepted 9/9 saved 0099 verdicts. Codex 5/5 routing claim failed without host `zcd-aux`. Packaged BusyBox qemu replay accepted the nine 0099 logs through HEARD/NOT HEARD/SKIP. Offline 0100 initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes), boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0100 not installed. Cabin FAIL stands. Do not write the card. Do not send Abe until a later write is approved. See `linux-zcd/docs/zcd7106-0100-offline.md`.
**0099 offline audio routing 2026-12-27** Codex `7afce10` and `46b29aa` were independently checked against the installed 0098 package and copied 0098 logs. Capture repair was incomplete until PID, drain, two-run isolation and hearing checks were added. Window audit now requires 0098 registers, pointers 48020/48026 and first non-clock RX at 00:01:59. Offline 0099 initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes), boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). `PREDEPLOY_0099_OK`. Card not accessed. 0099 not installed. Cabin FAIL stands. Do not repeat 0098. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0099-offline.md`.
# AGENTS.md

## 2026-12-27 0099 owner confirmation

Abe confirmed he still did not hear anything after 0099. Cabin sound FAIL stands. The verified speaker fix is not yet identified. Do not write the card, raise gain, transmit MCU commands, drive PE2 or A5, or send Abe to repeat 0099.

## 2026-12-27 0099 return

The card returned after the 0099 radio boot. Read-only. p2 unchanged `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. p3 `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Nine AUDIO runs accepted 48000 frames and drained. The menu classified AUDIO FAIL because the initramfs has no `tail` applet, and the AUDIO hearing prompt never appeared. Abe tapped FM NOT HEARD. Cabin sound FAIL stands. Do not write the card, raise gain, transmit MCU commands, drive PE2 or A5, or send Abe to repeat 0099.

## 2026-12-27 authorized 0099 install

Abe approved installation of the verified 0099 diagnostic. The card now holds `ZCD7106-20261227-0099`. Installed p2 `8ECC0FE2FD4C33A68DFD98257E2EA1927D8F8483EE2B90AE00F6C29AE1C741D3`. Initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes). Boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). p3 remained `AE1B4C288507A1D1DE4679FDE55422AFBCAF6F8B4BBF67E2F997A8365923980F`. Boot magic `eGON.BT0`. The card was safely ejected. Gain was not raised. MCU commands were not sent. PE2 was not driven. SPI and MCU firmware were not written. The radio has not booted 0099. Cabin sound FAIL stands from the 0098 return. Do not rewrite the card until a later write is approved. Do not send Abe to repeat the 0098 AUDIO test or 0080 through 0097.

## 2026-12-27 0098 amplifier lifecycle review

Codex `149c727`, `f3007e9` and `640d129` were independently checked against the SPI backup and extracted firmware. Init requests mute at `0xA77C` after host `0x82`. `0x2A50` is a headbar event, not a boot unmute. Saved restore gate `+0x120` is zero, so `0x2F08` is not ordinary startup. Ramdisk `power.drv` is a 100-byte stub. Repaired 0098 initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes) is unchanged and not installed. MCU `0x83`/`0x84` stay unsent. PE2 and A5 stay undriven. Do not write the card, raise gain, or send Abe to the car. See `linux-zcd/docs/0098-amp-lifecycle.md`.

## 2026-12-27 0098 drain repair and shared-path review

Codex `a8e0be8`, `e314b3f` and `de5944e` were independently verified. The previous 0098 delay poll could XRUN at empty. Repaired offline 0098 initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes) passed `PREDEPLOY_0098_OK` and is not installed. Previous archive `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` is preserved separately. Linux source bytes stay unchanged. MCU `0x83`/`0x84` stay unsent. PE2 and A5 stay undriven. Do not write the card, raise gain, or send Abe to the car. See `linux-zcd/docs/0098-shared-path-review.md`.

## 2026-12-27 0098 offline playback and FM repair

0097 completed. AUDIO twice NOT HEARD. Linux FM cabin FAIL. Factory speakers PASS. Do not repeat 0097. Codex `d577974`, `bfbf94e` and `7cca2a5` were independently verified. Offline 0098 initramfs `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` (5014676 bytes) passed `PREDEPLOY_0098_OK` and is not installed. The card was not accessed. Do not write the card, raise gain, transmit MCU commands, drive PE2 or A5, or send Abe to the car. See `linux-zcd/docs/zcd7106-0098-offline.md`.



## 2026-12-27 independent Cursor 0097 verification

Codex `e9d1abe`, `6100216`, `6193a23` and `99bf98d` were independently verified against the saved 0097 p2, factory firmware and saved logs. Installed 0097 already contains the native 2 s watcher and is sufficient for the first observation. The repaired package remains offline. The card was not written. 0097 completed; do not repeat it. Cabin FAIL stands from 0096 NOT HEARD. Do not raise gain, transmit MCU commands, drive PE2 or A5, or rewrite the card until Abe approves that write. See `linux-zcd/docs/zcd7106-0097-cursor-independent.md`.

## 2026-12-27 independent 0097 review and offline rebuild

Codex `89f9a51`, `ef8d998` and `26ba44d` were independently verified. The repaired 0097 observer package is offline only. Installed 0097 remains on the card and was not rewritten. Initramfs candidate `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711` (5006073 bytes). 0097 completed; do not repeat it. Cabin sound FAIL stands from the 0096 return. Do not write the card, raise gain, transmit MCU commands, drive PE2 or A5, or send Abe to the car.

## 2026-12-27 authorized 0097 install

Abe approved installation of the verified 0097 diagnostic. The card now holds `ZCD7106-20261226-0097`. Installed p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. Initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes). Boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). p3 remained `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Boot magic `eGON.BT0`. The card was safely ejected. Gain was not raised. MCU commands were not sent. PE2 was not driven. SPI and MCU firmware were not written. 0097 completed; do not repeat it. Cabin sound FAIL stands from the 0096 return. Do not rewrite the card until a later write is approved. Do not send Abe to repeat the 0096 AUDIO test or 0080 through 0095.

## 2026-12-27 0097 predeploy recheck

The rebuilt 0097 staging package passed `PREDEPLOY_0097_OK`. Initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes) and boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes) are unchanged. The card still holds 0096. Do not write the card until Abe approves that write. Do not repeat 0096, raise gain, transmit MCU commands, or drive PE2 or A5.

## 2026-12-27 offline audio finish review

SPI `audio_para.method=1` was verified on this radio. Linux Headphone Playback Switch On sets `OM_DACA` bits 26 and 27. 0096 `lmute=1` matches switch On and is not a muted-path finding. 0084 already held method=1 analog `0xCC068614` and the cabin stayed silent. Cabin sound FAIL stands. Do not repeat 0096, raise gain, transmit MCU commands, drive PE2 or A5, or write the card.

## 2026-12-26 independent Codex adfa1b6, f4a33b9 and fa5ad78 review

Codex commits `adfa1b6`, `f4a33b9` and `fa5ad78` on `codex/power-pair` were reviewed against this radio's SPI backup and the saved 0096 capture. Factory init raises PE2 before requesting `audio.drv`. Application startup sends `0x99` then `0x82` after a successful allocation. Standby and shutdown request mute before lowering PE2 and sending `0x9A`. Wake skips `0x99` and PE2 high while the cached source remains `0x43`. Incoming `0x19` updates the phone-name buffer and is not a `0x99` acknowledgement. These are software sequences. PE2, the MCU commands, and A5 still have no proven electrical mapping. Keep `0x82`, `0x83`, `0x84`, `0x98`, `0x99` and `0x9A` gated. Do not write the card, drive PE2 or A5, raise gain, or repeat 0096. 0097 was not rebuilt.

## 2026-12-26 independent Codex 0499098, 82dbff8 and 28870fa review

Codex commits `0499098`, `82dbff8` and `28870fa` on `codex/amp-trace` were reviewed against this radio's SPI backup, extracted factory firmware and saved 0096 logs. The 640 volume-step cases are correct for the two step handlers. `0x83` and `0x84` are the factory mute-helper selections. A positive step at volume 20 does not itself request unmute. Linux 0096 never sent those commands. Whether `0x84` is required for cabin audio remains unproven. PE2 and A5 ownership remain unresolved. Factory AuxDevice success does not prove bus delivery. The separate 0096 restore recorded 11 I2C acknowledgements. 0097 was not rebuilt. Current offline hashes remain initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes) and boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes). Do not write the card, raise gain, drive PE2 or A5, or transmit MCU commands. Do not repeat 0096.

## 2026-12-26 independent Codex 1788d2d, 6ea1d98 and 8236943 review

Codex commits `1788d2d`, `6ea1d98` and `8236943` on `codex/drain-review` were reviewed against this radio's SPI backup, extracted factory firmware, preserved archives and matching kernel source. Both live settings copies store restore gate 0 at file `+0x150`. Saved PLAY 57 alone does not establish normal playback gain. The −92.88 dB model stays separate from physical measurements. The packaged player accepts short writes, ignores `pcm_wait`, polls instead of draining, and drops on close. The 46,976-frame minimum is conditional. Pointer 292 is one sample. The rebuilt 0097 observer records paired pointers and `drain=unknown`. The packaged player was not changed. A host mock of a stricter player stays disabled. Gain stays at volume 20. Current offline 0097 hashes: initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes), boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes), init `7203D5C0966D7911887C9A2D417D308B51359A9C6203A30E4BF5262375BC1FFA`, boot command `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719`. `PREDEPLOY_0097_OK`. The original 0097 archive `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` stays preserved. The card still holds 0096. Do not write the card until Abe approves that write. Do not repeat 0096.

## 2026-12-26 independent Codex b45e7c7, 14a3aec and 8ae13fd review

Codex commits `b45e7c7`, `14a3aec` and `8ae13fd` on `codex/normal-gain` were reviewed against this radio's SPI backup, extracted factory firmware, saved 0096 logs and an independent ARM replay. Both live settings copies store PLAY volume 57. The default driver mapping sends positive requests to `2 * min(request, 30) - 1`, so 57 maps to HPVOL 59. That mapping is factory software behavior, not a measured live register. Whether ordinary factory playback applied 57 remains unresolved. Codex first-RUNNING sampling and hearing-result preservation were directionally correct and incomplete. The integrated 0097 diagnostic records first-RUNNING registers, watches PCM completion evidence, and keeps an existing HEARD or NOT HEARD result when RUN ALL skips the listen. Ordinary playback stays at volume 20. Gain experiments stay disabled. 0097 is prepared offline and is not installed. Do not write the card until Abe approves that write. Do not repeat the unchanged 0096 AUDIO test.

Previous offline 0097 hashes, now preserved: initramfs `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` (5005539 bytes), boot script `9D9292E3A672F3C68C17FB771DCD6DC3ABE5DD3A2AFC7704234CFAB6D7F5581C` (19434 bytes). Current hashes are in the drain-review note above. The card still holds 0096. Last recorded boot magic from the 0096 return read is `eGON.BT0`. See `zcd7106-0097-offline.md`.


Permanent instructions for every AI engineer on this project.

Read `PROJECT_STATE.md` and `AI_ENGINEERING_HANDOFF.md` before starting any work. Then read the document that matches the task: `HARDWARE_MAP.md`, `HARDWARE_COMPATIBILITY.md`, `TEST_HISTORY.md`, `MCU_REVERSE_ENGINEERING.md`, `UART_INVESTIGATION.md`, `AUDIO_ARCHITECTURE.md`, `DEVELOPMENT_ROADMAP.md`, `BUILD_AND_DEPLOY.md`, `RECOVERY.md`, or `REFERENCES.md`.

Do not rely on a conversation summary alone. Check the files, hashes, and logs named in those documents.

## Project objective

Build a fast, reliable custom operating system for this 7023B head unit, platform string `ZCD7106-6925C-V2.0`, with genuine Android Auto and the original hardware functions: display, touch, buttons, knobs, audio, Bluetooth, FM, reverse, camera, and steering-wheel controls.

The original SPI firmware and MCU V129.49 stay recoverable. Custom software boots from the front microSD slot. The SPI chip is not the development target.

## Development principles

- Verify against this radio. A nearby 7012B, 7018B, or 7023B dump is a different unit until the platform string, MCU string, panel, and flash chip match.
- Separate verified measurements from hypotheses. A successful function return or a written register is not proof that the cabin, glass, or car wiring did the expected thing.
- Prefer offline reading of the existing backup and saved logs over a new car trip.
- Prefer a small FAT config change over rewriting the 613 MB SD image.
- Do not repeat a completed test. Check `TEST_HISTORY.md` first.
- Relevant third-party MCU or MP5 firmware may be downloaded for offline analysis only. Never install unverified firmware.
- Software-based MCU extraction has not been established. It has not been conclusively proven impossible.
- Do not guess UART, amplifier, codec, or AuxDevice `0x44` bytes and send them.
- Hardware commands must be technically verified before execution. Owner approval alone does not establish safety.
- Update these handover documents after every meaningful development task, new build, or physical hardware test.

## Hardware safety

- Disk 0 is the laptop NVMe boot drive `SDDPTQD-1T00-1124-WD`, 1024209543168 bytes, `IsBoot=True`. Never write Disk 0.
- Disk 1 is the Realtek PCIE Card Reader, 127865454592 bytes, SCSI, not boot and not system. Only Disk 1 may be written, and only after Abe has approved that specific write.
- Before any card write, confirm Disk 0 and Disk 1 by name, size, bus, and boot flag. If Disk 1 is absent, stop.
- The front USB-A port stays unplugged from the PC. It is a USB host and sources 5 V. Front USB-A VBUS is unmeasured.
- Do not write the 8 MB SPI chip unless Abe separately approves a named recovery.
- Do not write, erase, unlock, or program MCU V129.49.
- Do not send MCU, amplifier, or codec write commands unless Abe separately approves that exact command.
- UART captures stay listen-only unless a later approval names the bytes.
- A named approval still requires a technical safety check of those exact bytes before any transmit.
- Do not connect the radio to the PC through the front USB-A port.
- Do not flash a vendor SD update package.

## Firmware preservation

The immutable MP5 backup is:

- `wt-drm29-da59/7023B-AndroidAuto/firmware/original/spi-original.bin`
- also `wt-gh-linux-da59/7023B-AndroidAuto/backups/spi-original.bin`
- size 8388608
- SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`

Keep that file read-only. Recheck the hash before and after any session that touches firmware paths. The earlier incomplete read `SPI-A.BIN` hash `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is not the recovery image.

No MCU firmware backup from this radio exists. Do not say an MCU backup exists unless the bytes have been extracted and the hash recorded.

The factory FEX body and the SPI binary stay out of ordinary git commits unless Abe asks to publish them.

## Documentation requirements

Keep these files current at the workspace root `C:\Users\School\Documents\Android-auto`:

1. `AGENTS.md`
2. `AI_ENGINEERING_HANDOFF.md`
3. `PROJECT_STATE.md`
4. `HARDWARE_MAP.md`
5. `TEST_HISTORY.md`
6. `DEVELOPMENT_ROADMAP.md`
7. `MCU_REVERSE_ENGINEERING.md`
8. `HARDWARE_COMPATIBILITY.md`
9. `UART_INVESTIGATION.md`
10. `AUDIO_ARCHITECTURE.md`
11. `BUILD_AND_DEPLOY.md`
12. `RECOVERY.md`
13. `REFERENCES.md`
14. `NEXT_HARDWARE_TEST.md`

After a meaningful task, build, or car test, update at least `PROJECT_STATE.md`, `AI_ENGINEERING_HANDOFF.md`, and `TEST_HISTORY.md`. Update `MCU_REVERSE_ENGINEERING.md` when MCU evidence changes. Update `HARDWARE_MAP.md` when a pin, chip, or measurement changes.

Record build id, SHA-256, size, boot magic, what changed, what Abe saw, and whether the test should be repeated.

## Deployment procedure

1. Build the image on the PC. Do not write the card yet.
2. State build id, SHA-256, size, boot magic `eGON.BT0`, sector range, and what changed.
3. Wait for Abe's approval unless a standing approval already covers that exact write.
4. Confirm Disk 0 is the NVMe boot drive and Disk 1 is the Realtek reader.
5. Write Disk 1 only.
6. Read back the written range and confirm the hash and boot magic.
7. Tell Abe the card is ready. Do not send him to repeat a test that already finished.

Forward-only deploy rules from other products do not apply to this radio. Do not merge or push unless Abe asks.

## Current standing limits

As of 2026-12-22 after Abe approved 0087 deployment at 7:55 PM ET and the card was installed:

- Software development has resumed. Motherboard inspection is a future task. It is not a prerequisite for software work.
- Postpone only operations that need physical access to the motherboard: pad photographs, analyzer clips, electrical-level checks on the open board, and hardware MCU extraction.
- Coding, offline research, compilation, and host-side testing are authorized.
- Obtain approval before deploying another SD image. Abe authorized and the verified repaired 0098 diagnostic is now installed. Do not rewrite the card again until Abe approves a later image. Abe approved 0089 installation and physical testing at 2:41 PM ET. 0089 booted to the menu. Abe classified 0086 as successfully establishing 12 MHz SD performance, storage integrity, FM reception, and stereo lock. Preserve 0086 as a verified hardware baseline. Cabin sound is still UNKNOWN. 0081R1 remains the known-working fallback. 0082 through 0088 dumps are preserved. Do not rerun 0086, 0087, or 0088. Do not rewrite the card again until Abe approves a later image.
- Listen-only UART remains in force.
- MCU update stays closed.
- Do not write internal SPI flash or MCU firmware.
- The 0081 car test is done. Do not send Abe to rerun 0080, 0081, 0081R1, 0082, 0083, 0084, 0085, or 0086. Do not send Abe back to the car for minor changes.
- Abe confirmed that no audible tone was heard during 0081.
- 0081 audio is inconclusive. Headphone volume was zero, output was disabled, and `OM_DACA` was zero. Do not classify that test as an external amplifier or MCU failure.
- CAR-KIT Bluetooth was available during SD boot. Linux finding no HCI device does not mean Bluetooth is unavailable.
- Factory firmware talks to Bluetooth through `UART_COM`, not Linux HCI.
- Factory playback is the SoC codec. PD7–PD11 are LCD pins while the panel is on. Do not enable I2S on those pins.
- Do not repeat the 0074 audio test without a meaningful technical correction.
- Distinguish electrical audio output from codec register configuration.
- Preserve original firmware, backups, and all existing diagnostics.
- The original-firmware bench session stays postponed until the motherboard can be photographed and levels can be verified.
- Keep two tracks: the standalone 0081 diagnostic system, and the production Linux/Android Auto head-unit software.
- Extend the existing 0081 diagnostic application. Do not create another diagnostic framework.
- Preserve the `zcd-tests.conf` system. Add new hardware tests to that runner.
- Prefer updating individual scripts, binaries, and the FAT test list over rewriting the whole SD image. 0081R1 starts the FAT runner from a 1157-byte p2 launcher.
- The 0081R1 radio boot finished at 1:19 PM ET. 0081R1 is the known-working diagnostic baseline. The 0082 radio boot finished at 2:27 PM ET. Abe reported at 2:32 PM ET that neither 0082 tone was audible. AuxDevice PASS, codec PASS, ALSA PASS, cabin sound FAIL. The 0083 radio boot finished and the card returned at 3:22 PM ET. The 0084 radio boot finished and the card returned at 3:58 PM ET. Abe reported at 4:12 PM ET that neither 0084 tone was audible. Complete cabin silence. Record 0084 as 1 MHz SD PASS, corrected codec init PASS, AuxDevice PASS, ALSA PASS, cabin sound FAIL. Do not rerun 0080, 0081, 0081R1, 0082, 0083, or 0084. Do not replay the 0082 or 0084 tones. Do not raise volume. Do not transmit MCU `0x83`/`0x84` until their behavior is established and the exact test is approved.
- I2C `0x44` is a live slave. Factory `AuxDevice.drv` uses that address with PT2313/TDA7313 command bytes. The chip is unconfirmed. Abe approved the verified factory-derived 0082 audio bytes at 2:01 PM ET. Do not send guessed I2C commands.
- Factory `fm.drv` uses slave `0x10` with random register access. That does not match RDA5807 sequential protocol. 0082 read CID2 `0x84`, matching QN8035. The chip mark is still unread.
- Abe asked at 2:19 AM ET to commit and push relevant source, diagnostic results, and documentation. Abe approved 0085 deployment at 4:22 PM ET. Abe approved 0086 development at 4:50 PM ET, including the factory clock writes `0x15=0xDC`, `0x16=0x02`, and `0x17=0x54`. At 5:05 PM ET he approved `0x54=0x47`, `0x2D=0xD6`, and `0x43=0x10`. At 5:12 PM ET he approved the remaining documented factory runtime operations and 0086 deployment. Do not publish proprietary firmware binaries or sensitive information.
- Abe stated that Android Auto, Waze, and touchscreen interaction previously worked. For now, prioritize complete original hardware integration over another full Android Auto test. Saved Linux logs still do not show a completed AOAP session. Do not require another Android Auto test yet.
- Validate a hardware driver on the diagnostic track before integrating it into the production image.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B`. Interim snapshot-timing hashes initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes) and boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes) are also superseded. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.

## 2026-12-26 independent Codex 9579c6f review

Codex commits `47c3244` and `9579c6f` were reviewed against the extracted factory firmware, SPI backup, Linux source and saved hardware logs. Factory `display.drv` direct GPIO calls use PE12 and PD1–PD11 / PD13–PD19. No recovered direct call uses PE2. Factory config names PA4 as `lcd_bl`, PE12 as `lcd_pwm`, PE4 as `led_b` and PE11 as reverse detection. PE2 remains a factory GPIO output in the startup, standby, restore and shutdown sequences. Calling it a power-state output overstates the evidence. Desktop slots `0x40`, `0x50` and `0x54` open `b:\DISP\DISPLAY`. PE2 transitions occur before the conditional LCD branches. Cached source `0x43` is software state, not electrical routing. Selected logs still show 12 `PE_CFG0` mux-7 records and 229 `PE_DAT` bit-2-clear records. Those records are not voltage measurements. PE2 load, amplifier enable and A5 ownership remain hypotheses. MCU control of A5 remains unresolved.

The previous 0096 during-playback snapshot raced asynchronous player startup. The current offline package waits for a bounded ALSA PCM readiness check, requires `RUNNING` and an advancing hardware pointer before classifying playback as active, and takes a later sustained snapshot. Requested software state, actual PCM playback, electrical output and human-confirmed cabin sound stay separately classified. Gain was not raised. PE2 stays observe-only.

Current offline 0096 hashes: initramfs `7428360F711A6BCBFA94A4CE54942A1C700DA76E5477323C62DF659666A1621C` (4665699 bytes), boot script `2E6BC29A9B754041C0C4E5146A4A55FE036C223B81B28DEB3FDC4EE3EECFA5BE` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes); interim initramfs `8F0E2BA0BE6199182DAFEF576D842BCDE21893B29806240639C5D40B2BE09DAE` (4665509 bytes), boot script `73A341236DEFF43B8D946A2E1A5ADB59929DDD9524A729BC0DA5114702A4DC8A` (19434 bytes). Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md` and `linux-zcd/docs/PE2_DISPLAY_EVIDENCE.md`.

## 2026-12-26 independent Codex 1817df3, b5c0438, 9f27352 and 54c9cc3 review

Codex commits `1817df3`, `b5c0438`, `9f27352` and `54c9cc3` were reviewed against the immutable SPI backup, extracted factory firmware, saved captures and the current Linux 0096 sources. Codex stated that those commits applied cleanly against local main `73a7941`. The merge-base is `9ff656a`. Main later added the 0096 snapshot-timing repairs, so the Codex audio script was merged by hand onto that timing-repaired file.

Mute restoration: `plan-mute` writes master `0x3F` and speaker bytes `0x9F`/`0xBF`/`0xDF`/`0xFF`. The previous live path left `audio.auxinit` set, so unmute selected `plan-vol-only` and restored only the master byte. 0096 now invalidates that flag before protective mute and live mute. The first positive unmuted request uses the full factory plan. Later ordinary volume changes stay master-only. Software unmute remains separate from cabin sound. This can explain silence after mute or volume zero. It does not explain the original first-play cabin silence.

Balance and fade: factory AuxDevice `0xD4C` combines the two settings and `0xBC8` doubles raw steps below 15, saturating at 31 from 15 upward. The old Linux helper mismatched 960 of 961 valid combinations. The repaired helper matches all 961. Centered 15/15 still writes `0x80`/`0xC0`/`0xA0`/`0xE0`. Physical speaker assignments remain unverified.

UART: direct MINFS `uart_com.drv` is V7.33, packed 8468 bytes, decoded 18068 bytes, SHA-256 `95586AFB4AF026E52C415D940B086B3B096E873F3080E809EFDAC7F8708F787E`. Archived `uart_com.rar` holds V5.17, ELF 18408 bytes, CRC32 `1EF6E1EE`, SHA-256 `41130DFD8A4CB8B485D21608C72C8F3EC4175B392564C47366C11994988FA79B`. V7.33 is the primary static reference. Neither host driver is MCU V129.49 firmware. No MCU firmware backup exists.

Startup: `shell.zgj` entry `0xABC` requests UART_COM with port 2 and 460800 before `startx`. The EPOS path reaches V7.33 plugin entry `0x1F2C`, selects `b:\BUS\UART2`, keeps a nonzero baud, and falls back to 115200 only when the baud argument is zero. This is static factory evidence. It agrees with the 0095 UART2 460800 observation. It does not measure the executed factory boot.

MCU receive: V7.33 clock retry comparison is 20; archived V5.17 comparison is 5. Do not convert ticks to seconds. Do not send `0x0F`. Receive `0x13` stores `paired_key_map` from payload bytes 3 and 4. Receive `0x14` payload bytes are BT state and call state. The `0x94` branch requires previous BT state below 3 and new state at least 3. Receive `0x1B` reaches `app_root` `mcu_ver` through KEY_IC ioctl 19. Log the raw word. Extra receive branches `0x30`–`0x34`, `0x40`–`0x42` and `0x50` were inspected and not assigned amplifier meanings.

Amplifier: desktop inhibit and app_root mute/enable paths do not drive PE2. Ioctl success is not UART delivery or a physical amplifier action. PE2, A5 and MCU amplifier ownership remain unresolved.

Passive parser logs raw version, BT state, call state, key-event presence, flags, paired steering bitmap, unknown valid receive-command counts, frame length and timestamps. Invalid checksums do not update decoded state. An independent scan of 44 unique saved binary inputs found 33 valid `0x12` frames and no physical `0x13`, `0x14` or `0x1B` report. Codex reported 12 inputs from a narrower log set. New fields have synthetic validation only.

Current offline 0096 hashes: initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes), boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded timestamp-bug hashes: initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0` (4723407 bytes), boot script `40BE3A3D9C6AE50D1DC58D33AED44D8C65CDB948C1127CDEEFA9701775A36886` (19434 bytes). Earlier hashes remain historical. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex b9c700e, 7be7950 and 4eeadb7 review

Codex commits `b9c700e`, `7be7950` and `4eeadb7` on `codex/v733-status` were reviewed against the immutable SPI backup, direct UART_COM V7.33, saved 0095 captures and the packaged 0096 files. The merge-base with main is `959188d`. The Codex changes were merged by hand onto the current 0096 sources. Existing mute restoration, balance/fade, snapshot timing, PE2 observe-only logging and MCU transmit gates were kept.

Timestamp bug, verified against the previous packaged initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0`: the MCU service logs `MCU RX time=2026-12-26 ... cmd=0x12`, while `rx_mark()` and `rx_check()` counted only lines beginning `MCU RX cmd=`. Replay of the 429-byte 0095 capture produced 33 timestamped clock reports. The old matcher counted 0 of those 33. The repaired menu counts timestamped, unknown-time and legacy valid reports, ignores bad-checksum lines, and still requires a live service PID and increased raw-byte count.

V7.33 handlers, independently disassembled from direct UART_COM code SHA-256 `95586AFB4AF026E52C415D940B086B3B096E873F3080E809EFDAC7F8708F787E`: RX `0x30`/`0x31`/`0x32` copy counted buffers at `+0x50`/`+0x118`/`+0x1E0`; `0x33`/`0x34` store big-endian words at `+0x4C`/`+0x4E`; `0x40` stores four words and posts event `0x40`, which KEY_IC ignores; `0x41` stores four words labeled `kadc_max` and prepares host `0xA9`; `0x42` stores a prefix plus 30 triples and matches host `0xAA` length 91; `0x50` shares status with host `0xD0`. Host `0x81` has a V7.33 writer path. A writer call is not proof of delivery. No new command is authorized for transmission.

Parser repairs: file records, the MCU service and the listen-only helper skip an entire checksum-valid frame so nested `55 AA` bytes inside a payload are not counted as extra frames. Invalid frames still advance one byte. The nine additional receive commands are decoded only when the payload is long enough. Unknown commands remain recorded. Invalid checksums are not accepted. Linux does not send automatic replies.

Codex `b9c700e` left `rx_count()` calling grep on a missing log. The integrated menu returns 0 when the log is absent. Codex `7be7950` repaired the file parser and did not add the nested-frame test named in the Codex handover stub. Codex `4eeadb7` added the audit and short notes; the ARM offsets were rechecked by independent disassembly. The listen-only helper still advanced one byte after a valid frame; that remaining nested-header defect is repaired.

No direct amplifier, PE2, mute or A5 control was found in the nine additional receive handlers. PE2, MCU `0x83`/`0x84`, MCU `0x82`/`0x98`/`0x99`/`0x9A`, AuxDevice `0x44`, SoC codec playback and harness A5 remain separate. PE2 stays a plausible enable candidate. The MCU stays a plausible A5 controller. Neither electrical connection is proven. Do not assume A5 and the internal amplifier share one enable circuit.

Offline tests: 8 menu tests, 11 playback tests, 10 aux-restore tests, 59 MCU frame checks, 7 replay tests, audio/standby/display audits, `AUDIT_V733_EXTENDED_OK`, ARM builds, packaged matcher count 33, nested fixture 2 outer frames, `PREDEPLOY_0096_OK`. Card not written. SPI hashes unchanged. PE2 undriven. No UART, MCU, amplifier, codec or AuxDevice transmit.

Current offline 0096 hashes: initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes), boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes), init `0FA2CE297634ECF0A822CEDFB2F86CD46ECC8381B205E1DA8A76EEBA8EEAFEF3`, boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E`. `PREDEPLOY_0096_OK`. Superseded timestamp-bug hashes: initramfs `FB17D312B419444A02D81234B51C9FDFEE644C4F465CE6B410B6D9799B7CB5F0` (4723407 bytes), boot script `40BE3A3D9C6AE50D1DC58D33AED44D8C65CDB948C1127CDEEFA9701775A36886` (19434 bytes). Earlier hashes remain historical. Do not write the card until Abe approves that write.

Same-day rebuild superseded initramfs `13FA1D9ABBA2FA27FA025F024F14462D07B751D4D65BEE098F06E45FDFBCB405` (4725445 bytes) and boot script `775B0AF7C62E84702B6BF5646698B74AB622C47346E88C73010F51270096417E` (19434 bytes). Those earlier hashes came from the first timestamp-repair package. The later rebuild kept the same repaired menu and MCU binaries.

## 2026-12-26 authorized 0096 install

Abe authorized installation of the verified 0096 diagnostic. The card now holds `ZCD7106-20261225-0096`. Installed p2 `808E3967F73D1B40D545CF9EBD8719180273883C01C4A64554FE26386E0FAB71`. Initramfs `AE00B17917CA6AEFB5F681AC78F78D477E9142961B1AA73BA00B56512081B795` (4728997 bytes). Boot script `B504B1EB27C9DEB5116D44012840A91E38413ED9DCA8949643A179076F359C0B` (19434 bytes). p3 remained `73051DB3FD608741C72AE43A6BD252EEFB371805C594AAE247488DE0CE53C36F`. Boot magic `eGON.BT0`. The card was safely ejected. Gain was not raised. MCU commands were not sent. PE2 was not driven. SPI and MCU firmware were not written. The 0096 radio boot finished. Abe marked AUDIO NOT HEARD. Cabin sound FAIL stands. Return p3 `B445388704B46C5085C3F35BA848960D92620CF2A068473D458293045693C23E`. Do not rewrite the card until a later write is approved. Do not send Abe to repeat this same 0096 AUDIO test or 0080 through 0095.
