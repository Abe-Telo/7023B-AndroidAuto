# Proposed offline Bluetooth audio diagnostic

Design only. Do not build or deploy an image merely to repeat existing Linux WAV tests. Do not enable new hardware transmissions.

## Purpose

Separate these observations:

- Bluetooth advertising
- Phone connection
- Bluetooth media playback state
- Bluetooth source selection
- Audio processor routing
- MCU mute status
- Actual cabin speaker sound

Bluetooth availability is not cabin sound.

## Passive observation that needs no new transmit

A later approved Linux boot can already:

- Keep UART2 460800 listen-only.
- Log receive `0x14` raw state and mode bytes with timestamps.
- Log receive `0x15` length only. Do not publish payload bytes that can identify a phone.
- Log `0x13`, `0x19`, `0x30`, `0x31`, `0x33` and `0x34` counts.
- Record whether mixed traffic starts before, during or after AUDIO, FM and the Bluetooth listen screen.
- Keep AuxDevice and codec snapshots observe-only.
- Keep PE2 observe-only.
- Ask Abe separately whether CAR-KIT is visible, whether a phone is connected, and whether factory Bluetooth audio is audible after the card is removed.

Parser improvements that stay offline:

- Count `0x14` pairs without naming the numeric states.
- Record first non-clock time against menu phase.
- Keep nested-frame skipping and checksum rejection.
- Keep host TX gated.

## Future operations that need separate hardware approval

- Any host Bluetooth command, including `0x88`, `0x8B`, `0x94`, `0x95`.
- MCU `0x83` or `0x84`.
- AuxDevice source `0x50`.
- PE2 or A5 drive.
- Factory listen-only UART capture still needs Abe present with factory firmware. It is not authorized by this design note.
- Motherboard photographs and pin measurements.

## What this diagnostic cannot do yet

It cannot prove Bluetooth audio reaches the speakers. It cannot prove MCU mute state. It cannot identify the Bluetooth chip. Those remain unread until a later approved observation or photograph.

## 0101 offline isolation

0100 Bluetooth ran after acknowledged full Aux mute and never selected `0x50`. 0101 keeps UART listen-only, logs intended versus acknowledged mute, dry-runs `plan-bt`, and leaves live restore, `0x84` and PE2 disabled. See `zcd7106-0101-bt-isolation.md`. Do not repeat 0100.
