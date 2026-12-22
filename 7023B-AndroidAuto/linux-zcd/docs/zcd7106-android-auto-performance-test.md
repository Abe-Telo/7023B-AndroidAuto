# Future full Android Auto performance test

This procedure is prepared and not scheduled. Do not request a car visit for it until cabin audio, FM reception, and a production SD clock are ready, and until Abe approves that visit.

## Preconditions

- Diagnostic track has established FM reception or recorded a remaining tuner blocker. Remaining factory QN8035 operations are tabulated and wait for exact approval together before the next diagnostic boot.
- Production source uses the verified 4 MHz / 1-bit SD limit.
- 12 MHz remains diagnostic until a radio boot validates throughput and storage integrity.
- Phone USB uses the front USB-A host port. Do not join that port to the PC.
- MCU `0x83`/`0x84` stay unsent unless a later named approval covers those exact bytes.

## What the test measures

1. Cold boot to LEHU start.
2. Phone enumeration and AOAP ids `18d1:2d00` or `18d1:2d01`.
3. Android Auto session start, Waze display, and touch response.
4. Uncached SD throughput and storage integrity on the production clock.
5. Cabin audio during Android Auto playback.
6. Listen-only UART. No MCU transmit.

## What this test does not do

- It does not rewrite SPI or MCU firmware.
- It does not replay 0082 or 0084 tones.
- It does not raise volume.
- It does not replace the 0086 diagnostic boot.

Saved Linux logs still show no completed AOAP session. Abe stated that Android Auto, Waze, and touch previously worked. That owner observation stays recorded until a production boot measures it.
