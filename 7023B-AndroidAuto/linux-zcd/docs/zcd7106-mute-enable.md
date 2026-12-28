# Factory mute and enable paths, 2026-12-27

This offline pass decoded factory mute and enable software on this radio's extracted firmware. No card write, MCU transmit, GPIO write, or gain change was made. Cabin sound remains FAIL. These are code paths. They do not prove cabin unmute.

Reproduce with:

```
python3 tools/audio/audit_mute_enable.py EXTRACTED SPI
python3 tools/audio/test_mute_enable.py
```

Pinned hashes: `app_root` `8b6774da…a34b`, `desktop.mod` `9f83faa2…a1ce`, `init` `f3aa9997…1536`, `audio.drv` `ff0d51a5…2550`, decoded `AuxDevice.drv` `4be5ea6f…04f3`, packed `AuxDevice.drv` `cc4f17bc…c622`, `app_config.fex` `378bac40…d9ff`. SPI backup remains `0D7C0ED9…21498`.

## Four separate mute stages

Factory software keeps these stages separate.

1. Host MCU request through desktop slot `0x628` / helper `0xD8FC`. Request 0 selects `0x83`. Request 1 selects `0x84` only when record 10 is present, the selected cached level is nonzero, and inhibit is clear.
2. AuxDevice volume at slave `0x44`. UI volume 0 writes packed table byte `0x3F`.
3. AuxDevice speaker attenuation. Identity table `0x1E5F` maps step 0 through 31 onto itself. The helpers clamp above `0x20` to `0x1F`, then OR `0x80`, `0xA0`, `0xC0`, or `0xE0`. Maximum attenuation therefore produces `0x9F`, `0xBF`, `0xDF`, and `0xFF`.
4. SoC codec headphone bits. `audio.drv` sets bits 26 and 27 on analog/play paths and clears them at `0x8030` / `0x803C`. The strings `pa mute!` and `paNotMuteBit` name the SoC codec PA, not the cabin amplifier.

Linux `plan-mute` sends the reconstructed five-byte set `0x3F 0x9F 0xBF 0xDF 0xFF`. That set is not stored as a packed constant and is not produced by one AuxDevice ioctl. AuxDevice ioctl 2 is a stub: `0xD0` returns 0 and writes nothing.

## MCU helper `0xD8FC`

Slot `0x628` exports `0xD8FC`. The helper caches the Boolean request at state+8 before the later checks. Request 0 selects host `0x83` payload 0. Request 1 calls record getter `0xC7DC` with index 10. Index 10 is a settings record lookup. It is not a 10-tick delay. The older 0093 note that described a delay is superseded by this lookup and by the later gate audit.

If the record is missing, the selected cached level is 0, or inhibit getter `0xB5E0` returns 1, the helper still selects `0x83`. Otherwise it selects `0x84`. Send helper `0xD00C` opens `b:\USER\UART_COM` and uses ioctl 2. The send result is discarded. The helper returns 0. Cached enable does not prove physical unmute.

Desktop `mov r0,#0x83` and `mov r0,#0x84` remain only at `0xD914` and `0xD974`. App_root `0x72848` and `0x72858` store those same immediates on the stack as GUI values. They are not UART mute commands.

All 73 proven app_root slot `0x628` calls use immediate 0 or 1: 43 request mute, 30 request enable. Desktop internal callers are `0x13C4` and `0x13FC`. FM retune saves the previous request, requests mute, issues FM ioctl 11, delays argument 30, and restores enable only when the saved request was nonzero.

Computed frames, not sent: `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`. Cabin behavior stays unverified.

## Init, LINE IN, and nearby host commands

`init` `0x2A50` sets the stored level, then requests enable only when that level is nonzero. Shutdown `0x9C78` requests mute, then selects source `0x43`. After a delay it sends host `0x9A`, then `0x98`. Those shutdown commands stay separate from mute. `init` `0xA23C` requests mute when `[r4+0x10]` is 0 and later calls the helper at `0xA280`. `init` `0xA77C` requests mute during resource load. `init` `0xA4C8` sends host `0x9F` through slot `0x620`. `init` startup `0x514` sends host `0x82`. Inhibit getter `0x648` is read at `0x3604`, `0x3B8C`, and `0x4150`.

LINE IN start `0xF438` opens `b:\AUDIO\FM`, prints `LINE IN START succeed!`, and sends host `0x96` payload 0. LINE IN stop `0xF524` requests mute, sends host `0x97` payload 0, then requests mute again. The only app_root `mov r0,#0x97` is that LINE IN stop site. Other `0x96` immediates are GUI coordinates. Meanings of `0x96` and `0x97` stay UNKNOWN on the MCU. V7.33 ioctl 2 treats host `0x9F` as the `UART_UPDATA!` update-start path. AuxDevice speaker byte `0x9F` is a separate I2C command. Those host bytes stay unsent. See `zcd7106-factory-linux-enable.md`.

Desktop slots `0x6BC`, `0x6C0`, and `0x6C4` export Bluetooth helpers that can send host `0x88` or `0x8B`. Those bytes stay separate from mute.

`app_config.fex` stores `SelMuteflag=1`. The comment says 0 leaves the menu on MUTE and 1 returns to the previous menu. That key is UI navigation. It is not the MCU mute helper.

Standby `0x93A24` requests mute before the later PE2 and `0x9A` steps. Volume step to 0 at `0x3DC40` requests mute before the AuxDevice level write. Direct level 0 at `0x3CCF0` requests mute. Bluetooth `0x12370` clears inhibit, requests enable, then selects source `0x50`.

## AuxDevice ioctl map

| ioctl | Body | Role |
|---|---|---|
| 1 | `0x16C` → `0x00` → `0xF20` | First open: source twice, speaker group, tone, volume. `MOpen` `0x4` also calls `0xF20`. |
| 2 | `0xD0` | Stub, returns 0 |
| 4 | source | Desktop slot `0x600` |
| 5 | volume | Desktop slot `0x604`, packed table at `0xB30` |
| 6–8 | input / bass / treble | Desktop slots `0x608` / `0x60C` / `0x610` |
| 9 | source modifier | OR `0x40` or `0x44` |
| 10–13 | one speaker each | Desktop slots `0x6F8` / `0x6FC` / `0x700` / `0x704` |
| 14–15 | fade fields | Desktop slots `0x614` / `0x618` |

Independent remaining-research recount of `MIoctrl` at `0x104` uses ARM PC+8 on the `ADDLS PC, PC, R1 LSL 2` at `0x124`. Ioctl 0 therefore lands on `0x12C`. Ioctl 1 still goes `0x16C` → `0x00` → `0xF20`, and ioctl 4 still reaches the source body. Counting the table from `0x128` is the off-by-one that made those desktop callers look unmatched. See `zcd7106-remaining-mcu-research.md`.

First-open and fade helper `0xD4C` compute four speaker attenuations from balance and fade, then pack them at `0xBC8`. A balance or fade step of 15 or more selects maximum attenuation for that pair. That is speaker-group attenuation. It is not the MCU mute helper.

Ioctl wrappers still return 0 after the write helper. A software success does not prove bus delivery.

## What this does not finish

Cabin FAIL stands. 0096 AUDIO NOT HEARD stands. Linux 0096 never sent factory `0x83` or `0x84`. That omission can leave a factory mute request in place if the MCU kept that state. It is not proven to be the cause of silence. AuxDevice volume 0 and speaker max attenuation are also factory mute actions, and Linux 0096 used reconstructed restore bytes rather than the factory ioctl sequence. Codec headphone bits, PCM duration, PE2, A5, and the unread amplifier remain separate. No new car test is authorized. Do not transmit `0x82`, `0x83`, `0x84`, `0x88`, `0x8B`, `0x96`, `0x97`, `0x98`, `0x99`, `0x9A`, or `0x9F`. Do not drive PE2 or A5. Do not raise gain. Do not repeat 0096.
