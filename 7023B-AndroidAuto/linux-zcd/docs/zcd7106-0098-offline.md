# 0098 offline playback and FM repair

Independent review of Codex `d577974`, `bfbf94e` and `7cca2a5`, copied 0097 logs, and the offline 0098 package. The card was not accessed. Nothing was transmitted.

## 0097 physical results

Build `ZCD7106-20261226-0097`. Installed initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B`. Installed p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C`. Returned p3 `A86A03FFD2E8E7C28C46B49401152D4826A71C0801EE35DB30282ABB8940FD46`.

Copied logs: `f1c200s-linux-zcd/output/card-read/extract-0097-return/ZCD7106-20261226-0097`.

- Boot PASS.
- AUDIO run 1 and run 2 NOT HEARD.
- FM WLTW 106.7 reception PASS.
- Linux FM cabin audio FAIL, confirmed by Abe.
- Factory firmware speaker audio PASS, confirmed by Abe.
- SD integrity PASS. FINISH saved results.
- MCU receive PASS. No MCU transmission.
- PE2 observe-only, mux 7, data 0.
- Do not repeat 0097.

## PCM evidence

`audio-pcm-watch.log` SHA-256 `5ED80D8137241015BFE2B16A30103BBE136841C268200E8FF6B5D59E45A4B4D9`.

Both runs recorded `regression=1`. `max_appl=1024` is the maximum sampled application pointer, not a proven cumulative submitted-frame count. TinyALSA 2.0.0 `pcm_generic_transfer` can call `pcm_prepare` and retry after EPIPE or ESTRPIPE unless `PCM_NORESTART` is set. ALSA prepare realigns the application pointer with the hardware pointer. Cumulative accepted frames remain UNKNOWN.

Run 1 PID 249: first RUNNING +993 ms, first hw_ptr 58, max hw_ptr 370, last hw_ptr 188, XRUN 1, watcher 1052 ms, first RUNNING to watcher end 59 ms.

Run 2 PID 585: first RUNNING +932 ms, first hw_ptr 58, max hw_ptr 84, last hw_ptr 84, XRUN 0, watcher 956 ms, first RUNNING to watcher end 24 ms.

Both runs: `DAC_DPC=0x8002B000`, `OM_DACA=0xCCE68614`, `ADC_MIXER=0x03034004`. Player exit 0. Drain UNKNOWN. Cabin NOT HEARD.

Packaged tinyplay accepts any nonnegative write, subtracts bytes read, ignores `pcm_wait`, and can return 0 after a negative write.

## FM sequencing

First listen: SYSTEM1 `0x11`, RSSI 101, SNR 35, stereo 1, FSM 5, `OM_DACA=0x3F048414`, FM mixer on, headphone switch on, headphone volume 20, FM volume 4, AuxDevice source `0x42`, UI 5 master `0x31`. Tuner mute register `0x4A` was `0x10` before the first standby. Abe confirmed that listen was silent.

`restore_mute` then wrote SYSTEM1 `0x21`, `0x4A=0x30` and `0x14=0xC3`. The second window only ran `gain --gain 7`, which changed `0x14` while SYSTEM1 stayed `0x21`. Later status: FSM 0, receiving 0, RSSI 0. That second window is invalid.

## Codex leftovers repaired in 0098

`d577974` correctly splits multi-run watches by PID and marks accepted frames UNKNOWN.

`bfbf94e` correctly skips the second listen, checks the current status return code, and stops the menu from certifying stale `menu.log` history. It still grepped any `fm reception established` after the skipped window, still exited 0, still recorded FM cabin UNKNOWN, and `test_fm_listen.py` had no `unittest.main()`, so `python3 test_fm_listen.py` ran zero tests.

`7cca2a5` correctly records Linux FM silence and working factory speakers.

`test_review_0097_return.py` also lacked `unittest.main()`.

## 0098 player

`zcd-play` validates 48 kHz stereo 16-bit WAV, opens with `PCM_NORESTART`, period 1024, count 4, start threshold 4096, counts every accepted frame, continues partial writes, fails on zero or negative writes and XRUN, and now drains with nonblocking `SNDRV_PCM_IOCTL_DRAIN`. Success requires a witnessed DRAINING interval, terminal SETUP pointers, `hw_ptr >= accepted`, delay 0, no XRUN and no pointer regression. The previous delay-to-zero poll is gone. The approved one-second WAV and volume 20 stay unchanged. Gain was not raised. MCU, PE2 and A5 stay gated.

Menu software PASS requires `ZCD_PLAY result=OK`. Each AUDIO run writes `audio-run-N/` with player PID, play log and PCM watch.

## Shared analog path

Linux digital audio and Linux FM were both silent. Factory speakers worked. tinyplay cannot explain both silent Linux paths. Shared remaining candidates: AuxDevice routing, speaker attenuation, factory MCU `0x82`/`0x83`/`0x84`/`0x98`/`0x99`/`0x9A`, PE2 software lifecycle, unread amplifier enable, and A5. None of those electrical roles is proven. No guessed GPIO or speculative bytes were sent.

0097 MCU capture `D72459935D7C9CBB9660FBCC623D47BFCB0190FC80421C506433E0158D20E0E1`: 2339 frames, all `0x12`. 0096 had 4955 mixed frames including `0x13`/`0x33`/`0x34`. 0095 UART2 was also clock-only, 33 frames. The MCU was not inactive. Why the capture patterns differ remains unexplained.

## Offline package

Previous delay-poll package, preserved separately: initramfs `23509674AA9306093ECDAA70186F792CD0B2550649BBDE39ED816F798C8C88F8` (5014676 bytes), player `1C0A54053D5F42136EC1E11F5C9D767297D755403890AF45979E40EE3AF61916`.

Repaired package, not installed. Initramfs `99D67007BB776211BE55A2096AC29E80696614DA878D75C9E4E070FF64A6AF2A` (5014411 bytes). Boot script `CD47AE8EBF8B1ACC931769E68BDCBE0C054EABE6A9A3C0FA41B7E605566CF32D` (19434 bytes). Boot command `475AA8B6044971F9FBABD379E9DC57FB4098FF79C401C4EE369FC22A1CED604E`. Init `D2E68287D574E9E770F2DB52504611D3238277FD5313FAD6FC093181AF6129C9`. `zcd-play` `221CD90C5FE4AF2E51E361060F83664DFBF45F1697D2104D4D743398BD6A4CFB`. Packaged FM test `B98E4DE6C079FAA47ECACFD4C4C048DFB76078AB61046A2F354D22376E65C793`. Packaged `zcd-fm.bin` `708B8759DBF61347CD78DD824B8590DAE22519851A6E7063678F8DC59DFA487A`. Kernel `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`. Unpacked 10861216. `PREDEPLOY_0098_OK`. See `linux-zcd/docs/0098-shared-path-review.md`.

Abe authorized installation of this exact repaired package. Do not install the delay-poll or relaxed archives. Do not repeat 0097.
