# 0084 install, 2026-12-22 3:44 PM ET

Abe approved development and deployment of 0084 at 3:31 PM ET. This install wrote Disk 1 only.

## Why 0084

0083 observed analog registers and did not play tones. 0083 also copied the 1 MHz DTB onto FAT. OSTree `uEnv.txt` loads p2 `devicetree-6.18.42`, which stayed the 400 kHz file.

## Installed hashes

| Item | SHA-256 |
|---|---|
| Pre-install p2 | `AC23D36C4E43FCB7B4985472CF368F24AB7A613A1C642E145B17061DB6FBA1C2` |
| Installed p2 | `5DE7806A1F32F7F3DAF33862C221DAB8A002A4ADE3E0C49728EE3C12CB5EFE16` |
| Live p2 dump after install | `5DE7806A1F32F7F3DAF33862C221DAB8A002A4ADE3E0C49728EE3C12CB5EFE16` |
| OSTree boot DTB | `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE` |
| 400 kHz rollback | `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE` |
| FAT runner | `46A041FD90546E5F5A009E19A53B827C2506E0D86F544C4FB750B180841D087A` |
| Audio test | `D7100FC6EF224B8185365E2D28D72B6F7F37A7927B08FC32B435A736637B1F1C` |
| Test list | `A389E8BB34A1A83CFBF50C5E1E3BAF4B31A6A7E5A1115FD4FA39F7BAD4D1C07E` |
| `zImage` | `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508` |
| SPI backup | `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` |

Boot magic `eGON.BT0`. `uEnv.txt` `fdt_file` names `/boot/ostree/buildroot-d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf/devicetree-6.18.42`. Live dump of that file is the 1 MHz DTB, `bus-width = <1>`, `max-frequency = <1000000>`.

## Activation

The bootloader will load the p2 OSTree DTB. FAT DTB copies are consistent and are not the OSTree boot path. Radio has not booted 0084, so operating clock and cabin sound are not yet measured.
