# Qualification of MCU 0x83 and 0x84

Offline only. These commands stay unsent.

## Exact factory origin

Desktop `0xD8FC`, slot `0x628`:

- Request 0 stores the request and selects `mov r0,#0x83` at `0xD914`.
- Request 1 looks up record 10, checks inhibit and cached level, then selects `mov r0,#0x84` at `0xD974` or falls back to `0x83`.

Desktop helper `0xD00C` opens `b:\USER\UART_COM` and calls ioctl 2 with payload 0. Direct V7.33 ioctl 2 has no `0x83`/`0x84` compare. Those bytes use the generic one-byte builder. Computed frames, never transmitted by Linux:

- mute `55 AA 01 83 00 7C`
- unmute `55 AA 01 84 00 7B`

`app_root` has many ON and OFF callers, including Bluetooth switch-in `0x12380`, media/Bluetooth select `0x18AC`, volume, standby and LINE IN. `init` requests mute after PE2 high and `0x82`. Shutdown requests mute before PE2 low and `0x9A`.

## What is established

- Factory software selects these two bytes for mute and unmute requests.
- Frame construction is known.
- V7.33 generic ioctl 2 does not wait for a matching acknowledgement in the recovered send helper.
- Linux 0095 through 0100 captures contain no host `0x83` or `0x84`.
- Factory boot software order is PE2 high, `audio.drv`, `0x82`, then mute. Later playback requests ON.

## What is not established

- MCU V129.49 handling of either byte.
- Whether a preceding `0x82`, `0x99` or Bluetooth state is required on the MCU.
- Whether the command is valid after a Linux cold boot that omitted factory init TX.
- Whether one byte controls amplifier mute, Bluetooth audio, source routing, or more than one of those.
- Whether factory firmware repeats the command.
- Electrical mute or unmute.
- Recovery behavior after a mistaken unmute.

Passive listen-only RX cannot establish the electrical effect. No factory working-speaker UART capture of host TX exists.

## Why a controlled test is not ready

A technically verified test needs all of the following, and none is complete:

1. MCU-side meaning, or a listen-only factory capture that shows the host actually sending `0x83`/`0x84` around audible playback.
2. Evidence that the bytes do not also enter firmware-update, power-off, or another unsafe MCU state.
3. A named owner approval of those exact frames.
4. A recovery plan if the cabin stays silent or the MCU stops responding.
5. Observation that does not require driving PE2 or A5 unless separately approved.

Until then, keep transmit gated. Do not treat owner approval alone as technical verification.

## Qualification matrix

| Category | Status | Missing evidence |
|---|---|---|
| FACTORY SOFTWARE VERIFIED | yes | Desktop `0xD8FC` selects `0x83`/`0x84`. Frames `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`. Bluetooth switch-in requests ON before source `0x50`. |
| TRANSPORT VERIFIED | no | No listen-only factory capture shows host TX of those bytes around audible playback. Linux captures contain no host `0x83` or `0x84`. |
| HARDWARE EFFECT VERIFIED | no | MCU V129.49 firmware is unread. Electrical unmute is unmeasured. |
| PREREQUISITES VERIFIED | no | Factory boot sends PE2 high, `0x82` and mute before later ON. Whether Linux cold boot needs `0x82`, `0x99`, reverse software 1, or a Bluetooth state is unproven. |
| RECOVERY VERIFIED | no | Factory shutdown requests mute before PE2 low and `0x9A`. No Linux recovery after a mistaken unmute is proven. |
| READY FOR SEPARATE APPROVAL | no | Transport, hardware effect, prerequisites and recovery remain open. |
| UNRESOLVED | yes | Whether `0x84` is amplifier unmute, Bluetooth audio enable, or both. |

Offline fixtures construct the mute and unmute frames and confirm the menu cannot select transmit. Transmit stays gated.

## 0101 Bluetooth relationship

Factory Bluetooth switch-in at `0x12380` requests ON through slot `0x628` only after reverse software result 1. That ON request is the same desktop helper that selects `0x84` when inhibit is clear and the selected level is nonzero. 0100 never ran that factory path. Linux 0101 keeps `0x84` disabled. A later controlled test still needs MCU-side meaning or a listen-only factory capture of host `0x83`/`0x84` around audible playback, proof the bytes do not enter update mode, named approval of those exact frames, and a recovery plan.

## Additional evidence required before a separately approved physical test

- Listen-only factory boot and speaker playback UART capture, with timestamps, while Abe uses factory firmware.
- Confirmation whether `0x83` and `0x84` appear, and whether they reverse at shutdown.
- Motherboard identification of amplifier mute/standby and any Bluetooth MUTE pin.
- Optional later passive observation of those pins. That observation is not authorized now.
