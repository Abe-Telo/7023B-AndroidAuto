# Interactive hardware diagnostic menu

Prepared 2026-12-22 evening ET. Host-validated. Not installed. The live card still holds 0086.

`tools/diag/zcd-menu.sh` runs several tests in one boot. Each test has START, STOP, REPEAT, and BACK. Results are saved as `$LOGROOT/<test>-result.txt`.

1. FM station selection and reception. Execute stays on the approved 106.7 path. Other stations are UNVERIFIED.
2. Audio and volume. Mixer observe only. Volume writes are UNVERIFIED. No MCU `0x83`/`0x84`. No 0084 tones.
3. Bluetooth discovery and status. Listen-only. Discovery transmit is UNSUPPORTED.
4. MCU/UART monitoring. `zcd-uart-map` plus listen-only on `ttyS1` UART0 and `ttyS2` UART2.
5. Physical buttons and knobs.
6. Touchscreen.
7. Reverse camera observe. Capture is UNVERIFIED.
8. USB observe.
9. SD speed and integrity, read-only, 12 MHz DTB as the configured limit.
10. Finish, then the RAM-resident safe-remove path.

The menu does not transmit unidentified UART commands. It does not send MCU `0x83`/`0x84`. It does not replay 0084 tones.

Live row selection uses `tools/diag/zcd-touch-choice.c --rows N` on `/dev/input/event1`. That mapping is not yet measured on the radio.

Host test: `tools/host-0087.sh`. Result: `PASS host_0087`.
