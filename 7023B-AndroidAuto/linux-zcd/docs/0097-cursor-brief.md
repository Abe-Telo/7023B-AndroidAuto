# Cursor handoff for the first 0097 car test

Read AGENTS.md and current project, engineering, hardware, compatibility, audio, MCU, test, deployment and recovery notes. Read [the single-run checklist](0097-car-audio-handoff.md). Use your own worktree based on GitHub main. Hardware work stays offline. GitHub sync and publishing reviewed source and documentation to main are authorized. No physical SD access, deployment, UART transmit, I2C or codec execution, GPIO drive, gain change, SPI write or MCU programming. Preserve backups and both 0097 packages. Keep firmware, images and private logs out of Git.

## Verify the three commits independently

1. e9d1abe — Decode the saved PC readback DTB independently using dtc, including numeric consumers, pin groups, GPIO hogs, regulators and the PA lookup. Compare against the audit. Check whether the donor PE2 handshake driver could load and whether any other path controls PE2. The only explicit GPIO consumers found were PF4/PF5 and PE10/PE9 encoders.
2. 6100216 — Run the five reader fixtures and replay saved 0096. Expect NOT HEARD, exit 0, PE2 mux/pull/data 7/0/0 and no native capture. Check error handling, multiple runs and whether the watcher actually captured advancing pointers for the correct owner. Preserve uncertainty about drain and cabin output.
3. 6193a23 — Validate the handoff against 0073, 0084, 0093 and 0096 evidence. Confirm the same native watcher and player in installed and repaired 0097. Check Git ancestry before integrating. Do not duplicate already-published commits.

## External evidence to check

- [4PDA, post preceding #5081](https://4pda.to/forum/index.php?showtopic=896283&st=5060) reports the exact ZCD7106-6925C-V2.0 identifier on a 7010B, with a V2.2 board dated 2022-04-02. The poster reports other apparently similar images failed to boot. No verified matching MCU, panel and flash combination.
- [Elektroda, post #7](https://www.elektroda.com/rtvforum/topic3811563.html) reports V129.49 on ZCD-7105-6925, a different platform. Do not combine these two reports into a single match.
- [V2.0 inventory](https://remont-aud.net/dump/car_audio/2din_no_name/no_name_n0_name_shassi_main_board_zcd7106_c200s_main_v2_0/352-1-0-118637) caption lists F1G200s, 25qh64, TM2313 and yd7388. The archive chip-list field on that page names only 25qh64. [7012B V2.2 inventory](https://remont-aud.net/dump/car_audio/2din_no_name/cml_play_7012b_shassi_main_board_zcd7106_c200s_main_v2_2/352-1-0-141081) names F1C200s, TM2313 and YD7388. Neither establishes our chip marks or wiring.
- The [PT2313 header](https://github.com/sumotoy/PT2313/blob/master/PT2313.h) uses 0x44. Its [implementation](https://github.com/sumotoy/PT2313/blob/master/PT2313.cpp) calls volume(63) during muted initialization, producing master byte 0x00 after subtraction. Our factory-derived zcd_aux_proto.c maps UI zero to 0x3F and mutes four speaker groups. The public balance routine handles only two groups. Do not import that initialization.

## Engineering priorities

Trace amplifier mute and standby, A5 and PE2 independently. Compare the factory PE2 lifecycle and source 0x43 branch with MCU 0x82/83/84/98/99/9A timing and Linux DAPM. Look for a separate supply or mute gate. Identify evidence that distinguishes electrical ownership from software correlation. Do not bind PE2 as PA on inference. Check accepted frames, tinyplay errors and drain using host fixtures. Keep gain at 20. No commands to hardware.

Prepare and validate 0097 offline. Preserve the original installed archive and repaired candidate separately. Rebuild into a new staging directory if required. Check helper and watcher hashes, WAV, defaults, archive contents, memory, 12 MHz DTB, boot script, result retention, protective mute and recovery. Run the playback, menu, audio, AuxDevice, UART replay, GPIO and return-reader suites with correct inputs. Report any skips. Do not recommend rewriting solely for the watcher already installed.

Publish validated changes and handover notes to GitHub main without force-pushing. Verify remote SHA. Report evidence, unresolved questions, any functional change to sound, installed versus candidate hashes, tests and the single most useful observation for the upcoming visit. The owner has not yet run 0097.
