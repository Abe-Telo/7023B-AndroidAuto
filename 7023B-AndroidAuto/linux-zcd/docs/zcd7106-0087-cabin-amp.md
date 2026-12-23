# Cabin amplifier and mute paths

Read-only follow-up, 2026-12-22 evening ET. No I2C, UART, SPI, MCU, or SD writes. MCU `0x83` and `0x84` remain unsent.

## Shared chain

SoC codec interface 1, then TWI0 slave `0x44` AuxDevice, then an unread cabin amplifier, then the speakers. Factory `sys_config` has no PA GPIO. `mute_para` is present and has count 0.

## Source bytes

Desktop setter `0x8330` accepts `0x41`, `0x42`, `0x43`, `0x49`, and `0x50`. Any other value becomes `0x49`. It then calls AUX ioctl 1 with that byte.

| Source | Byte | Recovered call | Confidence |
|---|---|---|---|
| AUX / LINE IN | `0x41` | `app_root` `0xE98C` `mov r0, #0x41` | VERIFIED |
| FM | `0x42` | `app_root` `0x309C0` `mov r0, #0x42` | VERIFIED |
| Music / default | `0x49` | desktop fallback `0x8370`; boot path `0x188C` | VERIFIED |
| Bluetooth region | `0x50` | `app_root` `0x1A4E0` `mov r0, #0x50`; boot path `0x18A0` | VERIFIED |

Factory mute bytes already used by Linux tests: `3F 9F BF DF FF`.

## MCU mute candidates

Desktop helper `0xD8FC` sends host `0x83` when the caller argument is 0. Computed frames, not sent: `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`. Behavior is not established. These commands are not proven to be the cabin amplifier enable.

## What Linux already showed

- 0082 and 0084: AuxDevice and codec succeeded. Cabin FAIL.
- 0086: FM reception and `0x42` ACKed. Cabin UNKNOWN.
- AuxDevice routing is required. It has not been shown to be sufficient for cabin sound.

Do not rerun 0082 or 0084. Do not transmit `0x83` or `0x84`. Do not raise volume.
