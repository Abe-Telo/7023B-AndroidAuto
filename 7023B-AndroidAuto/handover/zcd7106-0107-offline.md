# ZCD7106 0107 offline package

| Item | Value |
|---|---|
| Build | `ZCD7106-20261228-0107` |
| Location | `f1c200s-linux-zcd/output/0107` |
| Initramfs `zcd-0103.cpio.gz` | `FF45E14B74845E9A75DA2DE626DECAD9E723672F16307879F06BDAFA5F6E5FE8` (5237286 bytes) |
| Boot script `f1c-boot-0103.scr` | `679F46323D6214651A919FBA11124B0F5A8076EC8A0E34DBC3D6EA3C49B159B8` (19295 bytes) |
| Boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes) |
| Packaged player `zcd-play` | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes) |
| Packaged UI `zcd-highlander` | `D007D7FDEAFF7E4659D5C5F54737F388559D1A5BCCB9F7BC8BCF2C2EA67E540E` (784404 bytes) |
| Packaged touch cal | `invert_x 1`, SHA-256 `0F9E249708C94D82D06DF13005BF7095DFB7624350A3662D2F357B88999746E0` |
| Preserved 0106 initramfs | `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` (5225051 bytes) |
| Preserved 0106 player | `C1FF22D5E84687729F27D71E40E50EC31B700F13C0A061B0883B31F9830DD2A3` (18896 bytes) |

The SD card was not accessed or written. Last recorded card boot magic remains `eGON.BT0` from the 0106 return. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No UART, I2C, SPI, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer.

## Codex verdicts

`710c097` is partially confirmed. Integrated: packaged `invert_x 1`, offscreen present, tap claim, larger Confirm and Cancel, and diagnostic exit status 20 so FINISH does not restart production. Clock, chip-side sound and PE11 labels from that commit were not taken as finished.

`e731bd3` is partially confirmed and integrated. The WAV stays open and is read one period at a time. Host player tests were 12/12, the kernel model 7/7, ARM sync printed `ARM_SYNC_PTR_REPLAY_OK`, and 14 drain fixtures passed. The 48 MiB case is a host mock under a 16 MiB limit. The packaged player hash differs from the 0106 player and contains the stream marker. Linux cabin audio remains physically unconfirmed.

`d43368c` is partially confirmed and not used as duration evidence. Profile 0 and length 6 match factory KEY_IC. Payload byte 0 is table type. `0x10` is press and `0x11` is release. Hold time is measured from press to release. No button mapping is assigned. MODE/HOME/POWER remains one button.

`6363e49` is partially confirmed and was not integrated as-is. Verified pieces were rewritten into 0107 after the blocking defects below were repaired. Dirty files after that commit were left in the Codex worktree and were not copied.

## What 0107 does

Sound: bass, treble, loudness, balance, fade, EQ, volume and mute go through the existing factory Aux plans. A failed volume change restores the previous volume and sends that volume again. A failed tone, loudness or speaker change rolls the preference back and reapplies it. Mute still skips `0x84`. A failed route does not unmute.

EQ pairs are `(0,0)`, `(3,1)`, `(4,6)`, `(0,4)`. Labels stay User, Classic, Rock, Pop. Custom bass or treble leaves preset mode.

MCU transmit waits for a result with the same sequence and command, drops a stale result, and times out. The result still proves a local UART write only.

Media: USB and a second SD device are discovered from present block names. Exact `sda1` and `mmcblk1p1` nodes are not assumed. `mmcblk0` is never mounted for music. The player status stays "waiting for RUNNING" until the log shows PCM state 3. AUX uses factory source `0x41`. AV stays unavailable.

Four FM presets persist. Startup restore can be cancelled by a tap, a call or leaving Home. A call unmounts media and remounts it afterward. Reverse stops file playback and keeps the mount.

Clock priority is a fresh phone-time sample, then an MCU calendar from 2024 through 2030, then a manual clock. The 2020-01-07 MCU date is rejected. No phone-time producer exists. No MCU clock write was added.

Backlight is written only when exactly one provider exists. Otherwise the setting is a UI shade. The Toyota logo preference is read after p3 when that mount works. `logo=0` disables the splash. A failed p3 mount still shows the default splash.

Camera reverse writes session `show=1`. A missing show file still hides the preview; that defect was reproduced. Automatic reverse on 0106 remains physically unconfirmed. PE11 labels keep the 0105R2 result: low in Reverse and high again in Park. PE11 is never driven. The camera owns `/dev/fb0` while reverse is active.

Vehicle headlights show LRADC as an unverified candidate. No fabricated vehicle signal is generated.

## Offline results

`UI_TESTS passed=84 failed=0`. `UI_0107_TESTS passed=72 failed=0`. `RETURN_UI_OK`. `FEATURES_OK`. `PACKAGE_TESTS passed=411 failed=0`. `PREDEPLOY_0103_OK`. `RUN_0103_OFFLINE_OK`.

Host feature tests intercept AuxDevice and do not prove a live I2C or UART write. Do not install this package until Abe approves that write. Do not repeat 0105R2 or the unchanged 0106 AUDIO test.
