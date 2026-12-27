# Independent 0097 verification, 2026-12-27

This offline pass independently checked Codex commits `e9d1abe`, `6100216`, `6193a23` and `99bf98d` against the saved 0097 p2, extracted factory firmware, saved 0073/0084/0093/0096 logs, and the public sources named in `0097-cursor-brief.md`. No card write, MCU transmit, GPIO write, gain change or car boot occurred. Last cabin result remains 0096 NOT HEARD. 0097 has not been booted.

## Commit checks

`e9d1abe`: `audit_0097_speaker.py` on saved p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C` reported knob PF4/PF5 and PE10/PE9 only. Independent `dtc`/`fdtget` decode of DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC` found one GPIO controller, phandle `0x13`, two `gpios` properties, no `gpio-hog`, no `PE2` string and no `allwinner,pa`. Codec routing is `Headphone HP`, `Headphone HPCOM`, `Speaker HP`, `MIC Mic`. Speaker callback still sleeps 700 ms with no PA GPIO assigned.

`6100216`: five return-reader fixtures passed. Saved 0096 replay reported `hit=notheard`, player exit 0, PE2 mux/pull/data 7/0/0, `NO_NATIVE_CAPTURE`, drain UNKNOWN and amplifier enable UNKNOWN.

`6193a23`: 0073 `board-probe.log` recorded DAC 63, headphone 58, both switches On, then a silent beep. 0084 second tone held `OM_DACA=0xCC068614`. 0093 and 0096 remain NOT HEARD. Installed and repaired 0097 share tinyplay `9E514883…2C87`, watcher `75D352C0…CAD6`, menu `6AA6D9D1…4DBFE` and WAV `7BEB68E4…8613`. Only the two `zcd-audio-func.sh` copies differ. Installed helper `4DF00E63…11F5` uses a 600 ms shell budget. Repair helper `1747BA03…DE73` uses 1200 ms. Both menus start the native watcher at `--watch-ms 2000`. Donor `esp-hosted-ng` is disabled in the ZCD defconfig, `S43wifi` exits because this radio has no ESP32, and neither 0097 archive contains an ESP or hosted member.

`99bf98d`: 4PDA post #5080 reports `ZCD7106-6925C-V2.0` on a 7010B. Elektroda post #7 reports MCU V129.49 on `ZCD-7105-6925`. Public sumotoy `PT2313::volume(63)` writes master byte `0x00`. Factory-derived `zcd_aux_proto.c` maps UI 0 to `0x3F` and mutes four speaker groups with `0x9F`/`0xBF`/`0xDF`/`0xFF`. Do not import that library.

## Documentation nuance

The live V2.0 inventory page caption reads `mpu F1G200s,25qh64,TM2313,yd7388`. The archive chip-list field on that same page names only `25qh64`, and the listed CPU is F1G200s. The 7012B V2.2 inventory names F1C200s, TM2313 and YD7388. None of those listings match this radio until platform, MCU, panel and flash agree.

Tracked `linux-zcd/logs` contain 316 `PE_DAT` records with bit 2 clear, including duplicate reports and two ANALYSIS.md lines. That count matches the handoff. Those records are not voltage measurements. 0073 `PE_DAT=0x00001200` has bit 9 set; later Linux records are `0x00001000`.

## Amplifier, PE2 and A5

Factory start still raises PE2, loads `audio.drv`, then sends host `0x82`. Standby and shutdown lower PE2 around `0x9A`. Cached source `0x43` skips restore `0x99` and the PE2 high transition. Mute `0x83`/`0x84` stay separate from `0x82`/`0x98`/`0x99`/`0x9A`. `0x9B` and `0xA4` remain app_root slot-620 requests. `0xD0`/`0x50` remain UART_COM state stores. AuxDevice source `0x50` is not MCU command `0x50`.

YD7388/TDA7388-class amplifiers use ST-BY pin 4 and MUTE pin 22, high for play. Nearby inventories name those chips. This radio's amplifier mark, PE2 load and A5 driver remain unread. No matching 7023B schematic was found. Do not bind PE2 as codec PA, drive PE2 or A5, or transmit MCU bytes.

## 0097 readiness

Installed 0097 is sufficient for the first car observation. The native 2 s watcher is already on the card. A rewrite solely for the 1200 ms shell helper has little value. Preserve installed archive `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes), repair archive `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711` (5006073 bytes) and original archive `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989`. Boot command remains `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719`.

Packaged tinyplay still accepts short writes, ignores `pcm_wait`, polls instead of draining, and can return 0 after a write error. Host mock player tests passed with the hardware path disabled. The packaged player was not changed.

Repair package `PREDEPLOY_0097_OK`, unpacked 10820805. Volume stays 20. Do not write the card until Abe approves that write.

## First 0097 observation

If Abe chooses one parked session on the already installed card: interactive AUDIO, START once at volume 20, leave knob and mute untouched, mark HEARD or NOT HEARD. Skip RUN ALL and REPEAT. FINISH, confirm, wait for SAFE TO REMOVE SD CARD, then follow the factory reboot instructions. If no hearing prompt appears, record the screen and do not infer a hearing verdict. On factory firmware, note whether a familiar station is audible at its normal setting. No probing, no MCU transmit, no PE2 or A5 drive, no gain change.
