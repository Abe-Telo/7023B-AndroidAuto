# 0091 offline MCU, Bluetooth, audio, and hardware integration

Read-only, 2026-12-23. No UART bytes were transmitted. SPI and MCU were not written. 0091 was later installed on the SD card on 2026-12-24. Previously verified hardware initialization tests were not repeated. SPI firmware was not extracted again.

## Listen-only parse of the saved UART2 capture

`zcd-mcu-parse` on `extract-0081/uart2-raw.bin`:

- bytes 7956
- `55 AA` candidates 0, checksum_ok 0
- `AA55` count 0
- `e3 66` count 819

`zcd-uart-listen --transmit` still refuses transmit.

## What stays closed

- Listen-only UART remains in force.
- Host `0x83` and `0x84` stay unsent.
- Bluetooth host commands stay unsent until Abe names the exact bytes and those bytes are technically verified.
- Cabin sound stays UNKNOWN. Do not replay 0082 or 0084. Do not raise volume.
- Front buttons and the second knob stay MCU-side until a new capture names them. Do not repeat the 0081 pin watches.
- FM execute stays on the approved 106.7 path.

0091 keeps the same listen-only Bluetooth and MCU screens, the observe-only audio screen, and the physical-controls screen. The 12 MHz SD diagnostic and every existing hardware diagnostic remain in the menu.
