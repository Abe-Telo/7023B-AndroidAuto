# Interactive hardware diagnostic menu

Prepared 2026-12-22 evening ET. Host-validated. Not installed. The live card still holds 0086.

`tools/diag/zcd-menu.sh` can run several tests in one boot:

1. FM radio
2. Bluetooth, listen-only on `ttyS1` and `ttyS2`
3. Audio observe
4. Physical controls
5. Touchscreen
6. Reverse camera observe
7. USB and MCU listen-only on `ttyS1` and `ttyS2`
8. Finish, then the RAM-resident safe-remove path

The menu does not transmit unidentified UART commands. It does not send MCU `0x83`/`0x84`. It does not replay 0084 tones. FM execute remains the approved 0086 106.7 path and is not run from the host test.

Live row selection uses `tools/diag/zcd-touch-choice.c` on `/dev/input/event1`. That mapping is not yet measured on the radio.

Host test: `tools/host-0087.sh`.
