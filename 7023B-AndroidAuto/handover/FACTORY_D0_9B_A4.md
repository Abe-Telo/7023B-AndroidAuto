# Factory D0, 0x50, 0x9B, 0xA4 and AUDIO D3

Independent review of Codex `63c3f9a` and `d0b62f9`, 2026-12-26. Factory software behavior below is verified from the immutable SPI backup, extracted sections and the saved 0095 receive capture. Electrical roles stay hypotheses. Do not transmit these commands. Do not configure or drive PE2 or A5.

## Evidence hashes

- SPI backup `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`
- Direct UART_COM V7.33 `95586afb4af026e52c415d940b086b3b096e873f3080e809efdac7f8708f787e`
- `app_root.axf.sec0.dec` `8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b`
- `init.axf.sec0.dec` `f3aa999770130aa64e8b2e60bf047e15aeaf61fbb44f6b2f40ab87d5d4ab1536`
- `desktop.mod.sec0.dec` `9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce`
- `audio.drv.sec0.dec` `ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550`
- 0095 capture `8e022b16b09794fc838eba990badd4d38eb47140ad69eaa505701904ae950d60`, 429 bytes, 33 clock reports

Reproduce with `python3 -B tools/audio/audit_d0_consumers.py SPI_BACKUP EXTRACTED_DIRECTORY`.

## D0 and RX 0x50

UART_COM ioctl 2 compares command `0xD0` at `0x120` and dispatches builder `0x2500` at `0x17C`. The builder stores a big-endian word assembled from the two input bytes at state `+0x2BA`, clears `+0x2BC`, and clears bit 0 of `+0x2BE`. It builds `55 AA 02 D0` plus the two input bytes and calls writer `0x214C`. The writer returns immediately with `-1` when the UART handle at driver `+16` is zero. Ioctl 2 still returns through `0x184` and `0x15C` with result 0. The path does not wait for RX `0x50`.

RX `0x50` handler `0x13A0` stores a big-endian word at `+0x2BC` and copies payload byte 2 bit 0 into `+0x2BE` bit 0. It does not compare that word with the stored request. Branch `0x13C8` returns to the common receive loop at `0x1D18`. RX `0x13` separately maps payload byte 1 bit 7 into `+0x2BE` bit 1.

A UART halfword scan found stores only at `0x252C` (`+0x2BA`) and `0x13AC`/`0x2518` (`+0x2BC`). No UART halfword load of those fields was found. The bounded `app_root` scan of the shared state pointer found one store, two null checks, eleven address calculations at `+8` and three halfword reads at `+0x2E`. It found no direct `app_root` read of `+0x2BA`, `+0x2BC` or `+0x2BE`. `init` retrieves the same pointer at `0x8C84` and stores it at `0xE1712500+0x70`. Later `init` consumers of that stored pointer were not fully classified. No identified callback, notification, amplifier activation or PE2 write belongs to these fields. The relationship is an asynchronous request/status exchange of unknown purpose. `0xD0` is not classified as an amplifier command.

## Direct command inventory

Desktop slot `0x620` is the UART_COM ioctl 2 wrapper at `0xD00C`. The bounded pattern found 19 `app_root` calls and five `init` calls. Neither `0xD0` nor `0xD2` appears in that pattern. The separate `app_root` UART_COM open at `0xA04` uses ioctl 16 at `0xA44`. Direct V7.33 builds fixed command `0xA8` for that ioctl. The scanner fails on unfamiliar call shapes. Other `ldr #0x620` hits are often not command calls. No other recovered `app_root`, `init` or `desktop` `mov r0,#0x9B` or `mov r0,#0xA4` site was found.

## Host 0x9B

Message id 0 enters `app_root` `0xC22C`. A failed window create returns. Success reaches `0xC264`. The path then issues FM ioctl `0xD3` with argument 1, requests `0x99` payload 0, requests `0x82` payload 0, retrieves the shared MCU state pointer without using that result for the constant, loads word `0x0000010B` from `0xC5B4`, stores it on the stack and requests `0x9B`.

The constant is little-endian in memory: bytes `0x0B` then `0x01`. V7.33 ioctl 2 compares `0x9B` at `0xFC` and calls builder `0x2640`, which copies those two bytes after `55 AA 02 9B`. Computed unsent frame: `55 AA 02 9B 0B 01 57`. The only identified UART command caller is `app_root` `0xC2B0`.

`init` literal `0x1888` is also `0x10B`. It is a printf line number on display-open failure, not a `0x9B` payload. `app_config.fex` and `app_config.bin` do not contain `0x10B` or `267`. No extracted `sys_config.fex` was present. The value is not proven to be a panel type, MCU feature, power state or startup mode. No RX handler compares `0x9B`. The saved capture has no host frames. No amplifier or A5 relationship was established. Linux names `0x9B` `tx_9b` and does not send it.

## Host 0xA4

Message id `0x13` enters `app_root` `0xC720`. The `0xA4` path requires a nonzero result from the call at `0xC74C`, a low halfword of `[r4,#12]` equal to `0x37`, and `0xBA4C` returning 0. `0xBA4C` returns the cached halfword at `0xC9E50` when that cache is nonzero. Otherwise it opens `b:\INPUT\KEY_IC`, calls ioctl 19, stores the halfword and prints `app root mcu_ver=0x%x`. The `0xA4` path therefore runs only while that cached MCU version is still 0.

Desktop slot `0x708` points to `0x8D64`, opens `b:\USER\UART_COM` and calls ioctl 15. Direct V7.33 ioctl 15 reprints the stored baud and reapplies UART ioctl command 3. The path then requests `0x82` payload 0, delays with SVC `0x10E` and argument 5, and requests `0xA4` with payload pointer 0. UART ioctl 2 has no special `0xA4` compare. Generic builder `0x27EC` sends length 1, the command byte and the first payload byte or 0. Computed unsent frame: `55 AA 01 A4 00 5B`. The only identified command caller is `app_root` `0xC7C4`. No RX handler compares `0xA4`. Amplifier, Bluetooth startup and MCU peripheral-power roles are not demonstrated.

## AUDIO FM D3 discrepancy

`app_root` `0xBF5C` opens `b:\AUDIO\FM`, issues ioctl `0xD3` with the caller argument, closes the handle and returns the ioctl result. The message-0 caller overwrites that result at `0xC26C`. The userspace ioctl wrapper at `0x985CC` is SVC `0x310`. Kernel translation of that SVC was not reconstructed.

Factory `audio.drv` registers `AUDIO\FM` with an operation table whose ioctl entry is `0x2480`. That handler accepts ioctl 1 and 2 only. Any other request returns `-1` if delivered unchanged. Other recovered FM ioctl sites use 1 or 2.

`AUDIO\PLAY` and `AUDIO\PLAY0` share the operation table whose ioctl entry is `0x345C`. That handler copies the command from `r1` to `r6` and then to `r2`. Compare `0x3570` accepts `0xD3` and stores the auxiliary argument at object `+0xD8`. Sample-copy code at `0x3EB4`, `0x3EE8` and `0x3F2C` reads that software field while copying or swapping channel samples. `AUDIO\CTRL` uses a different ioctl entry at `0x2020`. The second `app_root` immediate `0xD3` at `0xA161C` is a printf line number.

If the FM ioctl number is delivered unchanged, the startup `0xD3` request is rejected by the FM handler. The PLAY `0xD3` path is a software channel-swap flag. Neither path was shown to enable analog playback, external circuitry or the cabin amplifier. The startup caller discards the FM result.

## Factory startup versus Linux 0096

Verified factory software order recovered so far:

1. `init` drives PE2 high, then requests `0x82`.
2. `app_root` message 0 issues FM ioctl `0xD3`, then `0x99`, `0x82` and `0x9B`.
3. `app_root` message `0x13` can reapply UART baud, request `0x82`, delay, and request `0xA4`.
4. Mute `0x83`/`0x84`, AuxDevice routing, SoC codec configuration and PE2 standby/restore remain separate paths.

Linux 0096 listens on UART2 at 460800, keeps MCU transmit gated, leaves PE2 observe-only, and does not send `0x82`, `0x99`, `0x9B`, `0xA4`, `0x83`, `0x84` or `0x0F`. Those missing factory software requests are proven as factory code. They are not proven causes of cabin silence. 0093 already applied recovered AuxDevice factory startup and the cabin stayed silent.

Distinguish software enable requests, successful function returns, actual UART delivery, SoC codec configuration, electrical analog output, internal amplifier power or standby, external A5 activation, and audible cabin sound. Do not assume the internal amplifier and A5 share one control circuit.

## 0096

No new 0096 implementation defect was found. Initramfs `3FBADF485C3CE326E2493A73B7494065D9D6E4585E1D08C053070A117CDF35BD` (4725478 bytes) and boot script `AD16746B63E622B51D3019D7258710E2D75D9807981E7C8BC1C3937F491A2ADA` (19434 bytes) stay unchanged. Do not write the card until Abe approves that write.
