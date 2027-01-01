# 0108 car return for Codex

Read-only return after the first `ZCD7106-20261231-0108` radio boot. Finished 2027-01-01 about 1:10 PM ET. The card was not written, SPI and MCU firmware were not written, and no hardware command was sent from this computer. Saved copies live under `f1c200s-linux-zcd/output/0108-return/`. The card is still in the Realtek reader. `D:` is mounted. The card was not ejected.

Keep factory evidence, the installed package, offline verification, and owner-confirmed physical behavior separate. A skipped test is untested. Linux cabin tone stays unconfirmed.

## Disk identity

| Disk | Identity | Size | Role |
| --- | --- | --- | --- |
| Disk 0 | `SDDPTQD-1T00-1124-WD` NVMe | 1024209543168 | boot/system; not touched |
| Disk 1 | Realtek PCIE Card Reader SCSI | 127865454592 | card present; not boot, not system |

Layout matches the 0108 install: p1 offset 524288 size 8388608 letter D, p2 offset 8912896 size 536870912, p3 offset 545783808 size 67108864.

## Hashes

| Item | Install | Live return | Result |
| --- | --- | --- | --- |
| p2 SHA-256 | `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A` | same | unchanged |
| initramfs `zcd-0103.cpio.gz` | `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes) | same | unchanged |
| live flag | `ZCD7106-20261231-0108` | same | 0108 still the live package |
| Wi-Fi kit `p2/boot/zcd-wifi-0108.tar.gz` | `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52` (1303843 bytes) | same | archive present |
| 0107R3 recovery initramfs | `76EFC7ED1C6E5D65BFED94DE605FBC360202A0E4764FA8033FCB922A70973AA5` | same | unchanged |
| FAT `f1c-boot.scr` | `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1` | same | unchanged |
| `zImage` | `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508` | same | unchanged |
| 12 MHz DTB | `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC` | same | unchanged |
| p3 SHA-256 | `91746B885A3B5A13BBD06793A10F7C4C7F4E3D40D8D0FA01289D89E6E8946654` | `F0288F45A1AF2D11561406E8E486C4FE1BD000A1C02BDFCA391DA2961CD88138` | radio wrote results |
| boot area / boot magic | last recorded `9F8B37FC...` / `eGON.BT0` | unread | `PhysicalDrive1` access denied |
| SPI backup | `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` | same | unchanged |

The card still holds 0108. The radio changed p3 only.

## Boot

0108 actually booted. This was a production UI session, not the diagnostic menu.

- `p3/zcd-ui/boots.log` adds `boot=c21c4665-f006-45be-8130-a5af7a0f7786 rev=ZCD7106-20261231-0108` after the earlier 0107R3 boot `8f30d2be-1b44-4eb8-92aa-54caf19a2b4f`
- `boot.id` is `c21c4665-f006-45be-8130-a5af7a0f7786`
- New directory `p3/ZCD7106-20261231-0108/`
- `ui.log` and `checkpoint.log` persist for this boot
- Last checkpoint `at=1715230` on Home, about 29 minutes
- `ui.log` ends with `UI save and shutdown`
- `ram-init.log` records `menu exited status=0` and `results synchronized before detach`

Radio timestamps are `1970-01-01` because the MCU clock year is 2020 and the saved clock is manual. MCU `0x12` payload `07 E4 01 0A` is 2020-01-10.

## Owner notes and log match

Abe reported these observations after the trip. They are owner reports until a log line confirms the same event.

| Owner note | Log match | Classification |
| --- | --- | --- |
| Wi-Fi page said `wifi package missing or invalid` | That exact string is the worker `stage()` failure message. Worker stdout/stderr go to `/dev/null`. Status lives in RAM `/tmp/zcd-net/status` and was not saved to p3. Return p2 still holds the approved archive and pin. | FAIL. Archive is not missing on the returned card. Live stage failure cause is unlogged. |
| `30 detected / no drivers` | UI string is `T3U detected / no driver`. Checkpoints stay `t3u=1 driver=0 netdev=0 ipv4=0` while the adapter is present. | FAIL. Adapter enumerated. Driver never bound. |
| Android Auto runtime about 45 seconds, counted as progress | Background check passed in 36632 ms. Manual check passed in 46098 ms. Both `LEHU check passed` status 0. | Runtime check PASS. Not projection. |
| Faint sound and pops, possibly at D, later hard to hear and not duplicated | Code D is digital DVOL 24. Attempts 7-10, 12, 29-33 ran. Abe tapped `CLICK OR POP` on D attempts 8 and 33. No `heard` result was recorded. | Owner faint/pop report kept. Not a sustained cabin tone. |
| H buzz / radio sound with about 0.02 s play-stop | Code H is FM plus DAC. Both H plays accepted 96000 frames and `drain=OK`. FM mixer and source `0x42`/`0x46` were applied. | Owner heard FM-path sound. Software playback completed the two-second file. The 0.02 s stop is not in the play log. |
| Some noise on each source | Codes A-H all ran. `ui.log` records `fatclick` taps on A, B, C, D, F and G. H has no `fatclick` tap. | Noise/pops recognized. Not classified as working Linux cabin audio. |
| Could not duplicate the faint sound | Later D repeats recorded `unmarked-no-tone` or `click-fail`. | Unreproduced. |

## Wi-Fi

The returned card does not support a missing-archive diagnosis.

- p2 `/boot/zcd-wifi-0108.tar.gz` hash matches `56FCCB71...`
- Initramfs `/etc/wifi-kit.sha256` is `56fccb71...  kit.gz`
- Offline mount of the returned p2 dump with `ro,noload` found the archive at 1303843 bytes, `sha256sum -c` OK, and 37 tar members
- Packaged BusyBox 1.38.0 contains `sha256sum`, `gzip`, `tar`, `stat` and `mount`
- `/etc/zcd-aa/allow-wired` stayed absent
- `p3/.highlander-network` is empty. No saved Wi-Fi profile was written

Live evidence:

- First checkpoint `t3u=1 driver=0`
- Wi-Fi page from about 94 s through 217 s
- Adapter present/absent toggled while Abe handled the USB device
- `driver` stayed 0 for the whole boot
- No `wlan0`, IPv4, scan list, or SSH start

`wifi-worker.sh` reports `Wi-Fi package missing or invalid` whenever `stage()` returns failure. That includes mount, size, copy, hash and extract. The worker redirects its own errors to `/dev/null`, so the failing step was not saved. Android Auto mounted the same p2 with `noload` and passed its check, so a permanently unreadable p2 is unlikely. The live failure still needs a logged `stage()` step before a repair is chosen.

Do not treat this as a confirmed driver-load failure. The driver never had a chance to load if staging failed first. The screen `T3U detected / no driver` is the passive probe: USB `2357:012d` present, no bound driver.

## Android Auto

`/etc/zcd-aa/allow-wired` stayed absent from the initramfs. `ui.log` records `aalaunch`, then `LEHU check passed`, then later taps `Passed (recent)`, then `UI android auto stop requested`.

| Check | Start | Result |
| --- | --- | --- |
| Background | uptime 37096 ms | `check_passed` elapsed 36632 ms, available 26092 kB |
| Manual | uptime 291744 ms | `check_passed` elapsed 46098 ms |

Manual check USB line: `Hosts 1 / devices 1 / AOA no`. Later the page saw devices 0, then devices 1. DRM yes, touch yes, about 27 MiB free, usbfs present. No AOA accessory. No phone session. No first frame. Abe's 45-second count matches the second check. That check is progress for the saved LEHU runtime. It is not wired projection.

## Factory Audio Test

The production page is Factory Audio Test, codes A-H. Each completed normal play is a two-second 48 kHz WAV, 96000 frames. The UI says a pop or click is a failed hearing result. Linux cabin audio remains unconfirmed.

No attempt recorded `result=heard`. `ui.log` has no `fatheard` tap. `CLICK OR POP` classifies only after the play completes. A tap during playback is logged as `hit=fatclick` and is ignored by the classifier. Code B attempt 4 has three `fatclick` taps and was later recorded `unmarked-no-tone` after ADVANCE. Classified `click-fail` lines are A2, C5, D8, F18, G21 and D33.

| Code | Meaning | Logged plays | Hearing log |
| --- | --- | --- | --- |
| A | factory media, DVOL 43, HPVOL 20 | 1 normal, 2 strong, 24 normal | strong marked `click-fail` |
| B | stereo mixer | 3, 4 strong, 25, 26, 34, 35, 36 strong | classified log has no `click-fail`; attempt 4 has three `fatclick` taps then ADVANCE `unmarked-no-tone`; 35 `stopped`; 36 started then Back restored and was not classified |
| C | digital DVOL 40 | 5, 6, 11, 27, 28 | 5 `click-fail`; 6 interrupted exit 7 after 70698 frames |
| D | digital DVOL 24 | 7-10, 12, 29-33 | 8 and 33 `click-fail`; 31 `stopped` |
| E | analog HPVOL 22 | 13-15 | 13 interrupted exit 7 with 0 frames |
| F | analog HPVOL 32 | 16-18 | 18 `click-fail` |
| G | factory AUX `0x41` | 19-21 | 19 interrupted exit 7 after 66594 frames; 21 strong `click-fail` |
| H | FM plus DAC | 22 normal, 23 strong | both `unmarked-no-tone` |

Elevated codes C-F refused PLAY STRONG. That gate worked.

Software facts that matter for the owner notes:

- Most plays, including D and both H plays, accepted 96000 frames and recorded `drain=OK`. PCM completion is not cabin sound.
- Exit 7 is player stop from SIGTERM. Attempts 6, 13 and 19 were interrupted. Those three are not silence results.
- Code D applied `GAIN comparison dvol=24 dac_ctl=39 hpvol=20`. Gain recovery later restored DVOL 43, mixer 20, HPVOL 20. Production gain stayed unchanged.
- Code H enabled FM In mixer switches, FM source `0x42` then `0x46`, and `OM_DACA=0x3F068614`. A radio buzz on H is consistent with that FM path. It is not proof of a Linux tone.
- The two-second WAV contains three bursts at 100-450 ms, 550-900 ms and 1000-1900 ms. A listener can hear start/stop inside one completed play. The saved H logs do not show a 0.02 s player restart.
- Each play sent MCU `0x84`. Stop/Back restore sent `0x83` then `0x84` and returned Bluetooth. This boot completed 40 `0x84` writes and 4 `0x83` writes. No other MCU command was transmitted.
- AuxDevice writes for media, speakers, volume, AUX and FM were acknowledged. Acknowledgement is not electrical speaker proof.
- PE2 stayed observe-only, mux 7, data 0.

Abe's question is reasonable: the cabin path can make a pop or a short noise while Linux PCM, MCU unmute and AuxDevice restore still fail to produce a sustained recognizable tone. The logs show the software route and unmute commands ran. They do not show a sustained Linux cabin tone. The faint D sound was not duplicated, including later D repeats.

Do not raise gain from this return. Do not repeat the whole A-H set until Codex reviews these logs. A later listening test should keep pop/noise separate from a sustained tone, and should not treat H radio buzz as Linux DAC success.

## Other session facts

These were not the owner's requested questions. They are recorded so they are not lost.

- Volume encoder moved saved volume from 20 to 39 and later back to 24. Factory test AuxDevice volume stayed 20.
- Bluetooth later showed `bt=3`. This return does not reclassify Bluetooth music.
- Reverse: `reverse.log` and `manual-ui.log` record `UI reverse=1` at 169285, PE11 level 0, camera preview start on `/dev/video3`, then PE11 level 1 and preview cancelled at 174599. Checkpoints stayed `reverse=0` because the event lasted about 5 seconds. Owner did not report the camera this trip.
- PE11 stayed claimed input. `invert_x 1` stayed saved.
- Art files exist in the initramfs, including `/etc` fallbacks. Runtime still logged `errno=2` and used builtin art, `art=2`. Splash preference `logo=0` disabled splash; missing-asset lines were still logged.
- Brightness recovered to Automatic 100/80. Checkpoints show `brightness=80` and `night=1` at LRADC 32. Saved `prefs.conf` after shutdown reads `brightness=100` and `night=0`.
- Panel learn ran. Test Mapping refused with no saved mapping. No `0x10`/`0x11` frames.
- LRADC samples stayed 31-32. Headlight confirmation was not asked this trip.
- Safe shutdown muted the path. Saved `audio.mute` is 1 after shutdown. Preferences ended `volume=24 source=Bluetooth mute=0`.

## What Codex should review

1. Live Wi-Fi `stage()` failure while the returned archive, pin and offline hash/extract checks pass. Persist the failing step. Do not rebuild from a missing-file assumption.
2. T3U `2357:012d` enumerated and never bound a driver. Separate that from the package message.
3. Android Auto runtime check passed on the radio in 37 s and 46 s. Wired projection stayed closed. No AOA device.
4. Factory Audio Test A-H ran. Owner heard faint sound, pops, and H radio buzz. Logs show completed PCM plays, click/pop taps, and no `heard` result. Linux cabin tone stays unconfirmed.
5. Runtime art/splash lookup still fails with `errno=2` even though the files are in the initramfs.

Do not rewrite the card. Do not send Abe to the car. Do not repeat 0108 until Codex reviews this return. Do not send MCU `0x80` or `0xB9`. Do not drive PE2. PE11 stays input-only.
