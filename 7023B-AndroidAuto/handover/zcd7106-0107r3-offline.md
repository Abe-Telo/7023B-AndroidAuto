# ZCD7106 0107R3 offline package

| Item | Value |
|---|---|
| Build | `ZCD7106-20261230-0107R3` |
| Location | `f1c200s-linux-zcd/output/0107r3` |
| Initramfs `zcd-0103.cpio.gz` | `027753753C174C39684E612EAF2EB4A1871A8F671D7C48FBA545E99B7BF2924F` (5797446 bytes) |
| Boot script `f1c-boot-0103.scr` | `3B3499EC19DDF2678F39011F866B5DC1A05C214DABBC45AB130930808FFDA10E` (19309 bytes) |
| Source commit (PR41 repair) | `460f6a69cd91e26c6b6420363474c78db2fef4fb` |
| Boot command `f1c-boot-0103.cmd` | `24B45C85CAFC473F4E1999CE50249FCCAB0AE030426BAE0398630290A34121EB` (19237 bytes) |
| Packaged player `zcd-play` | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes) |
| Packaged UI `zcd-highlander` | `72E64238C61F1FB49AD6245CA0E4273C844ADA3A41DDDCFDB52CC3C7F1D315EA` (1135548 bytes) |
| Superseded initramfs | `1092B40FFB27E76BE050C7FB3AF0653887514841B6E33523013DA2F3B62EF7FA` (5797442 bytes) |
| Superseded UI | `1461124770A031A077CE42A687D3B458DE67809BEB31A56AF27837E286D52749` (1135544 bytes) |
| Packaged panel service `zcd-panel-svc` | `68D99E391EC47AC676CB1B7807B2D5C01EEB61E052456244378666D491E498BA` (674052 bytes) |
| Packaged init | `DCF6E8661DEECCC1BAB88FD74EBF0DC4B708D71E13BEF312396B687A44FECF0A` (633092 bytes) |
| Splash `zcd-splash.zsp` | `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90` (99457 bytes) |
| Highlander art `highlander.zrgb` | `7BE97F1D507B762E851F5F3F42F9C895BC67A91D16F33E9D221EDFD8642ED794` (1121911 bytes) |
| Packaged touch cal | `invert_x 1` |
| Preserved 0107R2 initramfs | `EDC98F99148F1E00378A7FDA8DE82AAA2EBAEC0B7BC19B76C02F2EC2F21447D6` (5585877 bytes) |
| Preserved 0107R2 boot script | `5CE916363C217A58F5D59B94EE83A4F9E63FCCDF11DED7F89DFA922F61DF04DC` (19295 bytes) |

The SD card was not accessed or written for this rebuild. The card still holds 0107R2. Last recorded boot magic remains `eGON.BT0`. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No UART, I2C, SPI, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer.

## Verdict

Codex `47fc290` is accepted with repairs. Missing-art fallback, Back padding, reverse enter/exit logging and stale-event timestamp filtering are kept. Production compile now embeds the packaged ZRGB whenever that file is present, without depending on an unset environment variable. A successful load is cached. Load failures log path, errno and reason. Duplicate `2007 HIGHLANDER` is removed. MCU event-id restart is kept so a same-window real event with a lower id is not hidden. Stale `0x13` is not a panel PASS.

Codex `0128b71` is accepted with repairs. Routine kernel messages stay off the framebuffer by dropping `console=tty0`. `loglevel=4` is not used, so warning, info and debug remain in dmesg/kmsg. Serial console `ttyS0`, cursor hide and recovery stay.

Codex `73559a9` and `b580cf6` were not integrated. The stronger WAV is +12.25 dB and unauthorized. Production playback stays the existing streamed player.

## What this rebuild changes

Home draws the silver Highlander illustration in day and night. Headlamps on the illustrated vehicle light with a forward glow when physical headlights are on, and go dark when they are off. The status icon stays secondary.

Splash load failures log path, errno and reason. Linux waits for `/dev/fb0`, draws the Toyota logo as early as supported, and keeps it until the production UI is ready. Startup text does not overwrite a successful splash. The current boot script has no pre-Linux logo. No new bootloader was added.

Touch Back and Home padding covers the saved 0107R2 miss band. Hits use saved miss coordinates and edges, not only centers. Press feedback, slider drag, short tap versus long press versus drag, and previous-screen restore are implemented. Touch cal stays `invert_x 1`. After PR 41 repair, each `/tmp/zcd-ui-touch.live` snapshot is read once and unlinked so stale `up` does not redraw every loop. Phone-page long-press lines are redacted like tap lines.

Clock rejects MCU year 2020. A selected manual clock advances, persists year/month/day/hour/minute/second, and is not silently overridden by MCU or phone time. 12/24 hour remains. Phone time is read only from a real phone-time file. MCU `0x80` is not sent. Diagnostic timestamps use a valid UI clock when one exists.

Bluetooth shows title, artist and album, a fallback artwork panel, and elapsed/total from verified `0x33`/`0x34` with an updating progress bar. No album-art claim. No seek control.

Panel factory mappings stay. Learning remains for unresolved inputs. Software handlers exist for short/hold NEXT/PREVIOUS, knob push mute, knob hold sound settings, MODE short Home or source cycle, and optional factory SEL. They are not bound without a real `0x10`/`0x11` or learned event. Knob push is not defaulted to `0x0B`.

Production gain stays DVOL 43, mixer 20, HPVOL 20. Progressive gain comparison and restore stay. Raised digital and analog gain are never combined. Bluetooth and FM routes stay. Factory PLAY cache, HPCOM/COMPTEN and MCU unmute timing were investigated offline. No verified missing production init/routing operation was added.

`ui.log` and reverse enter/exit persist to p3 with bounded rotation. Art and splash failures, touch hits/misses, panel evidence, source changes and audio failures are logged. Previous boot evidence is kept. Private data stays redacted.

## Offline results

`UI_TESTS passed=84 failed=0`. `UI_0107_TESTS passed=76 failed=0`. `UI_0107R3_TESTS passed=71 failed=0`. `PANEL_TESTS_OK`. `PANEL_UI_TESTS passed=35 failed=0`. `RETURN_UI_OK`. `FEATURES_OK`. `PAGES=35 CENTERS=312 MISSES=0`. `HIGHLANDER_HOME_ART_OK`. `FOCUSED_GAIN_OK`. `GAIN_RECOVER_OK`. `PACKAGE_TESTS passed=437 failed=0`. `PREDEPLOY_0103_OK`. `RUN_0103_OFFLINE_OK`. `DIAG_LIVE_OK`. `RUN_0107R3_OFFLINE_OK`. `TOUCH_LIVE_REPLAY_OK`. Unpacked 13331227 bytes, gzip 5797446 bytes, available RAM 26696 kB.

These results are offline, host and package tests. They are not a vehicle verification. Host Home screenshots show file art and builtin fallback, headlights off and on. Live 0107R3 art load, splash errno, Back hits, clock advance and Linux cabin tone remain unproven until a radio boot.

## Install

Do not write the card until Codex reviews 0107R3 and Abe approves that write. Do not send Abe to the car. Do not repeat 0107R2.
