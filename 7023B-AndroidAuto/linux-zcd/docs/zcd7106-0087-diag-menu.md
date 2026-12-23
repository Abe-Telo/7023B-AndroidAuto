# Interactive hardware diagnostic menu

Installed 2026-12-22 after Abe approved 0087 deployment at 7:55 PM ET. The live card holds 0087. The radio has not yet booted this revision.

`tools/diag/zcd-menu.sh` runs several tests in one boot. Each test has START, STOP, REPEAT, and BACK. Results are saved as `$LOGROOT/<test>-result.txt`. `$LOGROOT/test-classes.txt` records which tests are functional, observe-only, or unsupported.

1. FM. FUNCTIONAL on the approved 106.7 path. Other stations are UNSUPPORTED.
2. Audio and volume. OBSERVE mixer only. Volume writes are UNSUPPORTED. Cabin sound stays UNKNOWN. No MCU `0x83`/`0x84`. No 0084 tones.
3. Bluetooth. LISTEN-only guided CAR-KIT session: search, connect, play, pause, disconnect. Discovery transmit is UNSUPPORTED. UART0 `ttyS1` and UART2 `ttyS2` are captured together with timestamps, raw files, and serial error counters.
4. MCU/UART. LISTEN-only. `zcd-uart-map` plus timestamped capture on `ttyS1` and `ttyS2`. Transmit is UNSUPPORTED.
5. Physical buttons and knobs. OBSERVE.
6. Touchscreen. OBSERVE. Menu navigation is FUNCTIONAL.
7. Reverse camera. OBSERVE. Capture is UNSUPPORTED.
8. USB. OBSERVE. AOAP is UNSUPPORTED.
9. SD speed and integrity. OBSERVE. 12 MHz DTB is the configured limit.
10. Finish, then the RAM-resident safe-remove path.

The menu does not transmit unidentified UART commands. It does not send MCU `0x83`/`0x84`. It does not replay 0084 tones.

Live row selection uses `tools/diag/zcd-touch-choice.c --rows N` on `/dev/input/event1`. That mapping is not yet measured on the radio.

Host test: `tools/host-0087.sh`. Result: `PASS host_0087`.
