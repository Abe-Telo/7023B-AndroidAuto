# 0093 factory audio startup and hardware integration

Prepared offline on 2026-12-25 after the 0092 return. The card was not written. SPI and MCU were not written. MCU `0x83`/`0x84` stay unsent. No guessed UART bytes were transmitted.

## Why this revision exists

0092 sent the five listen paths at UI volume 30. AuxDevice slave `0x44` ACKed. Factory analog `OM_DACA=0xCC068614` read back. `tinyplay` returned 0. Abe heard nothing. Cabin sound FAIL stands.

Two software bugs were also recorded:

- Codec-tone set `SRC=codec`, so after mute it never sent AuxDevice source or volume.
- Bluetooth volume could increment a stale `audio.vol` reading. The first Bluetooth listen fell from UI 5 to UI 1.

0093 does not repeat those five listen paths and does not raise volume above 30. It applies the recovered factory AuxDevice startup, asks HEARD / NOT HEARD / REPEAT / SKIP, shows a reverse-camera preview, and maps the volume knob and touch volume onto recovered AuxDevice bytes.

## Factory audio startup recovered from firmware

Sources: `AuxDevice.drv`, `audio.drv`, `init.axf`, `desktop.mod`, `app_root.axf`. Decode logs: `output/0093/factory-audio-re.txt`, `factory-audio-boot.txt`, `factory-audio-deep.txt`.

### SoC codec

- `init.axf` loads `\drv\audio.drv` and opens `b:\AUDIO\CTRL`.
- ioctl `0x2D` is `CLOSE_DEV` with argument 1 on shutdown paths.
- `audio.drv` `paNotMuteBit` is the SoC codec PA, not a cabin amplifier GPIO.
- Factory analog value `OM_DACA=0xCC068614` is not a packed constant in `audio.drv`, `init.axf`, or `desktop.mod`. Linux already used that recovered live value.

### AuxDevice I2C

- Slave `0x44`, write address byte `0x88`, one command byte per transaction.
- Write helper `0x0900`. Callers go through `0x092c`. Bit-bang delay loop uses `0x32`.
- First-open helper `0xf20` is called from `0x0004`.
- Recovered first-open order: `src src 0x80 0xC0 0xA0 0xE0 0x67 0x77 vol 0x67 0x77`.
- Volume helper `0x0a28` clamps UI volume to `0x27` and looks up the packed table. UI 0 is `0x3F`. UI 20 is `0x13`. UI 30 is `0x09`.
- Speaker helpers clamp above `0x20` to `0x1f`, then OR `0x80` / `0xC0` / `0xA0` / `0xE0`.
- Mute bytes: `0x3F 0x9F 0xBF 0xDF 0xFF`.
- Desktop source setter `0x8330` accepts `0x41`, `0x42`, `0x43`, `0x49`, and `0x50`. Any other value becomes `0x49`. ioctl 1, then delay 10 ticks.
- Desktop volume helper `0x84A0` uses ioctl 5. Helper `0x83AC` uses ioctl 9 as a source modifier. Source switch `0x8408` uses ioctl 4.

Linux `zcd-aux` writes those recovered bytes only with `--execute` and `ZCD_AUX_EXECUTE=1`. Each byte is one I2C write, then 1 ms.

### Amplifier enable, power, standby, mute, routing

- Factory `sys_config` has no PA GPIO. `mute_para` count is 0.
- Factory software drives PE2 high at startup and low at standby or shutdown. That GPIO use is verified. PE2 is not identified as the external amplifier enable.
- Cabin routing recovered so far is AuxDevice source, speaker, tone, and volume bytes.
- Desktop mute helper `0xD8FC`: if the caller argument is 0, send MCU host `0x83`; otherwise delay 10 ticks, check mute flags, and send host `0x84`. Callers at `0x13c4` and `0x13fc`.
- Computed frames, not sent: `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`.
- Those MCU frames are the remaining unverified cabin mute/unmute candidates. Behavior is not established. 0093 does not transmit them.

The MCU may be responsible for cabin mute or unmute. That is not proven. AuxDevice I2C plus codec analog is recovered and was not sufficient on 0092.

### Comparison with Linux 0092

| Step | Factory | Linux 0092 | Linux 0093 |
|---|---|---|---|
| Codec path | `audio.drv` / `AUDIO\CTRL` | DAC route and analog write | Same recovered analog write |
| AuxDevice open | `0xf20` source twice, speakers, tone, volume | `0x49` and volume on later steps | Factory init order through `plan-vol` |
| Codec-only tone | Factory music uses `0x49` | `SRC=codec` left AuxDevice muted | Codec path still sends AuxDevice `plan-vol` |
| Mute | `0x3F 0x9F 0xBF 0xDF 0xFF` | Mute sent, codec step did not unmute AuxDevice | Mute restored with `plan-mute` |
| MCU mute/unmute | Desktop `0x83`/`0x84` | Unsent | Unsent |
| Volume ceiling | UI 0–39 | UI 30 | UI 30 |

## UART, MCU, and Bluetooth

Factory UART frame: `55 AA | length | command | payload | checksum`.

0092 UART2 captures:

- MCU 91 bytes
- Bluetooth connect 637, play 475, search 639, pause 474, disconnect 524
- All 0 `55 AA`

0092 and 0083 repeating family is `e3 24 | mode | trailer`, including `e32426fe`, `e324a6ff`, and `e324a6fe`. 0081 family is `e3 66`. Invert and XOR `0x55`/`0xAA` do not recover `55 AA`.

Factory Bluetooth audio uses AuxDevice source `0x50` after CAR-KIT play. Host `0x95` sends the name `CAR-KIT`: `55 AA 07 95 43 41 52 2D 4B 49 54 79`. Bluetooth volume UART command remains unrecovered. 0093 Bluetooth and MCU tests stay listen-only and parse the new captures. They do not transmit.

## What 0093 AUDIO START does

One interactive FACTORY STARTUP test:

1. Mute AuxDevice with `0x3F 0x9F 0xBF 0xDF 0xFF`.
2. Set codec DAC route and factory analog `OM_DACA=0xCC068614`.
3. Send recovered factory init at source `0x49`, starting muted.
4. Ramp UI volume to 30.
5. Play the 1 second tone twice.
6. Ask HEARD / NOT HEARD / REPEAT / SKIP.
7. Restore mute.

Touch VOL UP / VOL DOWN re-read live `audio.vol` before changing it, then log `COMMAND touch volume AuxDevice plan-vol`. The listen helper applies that live volume on the next recovered `plan-vol`.

RUN ALL skips this interactive listen.

## Other hardware in this image

- CAMERA loads `v4l2-jpeg`, `sunxi-cedrus`, and `sun4i_tvd`, opens only a TVD-named node, captures input 1, and shows an 8 second preview. Live 0092 `/dev/video0` is `sun4i-frontend-m2m`. The preview refuses a non-TVD node. The screen then asks SEEN / NOT SEEN / REPEAT / SKIP.
- CONTROLS starts muted, maps knob `REL_WHEEL` delta onto AuxDevice `plan-vol` with ceiling 30, shows live UI volume, watches keys, then restores `plan-mute`.
- MCU and Bluetooth stay listen-only.

## Packaged RAM utilities

The packaged gzip was unpacked and checked. These files are present and executable:

- `/bin/devmem`, `/bin/touch` → BusyBox
- `/sbin/insmod`, `/sbin/lsmod`, `/sbin/rmmod`, `/sbin/modprobe` → BusyBox
- `/usr/bin/i2cget`, `/usr/bin/i2cset`, `/usr/bin/i2cdump`, `/usr/bin/i2cdetect` → `../../bin/busybox`
- `tinymix`, `tinyplay`, `zcd-aux.bin`, `zcd-fm.bin`, `zcd-reg`, `zcd-input-watch`
- `zcd-cam-preview`, `zcd-camera-preview.sh`, `zcd-mcu-parse`
- TVD, cedrus, and `v4l2-jpeg` modules
- tone file `zcd-tone-low.wav`, 1.000 second, stereo 16-bit 48 kHz

qemu-arm is not installed on the build host, so ARM binaries were checked as executable ARM ELF files. They were not run on the PC.

## Host validation

- `PASS audio_listen_host`
- `PASS production_dispatch`
- `PASS host_0093_ram`
- `MEMORY_0093_OK`
- `IMAGE_CHECK_OK`
- `PREDEPLOY_0093_OK`

Initramfs `B0C66571B80ED41F58266954F3097288A19CB60E5B4C1A5126DDAB28D9A4E14B`. Boot script `85ED527370D4BA1B6E785DC769C9B16BF9681A4DACD4AB7C60B4A788C82D9E15`. In-place initramfs `0x81000000-0x814282C8`. Kernel remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`.

Abe approved the 0093 write. Installed p2 `5841C1380C4E6325AC42BD7C2FAFCCA2B269265F96A9A0C6F28DB79350265F60`. p3 stayed `733C99047E95EEF27354F654010DF029D7881B682670E0A6E1687A9FB946728A` at install.

## 0093 return

The 0093 car test ran. Return p2 still matches the installed image. Return p3 is `D816128F8575232893F90C1376E64020DE41F4CCDCAD6B9EFA80AA662827F6C6`. Factory startup sent mute, source `0x49`, speaker bytes `0x80 0xC0 0xA0 0xE0`, ramp to UI 30, and chip volume `0x09`. All of those I2C writes ACKed. Factory analog `OM_DACA=0xCC068614` read back. `tinyplay` returned `rc=0` twice. Abe marked NOT HEARD. Cabin sound FAIL stands. MCU `0x83`/`0x84` stayed unsent. A5 was not driven. Camera preview failed because `basename` is missing from the RAM image. The card was not rewritten on return.
