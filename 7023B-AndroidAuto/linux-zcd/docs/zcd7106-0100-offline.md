# 0100 offline speaker investigation

Abe later approved the 0100 Disk 1 write. Installed p2 `9C1E312858B667E3764FC53FDFF00C0496D9675DA505C60FFE08BB11F535FDD8`. Live initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72`. FAT script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5`. p3 stayed `03B0207BAA582CC154D61AAE313FCF04D4C6C47888EA62F91399C7D440B66FA4`. Boot magic `eGON.BT0`. Card safely ejected.

The 0100 radio boot finished. Read-only return: p2 unchanged, p3 `E1518AC3F5CE762B40B37173293C384A8D76A1018A79A9023D4A0B2E1DF5BDB7`. Ten AUDIO runs accepted 96000 frames and drained. The hearing prompt appeared. Abe tapped NOT HEARD on every route. FM reception PASS, Abe tapped SKIP. Cabin FAIL stands. MCU, UART, I2C, codec and amplifier commands were not transmitted. PE2 and A5 were not driven. Gain stayed at volume 20. SPI and MCU firmware were not written. Do not repeat 0100.

## Codex 8b8460c

Independent review of `codex/0100-proof` commit `8b8460c` against base `0d612e9`.

The repair is directionally correct. The menu no longer uses `tail`. PID proof uses `sed`. PCM watch uses `grep 'PCM POINTERS' | sed -n '$p'`. Multiple player IDs fail the comparison.

Independently reproduced:

- Shell syntax passed.
- Restricted host replay accepted 9/9 saved 0099 playback verdicts.
- The original Codex negative set rejected 45/45 altered cases. The integrated replay now also rejects xrun and expects 54 negatives on the host check, and 72 packaged negatives.

Codex claims that did not hold:

- Routing tests were 4/5 without a host `zcd-aux` binary. The 5/5 claim required that binary.
- The original replay used host `/usr/bin/grep` and `/usr/bin/sed`.
- The original gate still required hardcoded `requested=48000 accepted=48000`.
- Codex left `dirname` in `helper_path`. The 0099 package also omitted `dirname`, `basename`, `stat` and `readlink` symlinks.
- The original repair did not exercise the hearing screen.

## Additional defects closed in 0100

- Hearing proof now uses the WAV frame count. Two seconds at 48 kHz is 96000 frames.
- Analog output stays unmuted until HEARD, NOT HEARD, SKIP or STOP.
- Per-run hearing files keep earlier results when a later route overwrites the latest route file.
- Host `test_0096_playback.py` now expects the 0100 car-speaker prompt.
- Packaged validation runs ARM BusyBox under qemu with `QEMU_LD_PREFIX`. Host tools stay off the guest PATH.

## Packaged hearing proof

`PACKAGED_COMMANDS_OK` against the 0100 initramfs and live BusyBox `--list`.

`PACKAGED_RUNTIME_OK`:

- 9/9 saved 0099 logs accepted, 72 packaged negatives rejected
- all nine 0099 logs reached NOT HEARD through the live menu path
- touchscreen taps saved HEARD, NOT HEARD, REPEAT and SKIP
- STOP, empty log, stale/duplicate PID, 96000-frame proof, and failed shutdown were classified correctly

## Enabled 0100 tests

Each enabled test has a unique ID and a two-second tone at volume 20, except where noted.

| ID | Purpose |
|---|---|
| A0100-DAC2S | Direct stereo DAC to headphone pins |
| A0100-MIX2S | Analog mixer path, FM and Line In off |
| A0100-LEFT2S | Left WAV channel only |
| A0100-RIGHT2S | Right WAV channel only |
| A0100-MOD9 | Factory ioctl 9 saved-flag-0 media modifier `0x4D` |
| A0100-BAL0 | Factory balance 0, fade 15 |
| A0100-BAL30 | Factory balance 30, fade 15 |
| A0100-FAD0 | Factory balance 15, fade 0 |
| A0100-FAD30 | Factory balance 15, fade 30 |

DAC, mixer, left and right share the SoC headphone pins and then the unread analog/enable path. 0100 repeats them with two-second tones, a working hearing prompt, and hearing hold. That is the meaningful change from 0099.

IOCTL 9, balance and fade are factory-verified AuxDevice stages that 0099 did not apply. Physical speaker labels remain unverified.

## Disabled tests

- AuxDevice `0x43` is factory shutdown, not a speaker route.
- Raw `0x46`/`0x4D` without the ioctl 9 path.
- Individual speaker ioctls 10-13. Mapping is unverified.
- LINE IN without a cable.
- Bluetooth as a PCM substitute.
- LINEOUT. suniv has headphone pins only.
- I2S on PD7-PD11 while the panel is on.
- MCU `0x83`/`0x84`.
- PE2 drive.
- A5 drive.
- Gain experiments.
- FM listen. 0099 FM NOT HEARD stands.

## Amplifier, MCU and PE2

The amplifier enable circuit is not identified.

Factory software raises PE2 before `0x82`, loads audio, mutes with `0x83` during resource init, then conditionally unmutes with `0x84`. Those are software sequences. No recovered `display.drv` call uses PE2. Saved Linux boots left PE2 at mux 7, data 0. No verified factory operating condition requires speaker audio with PE2 low. PE2 is not proven to be amplifier standby, supply enable, processor enable, Bluetooth enable, accessory power, or A5.

MCU `0x84` is not technically qualified for transmission. Known: frame `55 AA 01 84 00 7B`, factory sender desktop `0xD8FC`, UART_COM V7.33 ioctl 2 writer, checksum rule. Missing: MCU V129.49 firmware, a listen-only factory UART capture of an actual `0x84` on this radio, ACK or electrical proof, and recovery after a failed unmute.

Resolve the remaining uncertainty in this order:

1. Listen-only factory boot UART capture while Abe uses factory speakers.
2. Confirm whether `0x83` and `0x84` appear, with timestamps relative to PE2 if a later approved observe method exists.
3. Only then consider a separately named, technically checked, single-command experiment.

Both PE2 high and MCU `0x84` appear in the factory sequence. Neither electrical necessity is proven. Do not assume they share one enable circuit.

## Gain

0099 live DAC and mixer: DVOL 43 = -49.88 dB, HPVOL 20 = -43 dB, combined -92.88 dB. WAV peak -18.27 dBFS. Estimated headphone -111.15 dBFS before AuxDevice attenuation. FM analog bypasses DAC attenuation and still uses HPVOL 20, estimated -61.27 dBFS. Factory UI 20 maps HPVOL 39 = -24 dB. PLAY 57 maps HPVOL 59 = -4 dB. Linux is 19 dB quieter than factory UI 20 at the headphone stage.

Gain alone cannot explain complete silence: FM bypassed DAC and stayed silent, and 0073 used higher DAC/HP and stayed silent. A future gain investigation stays disabled. If later approved, compare stepped HPVOL/DVOL at the existing ceiling, never above UI 30, after the enable path is identified.

## Driver

The active Linux suniv codec drives headphone pins. Speaker DAPM calls optional `allwinner,pa`. The installed board description has no PA GPIO, so no pin is driven. No genuine compatible replacement driver was identified. Do not unload and replace the live driver.

## Package

Build `ZCD7106-20261227-0100`. Initramfs `EC58D467E913448ED021F535BC3AB1814BCA17DF78D2F38422EF57A3DEA89D72` (5034639 bytes). Boot script `547030B5F8A2337C8ED55B76873FAB8D5EA3BBD8F4A5B4B2052F45DA9473E1C5` (19434 bytes). Boot command `C8AC3E4E07930C1BBBDD1B97D99F2FB8695CFDC6A5A2EF78473841C0E22AA2E5`. Init `3AA874F7A6C26042DB76A5EFD1D414F7678F7F82ED7D45CCA07B2A96505D6543`. Player unchanged `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Menu `9FAF8F0DB0D26EDFF510A2DC576B368CA9F9B29BE712920A8819F2163A2F6F90`. Audio helper `6A02E785118F2723825B147955F30CEBD50D0A64360938217977C3531283DB53`. Unpacked 12430585 bytes. `PREDEPLOY_0100_OK`. Do not write the card. Do not send Abe until a later write is approved.
