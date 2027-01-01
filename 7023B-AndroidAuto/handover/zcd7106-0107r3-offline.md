# ZCD7106 0107R3 offline package

| Item | Value |
|---|---|
| Build | `ZCD7106-20261230-0107R3` |
| Location | `f1c200s-linux-zcd/output/0107r3` |
| Initramfs `zcd-0103.cpio.gz` | `A570F4364176C9F10CF24544904392E0C2EAC55275B3FB8CD2557834F8766109` (5820821 bytes) |
| Boot script `f1c-boot-0103.scr` | `E95433A3FB26A63EED916A5A289EB796AD87CD6F9FF09C94354CD5FF612312E7` (19309 bytes) |
| Boot command `f1c-boot-0103.cmd` | `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes) |
| Packaged player `zcd-play` | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes) |
| Packaged UI `zcd-highlander` | `EF43A7D633698453D9A342DB390DEE71CBD57573E35E6C42EB605A8CC6985570` (1167992 bytes) |
| Packaged panel service `zcd-panel-svc` | `68D99E391EC47AC676CB1B7807B2D5C01EEB61E052456244378666D491E498BA` (674052 bytes) |
| Packaged audio helper `zcd-audio-func.sh` | `37FBBF6BB9D866746F5593AB9EA60AFD4FF43AA374B5BA23E1DF0465CBEAA2B9` (39442 bytes) |
| Packaged AA launcher `zcd-aa-launch.sh` | `0CC6EE87AB5EEB97005836BEC6A77C3088FFD91563318F2E32EB117F724E8429` (2883 bytes) |
| Packaged init | `DCF6E8661DEECCC1BAB88FD74EBF0DC4B708D71E13BEF312396B687A44FECF0A` (633092 bytes) |
| Superseded initramfs | `BFA53511DF790DF03B75756E316A9E46D4F86AA0E3F5D5528D6EBEEA587BA77C` (5817999 bytes) |
| Superseded UI | `DFAC096A2B270533ADC5034BCB2B674C0BEC14E6008B0CE72226A9261C1F0A46` (1163624 bytes) |
| Splash `zcd-splash.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes) |
| Highlander art `highlander.zrgb` | `7BE97F1D507B762E851F5F3F42F9C895BC67A91D16F33E9D221EDFD8642ED794` (1121911 bytes) |
| Packaged touch cal | `invert_x 1` |
| Preserved 0107R2 initramfs | `EDC98F99148F1E00378A7FDA8DE82AAA2EBAEC0B7BC19B76C02F2EC2F21447D6` (5585877 bytes) |
| Preserved 0107R2 boot script | `5CE916363C217A58F5D59B94EE83A4F9E63FCCDF11DED7F89DFA922F61DF04DC` (19295 bytes) |

The SD card was not accessed or written for this rebuild. The card still holds 0107R2. Last recorded boot magic remains `eGON.BT0`. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No UART, I2C, SPI, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer.

## Verdict

Codex `4f75fbe` is accepted. The reverse, held-finger, logging and diagnostic timestamp repairs from `49d5698` are kept. Independent reproduction of `review_r3_speaker.sh` against `49d5698` printed `after Back page=sound test_owned=1`, recorded `profile=strong result=heard` after PLAY NORMAL and a later STRONG selection, and recorded `profile=strong result=unmarked-no-tone` after PLAY STRONG, STOP and NEXT.

The repaired Factory Audio Test restores ownership on Back, Home, STOP, source leave, incoming call, reverse and application exit. Hearing uses an immutable attempt record. Interrupted, stopped, failed or skipped playback is not recorded as silence. Audio profile and sound strength are independent. Codes C–F refuse PLAY STRONG. Speaker-test AuxDevice volume stays 20.

Android Auto is still incomplete. The launcher now verifies a stored LEHU component, its libraries, hashes and RAM, claims ownership, and then stops before USB negotiation. Front USB-A VBUS remains unmeasured. The component is not on the card.

## Speaker profiles

| Code | Route and gain | Strong signal |
|---|---|---|
| A | Factory media `0x49`/`0x4D`, DAC mux, DVOL 43, HPVOL 20 | Allowed |
| B | Verified stereo mixer route, DVOL 43, HPVOL 20 | Allowed |
| C | Intermediate digital DVOL 40, HPVOL 20 | Refused |
| D | Progressive digital DVOL 24, HPVOL 20 | Refused |
| E | Intermediate analog HPVOL 22, DVOL 43 | Refused |
| F | Progressive analog HPVOL 32, DVOL 43 | Refused |
| G | Factory AUX `0x41`, DVOL 43, HPVOL 20. Physical AUX remains unverified | Allowed |
| H | Confirmed FM path with Linux DAC mixed in, DVOL 43, HPVOL 20 | Allowed |

Raised digital and analog gain are never combined. Every elevated step reuses `zcd-audio-func.sh` gain restore. Production gain stays DVOL 43, mixer 20, HPVOL 20.

## What this rebuild changes

Back, Home and other page exits restore the previous source, volume, mute, EQ and playback state. Incoming-call routing is left in place. Restoration failures set the hardware error flag. Playback is not marked successful at fork. Hearing is allowed only after a completed attempt. Touch-feedback and speaker-test children are reaped.

The previous reverse touch, held-finger, log-cap, clock-date, headlight, persist and diagnostic timestamp repairs stay.

## Offline results

`UI_TESTS passed=84 failed=0`. `UI_0107_TESTS passed=76 failed=0`. `UI_0107R3_TESTS passed=110 failed=0`. `PANEL_UI_TESTS passed=35 failed=0`. `PACKAGE_TESTS passed=438 failed=0`. `PREDEPLOY_0103_OK`. `TOUCH_PIPELINE_OK 172`. `PROD_QUEUE_OK 3`. `DIAG_LIVE_OK`. `RUN_0107R3_OFFLINE_OK`. `PAGES=36 CENTERS=329 MISSES=0`. Unpacked 13375459 bytes, cpio 13393408 bytes, gzip 5820821 bytes, available RAM 26696 kB.

These results are offline, host and package tests. They are not a vehicle verification. Linux cabin tone remains unconfirmed.

## Install

Do not write the card until Codex reviews 0107R3 and Abe approves that write. Do not send Abe to the car. Do not repeat 0107R2.
