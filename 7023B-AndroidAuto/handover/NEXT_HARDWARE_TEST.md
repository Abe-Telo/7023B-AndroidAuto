# Proposed next hardware test

Status: prepared for approval. Not deployed. The card still holds 0093.

Do not write the card until Abe approves this named test.

## Why a new image is needed

0093 already finished. Cabin sound FAIL stands. Repeating the 0093 audio listen would not add a new routing fact.

Three software defects blocked other 0093 results:

1. Camera preview never opened TVD because `basename` is missing.
2. UART2 listen at 115200 recorded about 58 percent framing errors and 0 `55 AA` frames.
3. CONTROLS left UI volume at 0 after a net counterclockwise knob turn.

## Combined operations in one car trip

Keep the working graphical interface, RAM-first boot, SD result save, safe removal, and touchscreen factory reboot.

1. CAMERA: replace `basename` with `${n##*/}` or package `basename`. Treat already-loaded TVD `insmod` as success. Show the reverse-camera preview. Ask SEEN / NOT SEEN / REPEAT / SKIP.
2. UART listen-only from the Bluetooth/MCU screens: capture UART0 and UART2 with timestamps and framing-error counters. Compare UART2 receive at 115200 and 460800. The 0093 search and pause stamps already show a 4-byte read about every 0.301 s, and a simplified baud-mismatch model did not turn factory `55 AA` into `e3 24`. The compare is still useful because factory code can switch to 460800. Transmit stays disabled.
3. CONTROLS: apply each knob window delta from the current UI volume. Watch front-panel keys. Stay listen-only on UART.
4. AUDIO: skip. No new verified mute, standby, or amplifier operation is ready.
5. MCU `0x83`/`0x84`, Bluetooth transmit, A5, and guessed GPIO stay unused.

## Safety

- Listen-only UART. No MCU, amplifier, or codec write commands.
- No SPI or MCU firmware writes.
- No donor firmware.
- Do not drive unknown pins.
- Hardware commands still need technical verification before any later transmit test.

## Approval needed

Abe must approve the build id, hashes, and card write before this image is installed.
