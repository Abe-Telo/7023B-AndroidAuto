# 0103R1 comprehensive factory hardware diagnostic

Offline package only. The SD card was not accessed or written. The radio was not accessed. No MCU, amplifier, codec or AuxDevice command was transmitted to hardware during development. SPI and MCU firmware were not modified.

Build `ZCD7106-20261228-0103R1` repairs the 0103 candidate after Codex's independent review (`codex/review-0103`, `4b7a2c8`). It remains one comprehensive parked-vehicle session covering MCU, Bluetooth, audio, FM, front panel, steering, camera, vehicle inputs, USB and telephone. Output is in `output/0103R1`. The reviewed candidate `B26FCB0B186A152064276A081900945DD66109889C3DE440058312B9087C7405` stays preserved in `output/0103`.

## Offline hashes

| Artifact | SHA-256 | Size |
|---|---|---|
| initramfs `zcd-0103.cpio.gz` | `B6973B2991256F3E990DEC978D20FBC6C7CA6545127EDE8BF885D6B275EC1D85` | 4020944 |
| boot script `f1c-boot-0103.scr` | `19A465E2702792CD51D2639FFD6250C9871EC6E398EE3FDF4641B5108518401A` | 19295 |
| boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` | 19223 |

Packaged `/etc/zcd-0103-hashes`:

| Name | File | SHA-256 |
|---|---|---|
| init | `/init` | `ECF81B0BE59011E8DB405370DBA0FBD84A8AA44715B86B421795CEE19137BD01` |
| menu | `/usr/bin/zcd-menu.sh` | `6B944F2F8B6F2F2DE46A47FE56A16E913EF88C93CE919B6893F1C4A3BDEBD83D` |
| guide | `/usr/diag/zcd-0103.sh` | `B49D921798F5E970389FB5F0449C128826B85BFBA4FB11EB9CA059948A9B4F3E` |
| collect | `/usr/diag/zcd-0103-collect.sh` | `F733FE25A326579C2CC4CC5D8AD74B3FD653E29FC4C223FFDD914CDBBDC530FE` |
| coverage | `/usr/diag/zcd-0103-coverage.csv` | `CACE1C8CA625AD60A60DA68FEA4A69F769F7E349FD6EF1E74C0CC34952B63069` |
| mcu | `/usr/diag/zcd-mcu-svc` | `5BB3918F1C00D9A8C9F8EBB0B6BCE81B05665C7EA564DE4AE7A6DE1158B3A77E` |
| aux | `/usr/diag/zcd-aux.bin` | `B0DAF753BBAA6F97B00E4A971EBB295A2A5AFE9E46ACF156C27F6F155DC35A45` |
| audio | `/usr/diag/zcd-audio-func.sh` | `52ED0778AA7E3D59457609D139CD2105F93FF967A2D480FA4DBB20755E59990A` |
| fm | `/usr/diag/zcd-fm-test.sh` | `8935E4020C90310519A36E070FE1052F455372AA385817A2D691334E28F3B9D7` |
| fmbin | `/usr/diag/zcd-fm.bin` | `708B8759DBF61347CD78DD824B8590DAE22519851A6E7063678F8DC59DFA487A` |
| play | `/usr/diag/zcd-play` | `E19EB792E7E6835423A7A9BE12D0CF1BC0487AC4186FA1D9E20BBDB62CA7C1FC` |
| fb | `/usr/diag/zcd-fb-menu` | `F7A862A807EBA1ECB70F0FC26572E185A794E26F8332632A0E9BB3E7F8C4D5CB` |
| touch | `/usr/diag/zcd-touch-choice` | `491811BA5FED8AF193CFCC1B54BDBF3CF394F453BE2236344F5D495E53EAB009` |
| input | `/usr/diag/zcd-input-watch` | `60231B2623C2B71157E204AADAD47A80B6735056DDE1B74A0AD9999F0F5E8D04` |
| reg | `/usr/diag/zcd-reg` | `4630A931482B07E55FBFBA973CB0FF2B0D6BBD99D5A7DCCE0B8362E1EB729D52` |
| camera | `/usr/diag/zcd-camera-preview.sh` | `8725C668ED1AB7870F769064AECEDC56111B501B5721B1391CE431CC70BAF5E7` |
| campreview | `/usr/diag/zcd-cam-preview` | `402AECF4800409B490151D90DB8AAA20EB97AD7FE352AA7848B94D518E3243E8` |
| live | `/etc/zcd-live.conf` | `9FC80E29A94558D05645D626F50D4EB3B68129F083117F1CD920BC0BB8669DE8` |

Unpacked initramfs 9584936 bytes. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Preserved 0102 initramfs stayed `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35`. Boot magic was not read because the card was not accessed.

## Codex findings

Every finding was accepted. `review_0103_candidate.sh` was rerun against the original candidate and reproduced each failure.

| Finding | Evidence on the original candidate | 0103R1 repair |
|---|---|---|
| 1. CRLF live marker and mixed mode | Exact `grep -qx ZCD_LIVE_PACKAGE=1` failed on the extracted `/etc/zcd-live.conf`. Other packaged text also had CR. | The build writes LF text and one exact marker line, then re-extracts and validates the gzip. The guide compares the marker byte for byte. Anything other than exact `1` or `0` refuses to start. Audio and FM helpers also require the exact marker. Simulation records `SIMULATED`. |
| 2. Navigation ignored | After STOP the guide still requested `0x86 0x87 0x93 0x85`. | `z_step` owns RUN, SKIP, BACK, STOP and REPEAT for every test. SKIP sends nothing. STOP disarms and ends the session. BACK leaves the section. REPEAT reruns the test and keeps both attempts. Each call command needs a fresh matching call state and a separate ALLOW ONCE tap. |
| 3. Optional TX authorization | `ZCD_MCU_TX_OPTIONAL` exported by the menu could not reach the running service. | Each request carries a sequence number, stage and nonce. Optional commands also need a one-shot consent file bound to that sequence. Phonebook and history have separate consent. Dial and redial are closed. |
| 4. Audio order | Sequence was `83`, media plan, prepare, play, stop, `84`. Prepare rewrote raw `0x49`. | `83`, codec preparation with AuxDevice muted, `0x49` then `0x4D`, speakers, volume, `0x84`, tone, verified drain, hearing result, cleanup. Volume changes write only master volume. |
| 5. FM standby before hearing | The FM helper restored standby before the hearing prompt. | FM is split into tune, route, status and stop. The tuner stays active through the hearing result. Station change is recorded NOT AVAILABLE without a prompt. |
| 6. Results and recovery | Save failure was ignored, the report was invalid JSON, and NOT HEARD appeared under WORKING. | Exclusive categories, escaped JSON, every attempt kept, final cleanup in history, paged review of actual results, and key-off only after a confirmed safe state and a verified SD save. |
| Reverse | Only a PE11 watch after the prompt. | Reverse signal discovery records baseline, during reverse and after park. Manual preview and camera audio restoration are separate tests. Automatic preview is NOT AVAILABLE. |
| Steering, ADC and panel | No per-press evidence, only IIO directory names, all panel controls in one question. | One test per control with timestamped MCU, input, GPIO and LRADC events and live feedback. |
| USB | Google vendor ID was treated as AOAP. | Device detection, accessory-mode ID, AOAP negotiation and projection are reported separately. |
| Power hold | A hold was requested. | Prompts ask for brief presses and say not to hold. |
| Phone audio | Earlier stages left audio muted. | Answer, call audio, keypad, transfer and music return open the Bluetooth audio route. |

## Runtime transmission coverage

The service sends only when `mcu-stage` holds the same stage and nonce as the request. `--tx-cmd` is refused in the 0103 profile. Every other command is closed.

| TX | Stage | Condition |
|---|---|---|
| `0x83` | audio, bt, phone, fm, camera, cleanup | Active stage |
| `0x84` | audio, bt, phone, fm, camera | Active stage |
| `0x88`, `0x8A`, `0x8B` | bt | BT state 3 or 5 and MCU traffic within 5 s |
| `0x86`, `0x87` | phone | One-shot `call` consent, fresh incoming call (`4/2`) |
| `0x85` | phone | One-shot `call` consent, fresh call `4/3`, `4/4` or `4/6` |
| `0x93` | phone | One-shot `call` consent, fresh speaking call `4/4` |
| `0x8C` | phone | One-shot `keypad` consent, fresh speaking call, one digit |
| `0x90` | phone | One-shot `phonebook` consent, BT connected |
| `0x91` | phone | One-shot `history` consent, BT connected |

A call state is fresh when RX `0x14` arrived within 4 s, or RX `0x15` arrived after that `0x14` and within 4 s. Saved 0102 calls showed `0x15` continuing through the call. No incoming call has been captured, so ringing may only stay fresh for the `0x14` burst.

Closed: `0x0F`, `0x80`, `0x81`, `0x82`, `0x8D`, `0x8F`, `0x92`, `0x94`–`0x9F`, `0xA4`, `0xA8`, `0xA9`, `0xAA`, `0xB9`, `0xD0`, `0xD2`.

AuxDevice writes use `plan-mute`, `plan-media-factory`, `plan-fm-factory`, `plan-bt-factory`, `plan-speakers` and `plan-vol-only`. Each write requires every I2C acknowledgement. Volume never exceeds 20. PE2 and A5 stay undriven.

## Session

Order: MCU, Bluetooth, audio, FM, front panel, steering, camera, vehicle, USB, telephone, review, key-off.

- Audio: Bluetooth baseline, media, play before unmute, mixer, left, right, fade 0 and 30, balance 0 and 30, mute and unmute, volume 20/12/20, volume knob, sustained playback. Holds are measured by advancing PCM hardware pointers.
- FM: active listening at 106.7, volume, mute, FM to media, FM to Bluetooth.
- Panel: ten individual controls and five touch targets.
- Steering: the eight factory assignments PREV `0x215`, MUTE `0x224`, NEXT `0x216`, VOLDOWN `0x20D`, POWER `0x26D`, VOLUP `0x20C`, HANGUP `0x218`, ANSWER `0x217`, plus other buttons. Observe only.
- Camera and vehicle: preview, reverse signal discovery, audio restoration, headlights, other input, read-only SD check.
- Telephone: incoming, reject, answer, call audio, keypad, transfer, end, music return, phonebook, history.

Results are `PASS`, `HEARD`, `OBSERVED`, `PARTIAL`, `WRONG_SPEAKER`, `BLIP_ONLY`, `NOT_HEARD`, `FAILED`, `NOT_AVAILABLE`, `SKIPPED`, `STOPPED` and `SIMULATED`. A failed protective cleanup locks hardware for the rest of the boot.

## Memory and storage

Raw UART is stored in `private/mcu-svc-rx.bin`. The service rotates its log at 768 KB and raw capture at 384 KB, spilling older segments to the SD card when mounted. Repeated frames are compacted. The collector bounds other logs at 384 KB. FINISH no longer copies results into `/tmp`. The session stops if results exceed 10 MB or available memory drops below 3 MB. Metadata text is displayed from `/tmp` and is not saved.

## Offline test results

`tools/diag/test_0103_package.py` extracts the final gzip and runs the packaged scripts in a chroot with a host build of the target BusyBox 1.38 configuration. The MCU service, AuxDevice helper and hit testing are host builds of the same sources. Player, FM tuner, codec, camera and touch are stand-ins.

- `PACKAGE_TESTS passed=145 failed=0`, `PREDEPLOY_0103_OK`, `RUN_0103_OFFLINE_OK`, `STEER_MUSIC_OK`.
- Full guided session: 69 prompted stages, 78 recorded results. 46 PASS, 17 HEARD, 6 OBSERVED, 9 NOT AVAILABLE, 0 FAILED.
- Full-session mock TX: `0x83` 68, `0x84` 35, `0x88` 2, and one each of `0x85`, `0x86`, `0x87`, `0x8A`, `0x8B`, `0x8C`, `0x90`, `0x91`, `0x93`.
- STOP was exercised before and inside each of the 68 section stages. SKIP was exercised at every stage.
- Full-session results used 580 KB. Replaying 289746 bytes of the saved 0102 capture at one-eighth limits kept every raw byte and left 74400 bytes in RAM.
- Existing tests: 34 of 35 Python test files passed, along with the drain, RAM init, AuxDevice protocol and packaged-command checks. `test_0099_routes.py` fails on `main` as well because it expects the superseded `zcd-tone-left.wav` name.

To rerun: `ZCD_TEST_BUSYBOX=/path/to/busybox bash tools/run-0103-offline.sh`.

## Remaining incomplete functions

- Automatic reverse preview needs a verified reverse trigger.
- FM station change has no verified path beyond 106.7.
- AOAP negotiation and Android Auto projection are not implemented.
- Dialing, redialing, record deletion and steering learning are excluded.
- The keypad command's in-call behavior is unverified.
- Incoming-call freshness has not been observed on the radio.
- Physical speaker assignments, steering event mapping and metadata field order are unverified.
- Combined media `0x49`/`0x4D` with `0x84` has not been tested on the radio. Linux AUDIO blip FAIL stands.

Codex reviews 0103R1 before any card write. Do not write the card. Do not send Abe to the car. Do not repeat 0102.
