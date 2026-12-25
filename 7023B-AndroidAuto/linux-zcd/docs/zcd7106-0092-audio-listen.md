# 0092 audio listen-confirm test

Prepared offline on 2026-12-24 after the 0091 return. The card was not written. SPI and MCU were not written. MCU `0x83`/`0x84` stay unsent.

## Why this revision exists

0091 AUDIO only listed the mixer. Abe reported that he heard no cabin audio and saw no backup-camera picture. 0082 and 0084 already tried UI volume 5 and factory default 20, and the cabin stayed silent. Abe asked for UI volume 30 and an AUDIO START that sends a few verified sound paths, then asks after each path whether he heard it.

UI volume 30 is inside the factory 0–39 table. The AuxDevice chip byte for UI 30 is `0x09`.

## What AUDIO START does

After AUDIO START, the radio sends three verified paths at UI volume 30:

1. Codec tone: DAC route, headphone volume 30, factory analog `OM_DACA=0xCC068614`, then `tinyplay` of `zcd-tone-low.wav`.
2. AuxDevice tone: factory `plan-vol --vol 30` at slave `0x44`, then the same codec tone path.
3. FM listen: approved WLTW 106.7 path, `plan-fm --vol 30`, factory FM analog mixer, 8 second listen.

After each path the screen asks DID YOU HEAR THAT? YES records HEARD. NO records SILENT. The next path then runs. Mute is restored after each path.

RUN ALL skips this interactive listen, the same way it skips FM tuner writes.

The RAM image now includes `tinyplay`, the tone file, `tinymix`, `zcd-aux.bin`, `zcd-fm.bin`, busybox `devmem`, and `zcd-reg`. `zcd-reg` writes only the three codec registers `0x01C23C00`, `0x01C23C20`, and `0x01C23C24`.

## Host validation

- `PASS audio_listen_host`
- `PASS production_dispatch`
- `PASS host_0092_ram`
- `MEMORY_0092_OK`
- `PREDEPLOY_0092_OK`

Initramfs `zcd-0092.cpio.gz` SHA-256 `9A3AAA3A70DD723E54D3856DDE16B0F2690ECCE14BF831477C1746B205DD5717`, 4779663 bytes. Boot script `f1c-boot-0092.scr` SHA-256 `E524462A4181D3EC4802201621E2E11F6E73FC556399FA8213CC5F601CB9BCA7`. In-place initramfs `0x81000000-0x8148EE8F`. Kernel `zImage` remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. The 12 MHz DTB remains `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`.

The card stays unwritten until Abe approves 0092 deployment.
