# 0092 audio listen-confirm test

Prepared offline on 2026-12-24 after the 0091 return. Abe approved the five-path listen list at 9:42 PM ET. The card was not written. SPI and MCU were not written. MCU `0x83`/`0x84` stay unsent.

## Why this revision exists

0091 AUDIO only listed the mixer. Abe reported that he heard no cabin audio and saw no backup-camera picture. 0082 and 0084 already tried UI volume 5 and factory default 20, and the cabin stayed silent. Abe asked for UI volume 30 and an AUDIO START that sends the known sound paths, then asks after each path whether he heard it.

UI volume 30 is inside the factory 0–39 table. The AuxDevice chip byte for UI 30 is `0x09`.

## What AUDIO START does

After AUDIO START, the radio sends five verified paths at UI volume 30:

1. Codec tone: DAC route, headphone volume 30, factory analog `OM_DACA=0xCC068614`, then `tinyplay` of `zcd-tone-low.wav` twice, about 2 seconds.
2. AuxDevice tone: factory `plan-vol --vol 30` source `0x49`, then the same codec tone twice.
3. FM listen: approved WLTW 106.7 path, `plan-fm --vol 30` source `0x42`, factory FM analog mixer, 8 second listen.
4. Bluetooth listen: factory source `0x50` at UI volume 30. Play phone audio to CAR-KIT during the 8 second window. No Bluetooth UART bytes are sent.
5. LINE IN listen: factory source `0x41` at UI volume 30, FM/LINE analog mixer path, 8 second listen. Plug a LINE IN cable if one is available.

After each path the screen asks DID YOU HEAR THAT? YES records HEARD. NO records SILENT. The next path then runs. Mute is restored after each path.

RUN ALL skips this interactive listen, the same way it skips FM tuner writes.

The RAM image includes `tinyplay`, the tone file, `tinymix`, the rebuilt `zcd-aux.bin` with `plan-aux` and `plan-bt`, `zcd-fm.bin`, busybox `devmem`, and `zcd-reg`. `zcd-reg` writes only the three codec registers `0x01C23C00`, `0x01C23C20`, and `0x01C23C24`.

## Host validation

- `PASS audio_listen_host`
- `PASS production_dispatch`
- `PASS host_0092_ram`
- `MEMORY_0092_OK`
- `PREDEPLOY_0092_OK`

Initramfs `zcd-0092.cpio.gz` SHA-256 `82065F03306592BA0F2B122717B4081B4B555E99B91FF2F8EA8C2883891347F7`, 4779967 bytes. Boot script `f1c-boot-0092.scr` SHA-256 `93A1031B60C8DAC53359CE595D5489251EBB9D4C365BBCBA185A030BB88C0E56`. In-place initramfs `0x81000000-0x8148EFBF`. Kernel `zImage` remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. The 12 MHz DTB remains `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`.

The card stays unwritten until Abe approves 0092 deployment.
