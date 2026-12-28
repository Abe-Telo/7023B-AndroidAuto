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

MCU UART `0xB9`, AuxDevice I2C tone/balance/fade, and the SoC codec remain separate. Factory language strings name EQ modes and Loud. Those strings do not prove a `0xB9` send or recover the 14 values. 0102 Bluetooth restore plus `0x84` remains the working heard path. Linux AUDIO still only blipped. Do not treat `0xB9` as the blip fix. See `linux-zcd/docs/MCU_UART_V733.md`.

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

Factory Bluetooth switch-in requires PE11 reverse software 1, clears inhibit, requests ON through desktop `0xD8FC`, then selects `0x50` through `0x8408`. Init raises PE2 at `0x4A8`/`0x6AC` before host `0x82`. App entry requests `0x99` then `0x82`. UART_COM V7.33 opens `b:\BUS\UART2` and carries control frames, not stereo PCM. `0x84` remains a factory software ON request whose electrical effect is unproven. A5 has no recovered factory string and remains unresolved. Cabin silence is still best explained by the muted AuxDevice leftover plus missing Bluetooth source selection; even a later authorized Aux restore may still need MCU unmute and/or PE2.

## 2026-12-27 0101 factory Bluetooth modifier

Desktop `0x8408` accepts Bluetooth `0x50`, writes ioctl 4, then always applies ioctl 9. Saved flag 0 ORs `0x44`, producing `0x54`. `plan-bt-factory --vol 20` is `50 50 80 C0 A0 E0 67 77 13 67 77 54`. `plan-bt` omits `0x54`. Volume-only restore leaves speaker channels muted. Factory `bt_volume=25` and alternate level 23 remain unused. Allwinner PCM is not shown as required if Bluetooth has an independent DAC. UART2 cannot carry stereo PCM. Live apply stays gated.

## 2026-12-27 0101 Bluetooth route isolation

0100 never restored speakers after FM mute and never wrote AuxDevice `0x50`. Factory Bluetooth switch-in writes raw `0x50` after PE11 reverse software 1. ioctl 9 flag 0 would write `0x54`. `plan-bt` restores speakers and ordinary volume 20; it does not send `0x84`, drive PE2, or apply `bt_volume=25`. A Bluetooth DAC into AuxDevice remains a hypothesis. UART2 cannot carry stereo PCM.
## 2026-12-27 0100 MCU and Bluetooth architecture review

Independent offline review after Abe completed 0100 and reported still no sound. Abe also confirmed CAR-KIT Bluetooth starts even when a defective SD image prevents Linux from booting. That observation supports an independently operating MCU or Bluetooth subsystem. It does not prove Bluetooth audio reaches the speakers.

Codex `9eb0387` is confirmed against packaged 0100 menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Live AUDIO reused `_hit`, which also identifies the selected route. Codex renamed that live input to `_audio_touch_hit`. Independent review found the same collision on CONTROLS live volume and renamed it `_controls_touch_hit`. 0100 radio logs show no live mute or stop, so the collision did not trigger on that boot.

0100 START FULL TEST started and completed all ten AUDIO runs. Abe tapped NOT HEARD on every route and on the FAD30 repeat. Owner-reported silence is kept separate from those taps. Each run accepted 96000 frames and recorded `drain=OK`. AuxDevice acknowledged 231 writes. MOD9 wrote `0x4D`. Balance and fade plans matched factory arithmetic. PE2 stayed mux 7 data 0. MCU RX was 2798 mixed frames after AUDIO. First non-clock frame was `0x14` at 00:05:01 during FM.

`0x49 XOR 0x4D = 0x04`. The class map keeps the same input bits. Bit 2 is class loudness until the chip mark is read. Both routes were silent.

Working architecture is a combination: Allwinner headphone analog, AuxDevice source select, CAR-KIT UART status, and MCU mute/enable candidates. UART2 460800 cannot carry stereo PCM. `0x84` is not ready for a controlled test. PE2 remains a factory GPIO of unknown load. `6925C` / AC6925C remains a hypothesis. Offline repair initramfs `699C839521FECC46447306A6E52A5D0724A43197DB599799B25CA7D8E86E5E37` (5034704 bytes) is uninstalled. Card not written. No hardware transmit. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-bluetooth-mcu-audio.md`, `linux-zcd/docs/zcd7106-083-084-qualification.md` and `linux-zcd/docs/zcd7106-bt-audio-diagnostic.md`.
**0100 return 2026-12-27** AUDIO started at volume 20. Ten route runs accepted 96000 frames, drained, and recorded RUNNING with `max_appl=96000`. DAC, left, right, MOD9, balance and fade used `OM_DACA=0xCCE48414`. Mixer used `OM_DACA=0xFDE28214`. Abe tapped NOT HEARD on every route. Incomplete PCM is not the remaining digital-playback explanation. Amplifier enable, MCU mute, PE2 and A5 remain electrically unverified. Gain was not raised.

**0100 install 2026-12-27** Verified 0100 is on the card. Volume stays 20. MCU `0x83`/`0x84` stay unsent. PE2 stays observe-only. Cabin FAIL stands until Abe hears a 0100 route.

**0100 offline speaker investigation 2026-12-27** Codex `8b8460c` removed three `tail` uses. Independent replay accepted 9/9 saved 0099 verdicts. Codex 5/5 routing claim failed without host `zcd-aux`. Packaged BusyBox qemu replay accepted the nine 0099 logs through HEARD/NOT HEARD/SKIP. Offline 0100 initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes), boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). `PREDEPLOY_0100_OK`. `PACKAGED_RUNTIME_OK`. Card not accessed. 0100 not installed. Cabin FAIL stands. Do not write the card. Do not send Abe until a later write is approved. See `linux-zcd/docs/zcd7106-0100-offline.md`.

**0100 route review** Host dry-run confirmed MOD9 0x4D retains the 0x49 input selector. BAL0/30 and FAD0/30 suppress complementary channel pairs. Factory media slot 0x600 selects 0x49 and Bluetooth selects 0x50. No evidence of raw audio streaming over UART2. PE2 and MCU enable remain unresolved. Branch codex/0100-route-review isolates live touch from route identity, host test passed. Existing archive unchanged. No card access or hardware actions.
**0099 owner confirmation 2026-12-27** Abe confirmed he still did not hear anything after 0099. DAC, mixer, left-only, right-only and Linux FM were all silent on that boot. Incomplete PCM is no longer the remaining digital-playback explanation. Amplifier enable, MCU mute, PE2 and A5 remain electrically unverified. Gain was not raised.

**0099 return 2026-12-27** AUDIO started at volume 20. Nine route runs accepted 48000 frames, drained, and recorded RUNNING with `max_appl=48000`. DAC and left/right used `OM_DACA=0xCCE48414`. Mixer used `OM_DACA=0xFDE28214`. FM analog used `0x3F048414`. Abe tapped FM NOT HEARD. AUDIO hearing was not recorded on screen. Incomplete PCM is no longer the remaining digital-playback explanation. Amplifier enable, MCU mute, PE2 and A5 remain electrically unverified. Gain was not raised.

**0099 install 2026-12-27** Verified 0099 is on the card. Volume stays 20. MCU `0x83`/`0x84` stay unsent. PE2 stays observe-only. Cabin FAIL stands until Abe hears a 0099 route or FM listen.

**0099 offline audio routing 2026-12-27** Codex `7afce10` and `46b29aa` were independently checked against the installed 0098 package and copied 0098 logs. Capture repair was incomplete until PID, drain, two-run isolation and hearing checks were added. Window audit now requires 0098 registers, pointers 48020/48026 and first non-clock RX at 00:01:59. Offline 0099 initramfs `A8E17B579B1405F56C94A997D064A97D1DB1A924F412D4C2EED4194B2A39E5B6` (5024502 bytes), boot script `29C354298825B3917162EDF09E16D0E23D3402FEC1939D326DB5D7C179E011BB` (19434 bytes). `PREDEPLOY_0099_OK`. Card not accessed. 0099 not installed. Cabin FAIL stands. Do not repeat 0098. Do not send Abe to the car. See `linux-zcd/docs/zcd7106-0099-offline.md`.
# Audio architecture

**0098 offline replay and menu repair** Both 48000-frame drains followed full Aux channel ACKs with PE2 mux 7. Both after-playback snapshots precede first non-clock RX at 00:01:59. Host TX and electrical amplifier state cannot be inferred. FM reception PASS, hearing skipped. Abe reports silence. Source fix 7afce10 captures current player output before archiving. Four simulated verdict cases and 10 amp tests passed. No image change, SD access or transmission. Do not repeat 0098.

**0098 return 2026-12-27** AUDIO started unmuted at volume 20 with DAC hold 20. Both runs accepted 48000 frames, drained, and recorded RUNNING with `max_appl=48000`. Cabin still silent by Abe's report. Incomplete PCM is no longer the remaining digital-playback explanation. Amplifier enable, MCU mute, PE2 and A5 remain electrically unverified. Gain was not raised.

**0098 install 2026-12-27** Repaired 0098 is on the card. Volume stays 20. MCU `0x83`/`0x84` stay unsent. PE2 stays observe-only. Cabin FAIL stands until Abe hears the AUDIO or FM test.

**0098 boot logo review 2026-12-27** Saved factory `logo_type` is zero. If `app_config.bin` loads, the animated startup-logo ON and OFF audio requests are bypassed. Later FM and media ON requests remain distinct. This does not prove factory MCU `0x84` during logo playback. Cabin FAIL stands. Gain stays at volume 20. See `linux-zcd/docs/0098-logo-mute.md`.

**0098 amplifier lifecycle review 2026-12-27** Factory boot requests mute after `0x82`. Later FM and media request ON. The gated restore can copy PLAY 57 to 60 and Aux levels 18/23 to 20/25, but the saved gate is zero. Both profiles keep modifier 0. Linux still omits ioctl 9 and MCU ON. `0x84` is not proven necessary or sufficient. Cabin FAIL stands. Gain stays at volume 20. See `linux-zcd/docs/0098-amp-lifecycle.md`.

**0098 drain repair 2026-12-27** Factory slot `0x600` writes the raw source, then ioctl 9 ORs `0x44` or `0x40` from record 10 byte 4. Saved flag is zero. Linux still writes raw `0x42`/`0x49`. That matches factory flag-nonzero and differs from saved flag-zero. Bit 2 is not shown to mute the cabin. Factory FM and media both request MCU ON after source select. Linux still sends neither `0x83` nor `0x84`. Digital drain now uses ALSA DRAIN rather than a RUNNING delay poll. Cabin FAIL stands. Gain stays at volume 20.

**0098 shared path review** Factory slot 0x600 follows ioctl 4 with ioctl 9. Saved record 10 byte 4 is zero in both copies but app_root can toggle it. Conditional FM/media 0x46/0x4D differ from Linux 0x42/0x49 only in the modeled loudness bit. The separate MCU ON request and PE2 remain electrically unverified. See linux-zcd/docs/0098-shared-path-review.md.

**0098 offline playback and FM repair 2026-12-27** Linux digital audio and Linux FM were both silent. Factory speakers worked. tinyplay defects cannot explain both silent Linux paths. 0098 `zcd-play` uses `PCM_NORESTART`, counts accepted frames, and requires drain success. The first 0097 FM listen had analog `0x3F048414`, source `0x42` and master `0x31`, and was silent. Amplifier enable, PE2 and A5 remain electrically unverified. Gain stays at volume 20.


**0097 owner confirmation and log review** Both native watches saw DAC_DPC 0x8002B000 and OM_DACA 0xCCE68614. PIDs 249/585 first RUNNING at +993/+932 ms, then 59/24 ms to watcher end after close. Both regression=1, XRUN sampled only on 249. max_appl=1024 is a sampled pointer high water mark. TinyALSA 2.0.0 can prepare/retry on EPIPE, ALSA prepare realigns appl_ptr, so cumulative submissions and drain remain unknown. FM bypasses tinyplay. First listen RX 0x11 with FM mixer 0x3F048414, AuxDevice source 0x42, UI 5 master 0x31 ACK. Standby 0x21 and mute 0x4A=0x30 persisted through gain 7. No proof of electrical output or amplifier control.

**0097 return 2026-12-27** AUDIO started unmuted at volume 20 with DAC hold 20. Native watcher saw RUNNING and pointer advance, then close. `max_appl=1024` is a sampled pointer; both runs recorded `regression=1`, so cumulative accepted frames remain UNKNOWN. Cabin NOT HEARD. Incomplete PCM and an unidentified amplifier enable remain separate. FM reception established; Linux FM cabin FAIL. Gain was not raised.

**0097 independent MCU history verification 2026-12-27** 0x33/0x34 counters look like media duration and position and ran while Linux played its diagnostic tone. That does not prove cabin playback, amplifier enable, or that an MCU media source blocked the Linux codec path. Cabin FAIL stands. Gain was not raised. PE2 and A5 stayed undriven.

**0097 independent Cursor verification 2026-12-27** Installed and repaired 0097 share tinyplay, native watcher, menu and WAV. Only the two helper copies differ: installed 600 ms shell budget, repair 1200 ms. Both start the native watcher at 2000 ms. Packaged tinyplay still leaves drain unknown. YD7388/TDA7388-class ST-BY pin 4 and MUTE pin 22 remain a nearby-chip hypothesis. Cabin FAIL stands. Do not raise gain.

**0097 GPIO ownership review** Speaker event lifecycle differs from factory PE2 startup and standby timing. Do not guess a PA binding. Installed and repaired 0097 agree on tinyplay, native observer, menu and WAV. Only two audio helper copies differed across init, etc, lib and usr file contents.

**0097 independent Codex review 2026-12-27** Saved installed kernel Speaker callback `0x4D31BC` calls `gpiod_set_value_cansleep` and then `msleep(700)`. The installed DTB has Speaker <- HP and no codec PA GPIO, so that GPIO call does not drive a pin. The 700 ms sleep still runs during DAPM start, before PCM RUNNING. 0096 used a 600 ms shell budget and still saw RUNNING pointer 292 before the player exited, so that delay does not explain the 0096 readiness failure and does not prove lost frames. Headphone <- HPCOM accounts for the `0x00E00000` `OM_DACA` delta. 0084 already held `0xCC068614` on a silent second tone. Suniv `use_pmdown_time` and the ASoC 5000 ms default can change cold versus warm DAPM starts; the interval was not measured. Factory PLAY 57 remains a stored value. The packaged player is unchanged. Cabin FAIL stands. See `linux-zcd/docs/zcd7106-0097-speaker-review.md`.

**0097 saved image review 2026-12-27** Run python3 tools/audio/audit_0097_speaker.py on the saved p2-0097-live.ext4 with debugfs and fdtget on PATH. Decompressed kernel Speaker callback 0x4D31BC calls the GPIO helper then waits 700 ms on power-up despite no allwinner,pa-gpios in codec@1c23c00. Shell default polling budget 600 ms could miss this (overhead varies). Branch budget now 1200 ms with immediate polling and explicit owner-change rejection. This delay precedes playback and does not establish lost frames. The Headphone <- HPCOM <- HPCOM Protection route accounts for OM_DACA delta 0x00E00000. A temporary offline DT comparison removed only the Headphone/HPCOM pair. No hardware trial. 0084 second tone already recorded 0xCC068614 and silence. Suniv use_pmdown_time and ASoC default 5000 ms may explain different cold and warm starts. Actual timing unknown. Speaker routing does not establish external enable, PE2 or A5.

**Factory versus Linux enable checklist 2026-12-27** Factory playback start is PE2 high, `audio.drv`, `AUDIO\CTRL`, host `0x82`, AuxDevice first-open, then volume and enable. Linux 0093 and 0096 reconstructed AuxDevice restore bytes and factory analog `0xCC068614`. Both boots stayed silent. 0096 restore used UI 20 byte `0x13`; 0093 restore used UI 30 byte `0x09`. MCU `0x82`/`0x84`/`0x99` stayed unsent. PE2 stayed undriven on Linux. Cabin FAIL stands. See `linux-zcd/docs/zcd7106-factory-linux-enable.md`.

**Mute and enable decode 2026-12-27** Factory mute is four software stages. Desktop `0xD8FC` sends host `0x83` or `0x84`. AuxDevice UI 0 writes `0x3F`. Speaker max attenuation writes `0x9F`/`0xBF`/`0xDF`/`0xFF`. `audio.drv` clears headphone bits 26 and 27 on its own mute path. AuxDevice ioctl 2 writes nothing. Linux `plan-mute` reconstructs the five AuxDevice bytes and is not a factory ioctl. Request 1 at `0xD8FC` looks up record 10; it does not delay 10 ticks. LINE IN start/stop sit beside host `0x96`/`0x97`. Cabin FAIL stands. See `linux-zcd/docs/zcd7106-mute-enable.md`.

**Audio finish review 2026-12-27** SPI `audio_para.method=1`. Factory analog init therefore clears HPCOM and COMPTEN, sets headphone bits 26 and 27, and writes HPVOL 59. Linux Headphone Playback Switch uses invert 0, so On sets those same bits. 0096 recorded switch On and `lmute=1` together. After the player exited, Linux had changed `OM_DACA` from `0xCC068614` to `0xCCE68614`. 0084 already held `0xCC068614` during a silent second tone. These codec records do not finish cabin audio. MCU requests stayed unsent. PE2 and A5 stayed undriven. Gain was not raised.

**Power-pair review 2026-12-26** Both saved settings copies store source `0x43` and record 2 words `0x3001`. Standby creation writes `0x9700` into the live window fields. After `0x9A`, standby selects source `0x49`, and the desktop source cache updates only on a reported success. Wake first compares the cached source with `0x43`. Equality skips `0x99` and PE2 high. Otherwise `0x99` precedes PE2 high. The later `0x9700` compare controls additional AuxDevice restoration, including volume. It does not gate `0x99` or PE2. These are code paths. No factory runtime trace of the live cache was captured.

**Offline 0x99 and 0x9A review** Both REG1 bodies store record 2 +0x80/+0x84/+0x88 as 0x3001. Standby window creation writes 0x9700 to those live fields at app_root 0x93FDC–0x93FF8. The saved source 0x43 can also change. After 0x9A, standby selects 0x49 at 0x93AA4 and desktop 0x8470 updates the source cache on reported success. On exit the current source alone controls the shared skip at 0x93CD0. The later 0x9700 comparison at 0x93D58 controls additional AuxDevice restoration including volume, after 0x99 and PE2 high. It does not gate those two operations. These are code paths without a runtime trace.

**Amplifier trace review 2026-12-26** `app_root` `0x3DBF8` decreases volume and `0x3DC68` increases it. Both read desktop slot `0x5E4` and write slot `0x604`. A decrease that lands on 0 requests slot `0x628` with 0 before the level write. An increase that lands on 1 requests enable before the level write and again afterward. The gate at `0xD8FC` selects `0x83` for request 0, inhibit, or a zero selected level, and `0x84` otherwise. A failed cache update leaves the second 0-to-1 request on `0x83`. Direct level path `0x3CCD4` sets the level first and requests enable when the stored level is positive. AUX `0x41` and FM `0x42` select the source, delay argument 20, then request enable. Music `0x49` requests enable after the source select. Bluetooth clears inhibit, requests enable, then selects `0x50`. FM retune requests mute, tunes, and restores the previous enable request. FM ioctl 8 returns 0 immediately. These are software sequences. They do not identify amplifier mute, standby, A5, or Bluetooth audio routing. Next distinction, offline until a later approval: keep volume 20, keep MCU transmit gated, and separate PCM progress, codec fields, AuxDevice acknowledgements, missing factory enable requests, and PE2 mux. Do not combine a gain change with that distinction.

**Factory volume and standby trace** Factory AuxDevice ioctls 4 and 5 converge on 0x23C returning zero, even when the internal handle check skips the wrapper. Wrappers also discard the lower result. Desktop 0x8460 and 0x84D4 use software returns to update source and level. A cached value cannot certify physical delivery. This does not invalidate the separate 0096 Linux bus ACK log. At app_root 0x309AC the intermediate FM slot 0x51C with argument 2 reaches FM ioctl 8, helper 0x1754 returns zero immediately. Source 0x42 then delay argument 20 and enable follow, as in two AUX 0x41 paths. BT path 0x12370 clears inhibit and requests enable BEFORE source 0x50. No universal order follows.

**0097 drain review 2026-12-26** Both live settings copies store restore gate 0 at file `+0x150`. `app_root` `0x5850` requires key status `0x80`, then `0x5894`–`0x58A8` restore PLAY only when record `+0x120` equals 1, through desktop slot `+0x144`. Desktop DATA byte `0xE1F22268` starts at 1. Slots `+0x154` and `+0x158` write 0 and 1. `0xC270` writes a different field. Other `+0x120` stores remain runtime setters and were not fully classified. Saved PLAY 57 alone cannot establish normal playback gain. The −92.88 dB model uses the 0096 after-close fields only. Archived `tinyplay` stores requested period 1024 and count 2 in `main`. Short nonnegative writes are accepted. `pcm_wait` status is ignored. Poll is not drain. Close and kernel release drop. If those defaults are negotiated and every write is accepted, at least 46,976 frames progress. A period-aligned wake at 47,104 leaves 896 queued. Negotiated period and count were not recorded on 0096. The rebuilt watcher reports paired pointers and `drain=unknown`. The packaged player is unchanged. Gain was not raised.

**Offline amplifier review** app_root +0x2C524 calls desktop slot 0x554. Accepted FM tuning saves the earlier request at desktop 0x13B8, requests OFF, issues FM ioctl 11 (fm.drv 0xC0 to 0xF4 to 0x14B0), delays with argument 30, and requests ON only for a previously enabled request. Source 0x49 and 0x50 branches at app_root 0x1878 converge on a separate enable request at 0x18AC regardless of source setter return. 0096 restored all 11 AuxDevice bytes with ACKs and excluded MCU mute requests. FM used plan-fm at 5, cabin unknown. This supports a shared mute function without establishing amplifier power control. PE2 tracks startup/standby in separate code. No A5 mapping follows.

**Offline playback review after 0097** app_root 0x582C queries key_ic operation 18. The byte addressed by the literal at 0x5908 must indicate 0x80 at 0x5850. Desktop slot 0x0C returns record zero. Its +0x120 must equal 1 at 0x5898 for 0x58A8 to call 0x2DC8. Both live files have 0 at file offset 0x150 (4 + 0x2C + 0x120). Omitting REG1 gives a misleading 1. Successful load calls 0xC270, writing body +0x7C, a different field. Desktop DATA at 0xE1F22118 + 0x150 starts enabled (1), mutable via slots 0x154/158. Other setters, runtime changes and actual gain remain open. The -92.88 dB model uses 0096 after-close fields only. See audit_normal_gain.py.

Archive audit for both revisions found the same 48000-frame WAV, tinyplay and TinyALSA. At 0x20EC the player accepts nonnegative short writes and deducts requested bytes. At 0x20BC it ignores pcm_wait status and closes at 0x1CA8. TinyALSA 0x50C8 polls. Local Linux pcm_native.c release drops pending playback. Assuming 1024 x 2 negotiated, all writes accepted, no resets and normal writable wakeup with avail_min 1024, at least 46976 frames (978.67 ms) have progressed. A period-aligned wake at 47104 leaves 896 queued (18.67 ms). This models possible tail loss only. The 0096 pointer 292 is one sample. Total played and electrical output remain unknown.

**0097 offline gain review 2026-12-26** Both live `SETTING.BIN` copies store PLAY volume 57, secondary volume 60, and record 10 bytes 18, 23 and `0x43`. The ARM replay of the initialized driver mapped every accepted request from 0 through 60. Request 0 gives HPVOL 0. Positive requests give `2 * min(request, 30) - 1`. PLAY 15 maps to 29. PLAY 57 and 60 map to 59. No verified runtime caller installed a custom table. Forcing the custom flag with a zero table mapped request 15 to HPVOL 0, so a live override would matter if one were later found. Factory saved PLAY 57 is not a measured factory register. Conditional nominal models: stored target about -4 dB if digital attenuation stays 0; initial cache 15 about -34 dB; 0096 recorded fields -92.88 dB. AuxDevice table bytes are UI 18 `0x17`, UI 20 `0x13`, UI 23 `0x10`. Chip dB is not stated. Linux currently applies one UI volume to headphone and AuxDevice while holding DAC Playback Volume at the start value. Factory software keeps digital attenuation, analog headphone mapping and AuxDevice volume as separate stages. Excessive attenuation can explain silence and is not proven as the sole cause. Gain was not raised.


**0096 return and factory gain audit** Run tools/audio/audit_normal_gain.py with the original SPI file, extracted directory and saved 0096 audio-commands.log. The log hash is 99410ed82dc655aec6730002a4c421d8f4886cea17b646de7390b73a2db32fff.

- Both original SPI volumes at 0x7E0000 and 0x7F0000 have SETTING.BIN at cluster 3 with 18712 bytes. Despite FAT16 text, the small cluster count and mirrored FAT12 chains 3 through 39 ending FFF agree. Follow live root entries, not stale REG1 matches. Ignore the four-byte REG1 prefix when indexing the body.
- Desktop C5AC through C690 checks the file length/header and loads the body. Slot C points to C7DC. Record zero starts at +2C, and its +C word is 57 in both copies. Default initialization C2C0/C2C4 writes 60. The second record at +2498 also has 60. Record 10 at +2470 starts with decimal 18 and 23 and source 0x43. These stored levels are separate from PLAY. The stored source is not a measurement of the route during playback.
- app_root 5898 gates a call to 2DC8. It obtains record zero and calls desktop slot 144 with the +C value at 2E68 through 2E74. Four additional calls around FM transitions request 60 and 57. The desktop setter D6A8 has an enable guard. D624 issues PLAY ioctl 25. On success 38E4 through 3904 caches the request at +14 hex. PLAY paths 4334 and 4680 restore it through 11C4. Before such updates the initial cache is 15.
- audio.drv initialized data at E060FF80 has limits 30 and 59. The no-table branch at 884 uses 608 and 59C, then 7A28 ramps the low six OM_DACA bits. For these limits, zero stays zero and positive inputs map to 2 times min(input,30) minus 1. Thus 15 maps to 29, 57 and 60 both map to 59. CTRL ioctls 110, 112 and 117 decimal can override the limits or install a table. Runtime guard state, intervening changes and actual factory registers are unknown.
- Assuming setup DVOL 0 persists and the direct stereo route is enabled, nominal codec gains are -34 dB at the initial mapped target and -4 dB at the stored mapped target. 0096 after close had DVOL 43 and HPVOL 20, nominal -92.88 dB. Differences of 58.88 and 88.88 dB exclude source, external processing and cabin hardware. No physical level follows. Earlier 0074 silence at much lower attenuation on a different route still matters. These numbers are not safe gain instructions.

**0096 return 2026-12-26** Physical 0096 playback configured the requested fields: after the tone, `DAC_DPC=0x8002B000` (DAC on, DVOL 43) and `OM_DACA=0xCCE68614` (HPVOL 20, headphone unmuted, both DAC channels on). Nominal Linux model remains -92.88 dB. Abe marked NOT HEARD. PCM RUNNING is not cabin sound. Electrical output was not measured.

**0096 install 2026-12-26** The installed diagnostic requested DAC 20, headphone 20 and AuxDevice 20. The -92.88 dB figure remains a nominal Linux TLV model of those requested fields. It is not a cabin measurement. No gain or routing correction was made.

**0096 playback and gain review 2026-12-26** Independent ARM checks on audio.drv SHA-256 `FF0D51A5B9891EDA0D31A908F86C4C947D432F130EA4543BE6DB620A75602550` confirmed `0x7FC` to `0x6C0C`, interface 1 DAC enable at `0x6D14`, DVOL clear at `0x6D20`, table `0x198C=0xE0600804`, and start `0x6F18`. The headphone-59 write runs only when `[0xE06100D4+8]` is zero. Driver init can also write 59 at `0x69F4` and set the flag at `0x6A04` if `0x8BA0` returns 0. That return is not proven for this radio. PLAY sites `0x4168`, `0x4330` and `0x467C` call start `0xD70`, then ordinary volume `0x11C4`. Interface `+0x60` is `0xE0600814`. Ordinary volume ramps HPVOL at `0x7AF0`. Selector `0xFF` writes DVOL at `0x7D30`. Desktop slot `0x604` is `0xE1F084A0` and uses AuxDevice ioctl 5. The factory volume table is in the packed `AuxDevice.drv` trailer, UI 20 byte `0x13`, UI 30 byte `0x09`. Chip identity is unread, so AuxDevice dB is not stated. Linux TLV model: conditional factory fields -4.00 dB, 0096 requested fields -92.88 dB, 0093 physical playback -71.28 dB. WAV peak -18.27 dBFS. These models exclude AuxDevice, speakers, amplifier and cabin level. 0093 and 0084 were silent. Gain was not raised.

**Offline review 2026-12-26** Startup FM ioctl `0xD3` is rejected by the FM handler if delivered unchanged. PLAY/PLAY0 ioctl `0xD3` stores a software channel-swap field. Neither path was shown to enable the cabin amplifier. Cabin sound FAIL stands.

Checked 2026-12-25 after Abe's 4:09 PM ET 0095 observations. Cabin sound FAIL stands. Factory AuxDevice startup ran on 0093 and Abe marked NOT HEARD. 0095 played no sound and displayed MUTE. 0096 is prepared offline with unmuted playback at volume 20, live volume and mute, full speaker restore after mute, and MCU listen at UART2 460800. MCU `0x83`/`0x84` stay unsent. A5 was not driven. Do not repeat the identical 0093 or 0095 audio tests.

## Signal path recovered so far

```
media / UI PCM
  -> factory cedar / b:\AUDIO\PLAY
  -> audio.drv codec interface 1
  -> SoC internal DAC, analog headphone/line outs
  -> external audio processor at TWI0 7-bit 0x44
  -> unread cabin amplifier
  -> speakers on harness B1-B8
```

FM analog enters through `fm.drv` on TWI0 slave `0x10`, then the codec analog mixer. Bluetooth audio uses AuxDevice source `0x50` after CAR-KIT play.

IIS on PD7–PD11 is named in `iis_para` and is not the live factory playback path. Those pins are LCD data while the panel is on.

## SoC analog output

- FACTORY-CODE: `init` loads `audio.drv`, opens `b:\AUDIO\CTRL`, default interface 1.
- FACTORY-CODE: `audio.drv` `paNotMuteBit` is the SoC codec PA, not a cabin amplifier GPIO.
- PHYSICALLY VERIFIED on 0093: factory analog `OM_DACA=0xCC068614` read back. After playback `DAC_DPC=0x80021000` and `OM_DACA=0xCCE6861E`. After mute `OM_DACA=0xC0E68600`. `tinyplay` returned `rc=0` twice.
- Linux suniv `OM_DACA` map: HPVOL bits 5:0, HPPAEN bit 15, COMPTEN bit 21, HPCOM_FC bits 23:22, L/R HP PA mute bits 26/27, DAC enables bits 30/31.
- FACTORY-CODE / Linux map: factory `0xCC068614` has HPVOL 20, HPCOM_FC 0, COMPTEN 0. Playback `0xCCE6861E` has HPVOL 30, HPCOM_FC 3, COMPTEN 1, LINEIN mixer bit also set. Mute `0xC0E68600` clears HPVOL and the HP PA unmute bits.
- PHYSICALLY VERIFIED: cabin stayed silent. The analog headphone-path change is not a cabin result.

A successful codec register write is not a cabin result.

## External audio processor at 0x44

- FACTORY-CODE: `AuxDevice.drv` opens `b:\BUS\TWI0`. Live write helper uses 7-bit slave `0x44`, write address byte `0x88`, one command byte per transaction.
- FACTORY-CODE first-open order: `src src 0x80 0xC0 0xA0 0xE0 0x67 0x77 vol 0x67 0x77`.
- FACTORY-CODE mute: `0x3F 0x9F 0xBF 0xDF 0xFF`.
- FACTORY-CODE sources: AUX `0x41`, FM `0x42`, music `0x49`, Bluetooth region `0x50`. Source `0x43` is accepted by the desktop setter.
- FACTORY-CODE volume: UI clamp `0x27`. UI 30 maps to chip byte `0x09`.
- PHYSICALLY VERIFIED: 0082, 0092, and 0093 I2C writes ACKed.
- EXTERNAL-BOARD: related ZCD7106 listings name TM2313. TM2313 datasheet address is 7-bit `0x44` and the command map matches PT2313/TDA7313.
- UNRESOLVED: chip mark on this board.

Linux 0093 applied the recovered factory startup. The cabin stayed silent. AuxDevice routing is required and has not been shown to be sufficient.

## Amplifier enable, standby, and mute

- FACTORY-CODE: `sys_config` `mute_para` count is 0. No `antenna`, `amplifier`, `amp_en`, `pa_ctrl`, or `pa_gpio` string was found.
- EXTERNAL-BOARD: related boards name YD7388 or TDA7388. TDA7388 needs the standby pin and the mute pin above 3.5 V to play, and below 1.5 V to mute or shut down.
- HYPOTHESIS: the unread cabin amplifier is held in mute or standby on Linux boots.
- UNRESOLVED: which net drives those amplifier pins on this board.

Do not assume the MCU or harness A5 is responsible without evidence.

- FACTORY-CODE: PE4 is `led_b`, not an amplifier enable. The inherited 0093 boot pulse on PE4 is an unsupported Lctech ESP32 assumption. It is not a proven cause of the cabin FAIL.
- Rear RCA labels A-OUT-L and A-OUT-R are observe-only. No RCA GPIO write is authorized.
- I2C ACK from slave `0x44` is chip communication. It is not cabin sound.

## MCU commands 0x83 and 0x84

- FACTORY-CODE: desktop helper `0xD8FC` stores a Boolean audio request at state+8. Request 0, selected stored volume 0, or an active inhibit flag selects host `0x83` payload 0. Otherwise request 1 selects host `0x84` payload 0. The cache is written before those checks. The send result is discarded. Cached enable does not prove physical unmute. Send helper `0xD00C` opens `b:\USER\UART_COM`, ioctl 2, `r2` command, `r3` payload.
- Computed frames, not sent: `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`.
- FACTORY-CODE: `0x83` is mute or zero volume. `0x84` is unmute or nonzero volume.
- UNRESOLVED: cabin behavior. These frames stay unsent until Abe approves the documented test.
- Proposed later test, not approved: listen on UART2 460800, send one `0x84`, watch MCU frames and cabin, then send `0x83`. Recovery is power-off and factory reboot. Do not enter firmware-update mode.

## Harness A5

- PHYSICALLY VERIFIED label text: `Power Antenna/amplifier Turn On`.
- FACTORY-CODE and Linux 0093 are not known to drive A5.
- MCU firmware is unread, so MCU drive of A5 stays UNKNOWN.
- Do not drive A5 or any unknown pin.

## What 0093 already tested

0093 AUDIO ran recovered factory startup at UI volume 30. AuxDevice ACKs succeeded. Abe marked FACTORY STARTUP NOT HEARD. That result stands. Do not rerun 0093. Do not raise volume. Do not send guessed amplifier bytes.

## Next audio work

1. Keep offline decode of mute, standby, amplifier enable, A5, MCU initialization, and external audio routing.
2. Recover who drives TDA7388-class STBY/MUTE if that chip class is later confirmed.
3. 0096 AUDIO is unmuted playback at volume 20 with live volume and mute. That is a new MCU-listen and routing path, not a repeat of 0093 or 0095.
4. Keep MCU `0x83`/`0x84` unsent until Abe approves the documented test.
5. Do not write 0096 until Abe reviews the recovered commands and proposed tests and approves that write.

## 2026-12-25 independent 0096 review

302fdc8 checks protective mute, analog register readback, mixer and AuxDevice failures. The menu waits for the one-second player and attempts protective shutdown before asking for a cabin result. Failed playback leaves cabin UNKNOWN. Volume zero silences output. Only Linux KEY_MUTE is eligible for a panel toggle. Knob push remains unidentified. No new MCU commands or longer tone.

## 2026-12-26 repaired 0096 integration

Touch MUTE and UNMUTE now apply immediately. Player timeout uses a 10-second wall clock. Cabin sound remains FAIL from 0093 and 0095. Repaired 0096 has not been booted. MCU `0x83`/`0x84` stay unsent. A5 stays undriven.

## 2026-12-26 offline audio and MCU findings

Factory interface 1 clears digital attenuation at audio.drv 0x6D20. PLAY ioctl 0x19 selects an ordinary volume path distinct from the 0x3C digital control. AuxDevice ioctl 5 sets volume. Ioctl 9 modifies source, correcting older log labels. Linux applies UI volume to both codec stages and AuxDevice. Nominal DAC plus HP loss is 71.28 dB for 0093 after playback and 92.88 dB during 0084 second playback and predicted for 0096. WAV peak −18.27 dBFS. These are model estimates. 0074 had 5 dB codec loss but a different path and was silent. No gain increase or MCU test follows from this result.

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

## 2026-12-26 independent Codex 63c3f9a and d0b62f9 review

Codex commits `63c3f9a` and `d0b62f9` on `codex/d0-trace` were reviewed against the immutable SPI backup, extracted factory firmware and the saved 0095 capture. The merge-base with main is `cc2528a`. Codex `63c3f9a` added `audit_d0_consumers.py`. Codex `d0b62f9` added short handover notes. Those notes were replaced with independently verified findings. The Codex audit ran and printed `AUDIT_D0_CONSUMERS_OK`. The integrated audit also printed `AUDIT_9B_A4_OK`. ARM claims were rechecked by independent disassembly.

`63c3f9a` is accepted for the direct D0/50 dispatch, the bounded app_root state scan, the 19+5 direct slot `0x620` inventory, the `0x9B` constant `0x0000010B`, and the FM ioctl 1/2 limit. It is incomplete on three points: it did not identify PLAY/PLAY0 as the owner of the separate `0xD3` handler, it did not record that ioctl 2 has a special `0x9B` builder, and the committed script does not contain the three negative checks named in the Codex test note. `d0b62f9` is accepted only as a short note set. It does not identify slot `0x708`, `0xBA4C`, `0x9B` endianness, or PLAY ownership of `0xD3`.

Direct V7.33 ioctl 2 compares `0xD0` at `0x120` and dispatches builder `0x2500`. The builder stores the input word at `+0x2BA`, clears `+0x2BC` and bit 0 of `+0x2BE`, then calls writer `0x214C`. The ioctl returns 0 without waiting for RX `0x50`. The writer can fail if the UART handle is zero; the ioctl result stays 0. RX `0x50` at `0x13A0` updates `+0x2BC` and bit 0 of `+0x2BE`, does not compare the stored request, and returns to the receive loop at `0x1D18`. UART halfword stores of those fields exist; UART halfword loads do not. The bounded app_root scan found no direct read of `+0x2BA`, `+0x2BC` or `+0x2BE`. `init` stores the ioctl 13 pointer at `0xE1712500+0x70`; later init consumers of that stored pointer were not fully classified. `0xD0` is not classified as an amplifier command.

Host `0x9B` is requested once, from app_root message 0 at `0xC2B0`, after FM ioctl `0xD3`, `0x99` and `0x82`. The payload word is `0x0000010B`, stored little-endian as `0x0B` then `0x01`. V7.33 builder `0x2640` copies those two bytes. Computed unsent frame: `55 AA 02 9B 0B 01 57`. The meaning of `0x10B` is unresolved. It is not present in `app_config`. Init `0x10B` is a display line number. No RX handler compares `0x9B`. No amplifier or A5 relationship was established.

Host `0xA4` is requested once, from app_root message `0x13` at `0xC7C4`, and only if a prior call succeeds, a low halfword equals `0x37`, and cached `mcu_ver` is still 0. `0xBA4C` reads that version through KEY_IC ioctl 19. Slot `0x708` is UART_COM ioctl 15, which reapplies the stored baud. The path then requests `0x82`, delays, and requests `0xA4` with payload 0. Computed unsent frame: `55 AA 01 A4 00 5B`. Amplifier, Bluetooth and MCU peripheral-power roles are not demonstrated.

Startup FM ioctl `0xD3` opens `b:\AUDIO\FM`. The FM handler accepts only ioctl 1 and 2 and returns `-1` if `0xD3` is delivered unchanged. PLAY and PLAY0 share ioctl `0x345C`, which stores `0xD3` at software field `+0xD8` for later sample copying. The startup caller discards the FM result. Neither path was shown to enable analog playback, external circuitry or the cabin amplifier. Kernel SVC `0x310` translation was not reconstructed.

Factory software startup recovered so far is init PE2 high then `0x82`; app_root message 0 FM `0xD3`, `0x99`, `0x82`, `0x9B`; and a conditional message `0x13` path with ioctl 15, `0x82`, delay and `0xA4`. Mute, AuxDevice, codec and PE2 standby/restore remain separate. Linux 0096 listens on UART2 at 460800, keeps MCU transmit gated, leaves PE2 observe-only, and does not send those factory requests. That missing software behavior is proven. It is not a proven cause of cabin silence.

No 0096 implementation defect was found. Initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes) and boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes) stay unchanged. Offline tests: aux proto, 4 factory-audio, 5 standby, 4 display GPIO, UART/startup/V7.33 audits, `AUDIT_D0_CONSUMERS_OK`, `AUDIT_9B_A4_OK`, three negative checks, 59 MCU frame checks, 7 replay tests, 8 menu tests, 11 playback tests and 10 aux-restore tests. Card not written. SPI hashes unchanged. PE2 undriven. No UART, MCU, amplifier, codec, AuxDevice or GPIO transmit. See `linux-zcd/docs/FACTORY_D0_9B_A4.md`.
