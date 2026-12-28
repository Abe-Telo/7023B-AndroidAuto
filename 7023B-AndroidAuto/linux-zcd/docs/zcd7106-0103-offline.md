# 0103R2 comprehensive factory hardware diagnostic

Installed on the diagnostic card on 2026-12-28. See `zcd7106-0103-live.md`. The radio was not accessed. No MCU, amplifier, codec or AuxDevice command was transmitted to hardware during development. SPI and MCU firmware were not modified.

Build `ZCD7106-20261228-0103R2` keeps the 0103R1 repairs that Codex accepted and corrects the issues from Codex's recheck (`codex/recheck103`, `1302a57`). It remains one comprehensive parked-vehicle session covering MCU, Bluetooth, audio, FM, front panel, steering, camera, vehicle inputs, USB and telephone. Output is in `output/0103R2`. The earlier candidates stay preserved: 0103 `B26FCB0B186A152064276A081900945DD66109889C3DE440058312B9087C7405` in `output/0103` and 0103R1 `B6973B2991256F3E990DEC978D20FBC6C7CA6545127EDE8BF885D6B275EC1D85` in `output/0103R1`.

## Offline hashes

| Artifact | SHA-256 | Size |
|---|---|---|
| initramfs `zcd-0103.cpio.gz` | `4C61E85F261C41110EAD0DEAA8C843373A4478950AAE2BF0DB9A18A859814436` | 4022452 |
| boot script `f1c-boot-0103.scr` | `A14DD4DB0F888853AB0F950B9CDFD39D57640AA0FD96E53302FFE15B9F3C5AEF` | 19295 |
| boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` | 19223 |

Packaged `/etc/zcd-0103-hashes`:

| Name | File | SHA-256 |
|---|---|---|
| init | `/init` | `129278BAB9A44C4A6CAFEB7A969B7060ED293FE170021DDB5F6CACD5CF821976` |
| menu | `/usr/bin/zcd-menu.sh` | `6B944F2F8B6F2F2DE46A47FE56A16E913EF88C93CE919B6893F1C4A3BDEBD83D` |
| guide | `/usr/diag/zcd-0103.sh` | `C572D5FB8590A15B99121C517974706B8FDBA7F1A0819004ACFEEB04AE1182AB` |
| collect | `/usr/diag/zcd-0103-collect.sh` | `927BED3FFD806B262CC19FEC79D90E61369A0500A5BCD061BF94DCA54C8B5D83` |
| coverage | `/usr/diag/zcd-0103-coverage.csv` | `CACE1C8CA625AD60A60DA68FEA4A69F769F7E349FD6EF1E74C0CC34952B63069` |
| mcu | `/usr/diag/zcd-mcu-svc` | `57B034BD44BB6699E9EEE75694D96A262CB373C11ACD42DD5CCB131CB485E031` |
| aux | `/usr/diag/zcd-aux.bin` | `B0DAF753BBAA6F97B00E4A971EBB295A2A5AFE9E46ACF156C27F6F155DC35A45` |
| audio | `/usr/diag/zcd-audio-func.sh` | `52ED0778AA7E3D59457609D139CD2105F93FF967A2D480FA4DBB20755E59990A` |
| fm | `/usr/diag/zcd-fm-test.sh` | `8935E4020C90310519A36E070FE1052F455372AA385817A2D691334E28F3B9D7` |
| fmbin | `/usr/diag/zcd-fm.bin` | `708B8759DBF61347CD78DD824B8590DAE22519851A6E7063678F8DC59DFA487A` |
| play | `/usr/diag/zcd-play` | `E19EB792E7E6835423A7A9BE12D0CF1BC0487AC4186FA1D9E20BBDB62CA7C1FC` |
| fb | `/usr/diag/zcd-fb-menu` | `5100F5CC568BBAA7F83E7037416D11C12F4985A95D37413ED954365848AF3250` |
| touch | `/usr/diag/zcd-touch-choice` | `491811BA5FED8AF193CFCC1B54BDBF3CF394F453BE2236344F5D495E53EAB009` |
| input | `/usr/diag/zcd-input-watch` | `60231B2623C2B71157E204AADAD47A80B6735056DDE1B74A0AD9999F0F5E8D04` |
| reg | `/usr/diag/zcd-reg` | `4630A931482B07E55FBFBA973CB0FF2B0D6BBD99D5A7DCCE0B8362E1EB729D52` |
| camera | `/usr/diag/zcd-camera-preview.sh` | `34234F5132AC335C49222B5E9F8909ECA2C35667D4B03E9EF643C6F888FE37D0` |
| campreview | `/usr/diag/zcd-cam-preview` | `402AECF4800409B490151D90DB8AAA20EB97AD7FE352AA7848B94D518E3243E8` |
| live | `/etc/zcd-live.conf` | `9FC80E29A94558D05645D626F50D4EB3B68129F083117F1CD920BC0BB8669DE8` |

Unpacked initramfs 9594868 bytes. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Preserved 0102 initramfs stayed `8FFDA77DEE2A28B3319B3B6887D4228188ABC234ED1182BB9566524484C51F35`. Installed boot magic `eGON.BT0`. Live p2 `CFD62501621261AFC88E36840B45447D4621AA91F9F70DE6E48D4E5959A92BE0`.

## 0103R2 corrections

`review_r1_edges.sh` reproduced every recheck failure on 0103R1. The same unmodified script passes on 0103R2.

| Issue | 0103R1 evidence | 0103R2 correction |
|---|---|---|
| Camera STOP | A STOP during preview was discarded and the test recorded PASS. | The preview runs in the background while STOP is polled. Cancelling terminates and reaps the preview and its child. A pending STOP is honored before any layout change. AuxDevice, audio, FM and playback-readiness helpers latch STOP and finish their current write, then the test stops. |
| Telephone state | An incomplete `0x15` revived an expired incoming call. | `0x15` must have length `count + 2`, a nonzero count, printable text and trailer 0 or 1. It can only continue a call phase that is still fresh and was paired with the same number during the `0x14` burst. After `0x85`, `0x86` or `0x87`, only a new `0x14` restores the call state. |
| Bluetooth state | A clock frame allowed `0x88` after stale Bluetooth status. | UART liveness and Bluetooth confidence are separate. Bluetooth confidence comes from `0x14` and from media reports `0x30`–`0x34`. When confidence is stale, the user is asked to confirm the connection for that one command. |
| Private data | Synthetic metadata remained in the raw capture. | The default raw capture blanks sensitive payloads and unparsed bytes while keeping frame positions and lengths. Unredacted capture needs the separate optional `m_raw` permission. |
| Test harness | Shared hard-linked libraries were overwritten. | Each session gets its own copy of the image. |

Saved 0100 contains 20 `0x14` reports of `04 02` and 52 `0x15` reports under that state. All 329 `0x15` reports in 0100 and 0102 have length `count + 2`. These captures are read from the local output directory during testing and are not committed.

## 0103R1 corrections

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
| `0x88`, `0x8A`, `0x8B` | bt | Bluetooth connected as defined below |
| `0x86`, `0x87` | phone | One-shot `call` consent, fresh incoming call (`4/2`) |
| `0x85` | phone | One-shot `call` consent, fresh call `4/3`, `4/4` or `4/6` |
| `0x93` | phone | One-shot `call` consent, fresh speaking call `4/4` |
| `0x8C` | phone | One-shot `keypad` consent, fresh speaking call, one digit |
| `0x90` | phone | One-shot `phonebook` consent, BT connected |
| `0x91` | phone | One-shot `history` consent, BT connected |

A call state stays fresh for 4 s after a valid two-byte `0x14`. A validated `0x15` extends that window only while it is still open. A malformed or corrupt `0x14` clears the state.

Bluetooth is connected when MCU traffic arrived within 5 s and Bluetooth evidence arrived within 5 s in state 3 or 5. If the last state is 3 or 5, or no state has been reported, and the evidence is stale, one user confirmation bound to that request and that state generation is accepted. A reported disconnect cannot be confirmed. On 0100 a connected, paused phone sent no Bluetooth reports for about 60 s, while playing music produced `0x33`/`0x34` about twice a second.

The service publishes the deadlines in `mcu-state`, and the menu uses those same deadlines.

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

Raw UART is stored in `private/mcu-svc-rx.bin` with `0x15`–`0x1A`, `0x1E`, `0x1F` and `0x30`–`0x32` payloads blanked except for validated length and index fields. With `m_raw` permission, unredacted bytes also go to `private/mcu-svc-sensitive.bin`. Both are excluded from git. The service rotates its log at 768 KB and raw capture at 384 KB, spilling older segments to the SD card when mounted. Repeated frames are compacted. The collector bounds other logs at 384 KB. FINISH no longer copies results into `/tmp`. The session stops if results exceed 10 MB or available memory drops below 3 MB. Metadata text is displayed from `/tmp` and is not saved.

## Offline test results

`tools/diag/test_0103_package.py` extracts the final gzip and runs the packaged scripts in a chroot with a host build of the target BusyBox 1.38 configuration. The MCU service, AuxDevice helper and hit testing are host builds of the same sources. Player, FM tuner, codec, camera and touch are stand-ins.

- `PACKAGE_TESTS passed=174 failed=0`, `PREDEPLOY_0103_OK`, `STEER_MUSIC_OK`. This covers the 145 earlier checks and 29 new ones. The heartbeat check now uses a valid, continuous `0x15`.
- Full guided session: 70 prompted stages, 79 recorded results. 46 PASS, 17 HEARD, 6 OBSERVED, 9 NOT AVAILABLE, 1 SKIPPED (sensitive capture), 0 FAILED.
- Full-session mock TX: `0x83` 68, `0x84` 35, `0x88` 2, and one each of `0x85`, `0x86`, `0x87`, `0x8A`, `0x8B`, `0x8C`, `0x90`, `0x91`, `0x93`.
- STOP was exercised before and inside each of the 69 section stages. SKIP was exercised at every stage.
- Full-session results used 588 KB. Replaying 289746 bytes of the saved 0102 capture at one-eighth limits kept every raw byte position and left 74762 bytes in RAM.
- Existing tests: 35 of 36 Python test files passed, along with the drain, RAM init, AuxDevice protocol and packaged-command checks. `test_0099_routes.py` fails on `main` as well because it expects the superseded `zcd-tone-left.wav` name.

To rerun: `ZCD_TEST_BUSYBOX=/path/to/busybox bash tools/run-0103-offline.sh`.

## Remaining incomplete functions

- Automatic reverse preview needs a verified reverse trigger.
- FM station change has no verified path beyond 106.7.
- AOAP negotiation and Android Auto projection are not implemented.
- Dialing, redialing, record deletion and steering learning are excluded.
- The keypad command's in-call behavior is unverified.
- A call without a valid `0x15` heartbeat stays eligible only during the `0x14` burst.
- When Bluetooth evidence is stale, the user's confirmation stands in for a fresh report.
- Unknown receive commands are kept unredacted for discovery.
- Physical speaker assignments, steering event mapping and metadata field order are unverified.
- Combined media `0x49`/`0x4D` with `0x84` has not been tested on the radio. Linux AUDIO blip FAIL stands.

The reviewed package is installed. The parked session is authorized. Do not repeat 0102. Do not rewrite the card until a later write is approved. See `zcd7106-0103-live.md`.
