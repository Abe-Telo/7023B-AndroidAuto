# ZCD7106 Linux bring-up

This folder is the Linux/Buildroot work for the 7023B radio, board `ZCD7106-6925C-V2.0`, Allwinner F1C100s/F1C200s.

Current handover documents are in `../handover/`. The 2026-12-22 post-install card read is in `logs/0081-ext/ANALYSIS.md`. That boot ran the 0081 kernel. Journal recovery truncated the p2 runner, so the extended observe list did not run. The later journal-safe repair installed diagnostic revision `ZCD7106-20261222-0081R1`. The 1:19 PM ET return of that boot is in `logs/0081r1/ANALYSIS.md`. 0081R1 is the known-working diagnostic baseline. The 2:29 PM ET return of the 0082 boot is in `logs/0082/ANALYSIS.md`. 0082 completed `DIAG DONE` at 208 s. AuxDevice bytes ACKed, both tones played through ALSA, and mute was restored. Abe reported at 2:32 PM ET that neither tone was audible. Cabin sound FAIL is recorded. FM register `0x06` read `0x84`. The 3:24 PM ET return of the 0083 boot is in `logs/0083/ANALYSIS.md`. 0083 completed. Live SD stayed 400 kHz because OSTree loads the p2 DTB, not the FAT 1 MHz file. 0083 did not replay the 0082 tones. The 4:00 PM ET return of the 0084 boot is in `logs/0084-return/ANALYSIS.md`. Abe reported at 4:12 PM ET that neither 0084 tone was audible. The 4:42 PM ET return of the 0085 boot is in `logs/0085-return/ANALYSIS.md`. 0085 confirmed 4 MHz SD operation and storage integrity. FM reception was not established. 0086 is host-validated off-card and is not installed.

The earlier SRAM, DRAM, SPI, and glass notes stay in the parent folder. The SPI backup stays `../backups/spi-original.bin`. Do not write that chip from these images.

## Current images

| Build | Role | SHA-256 |
| --- | --- | --- |
| `ZCD7106-20261221-0074` | Full LEHU image | `7580E60F12668E6D2247320CB445F269B22F0B73ED884D3B187CFF2B7F71C4EE` |
| `ZCD7106-20261221-0075` | Listen-only pin-and-bus diagnostic | `763CBC1A367D905A075CCB8F3D2900A3971FA4EA2AD75275B76618D5812E31A4` |

Both images are 612893184 bytes. They are listed in [images/README.md](images/README.md). Git cannot hold them.

## What 0074 showed

- Kernel and root mounted in about 7 s. LEHU started at 569 s. The SD card is still 400 kHz, 1-bit.
- Touch works and is slow. Settings open/back took 1–2 minutes.
- Both rotary knob devices registered. PE knob IRQs counted. PF knob IRQs stayed 0.
- During the 8 s tone the codec headphone path was powered and unmuted (`OM_DACA=0xCCE0803A`). The cabin stayed silent.
- UART2 streamed MCU frames. UART0 stayed silent.
- KEYADC `DATA0` stayed `0x20`.
- ADB does not apply. This image is Linux, not Android.

## What 0075 does

0075 skips LEHU, swap, udev settle, maps, mixer writes, and the tone. After boot it dumps every GPIO bank, KEYADC, codec registers, UART0/UART2 receive bytes, reverse pin PE11, and touch/knob events. UART is listen-only. It does not send MCU, amplifier, or codec commands. It does not download MCU firmware. It does not write the SPI chip.

The 0075 card was written on 21 Dec 2026. The radio boot of that card is the next evidence.

## Layout

- `patches/` — ZCD7106 kernel patches from the Linux tree
- `overlay/` — diagnostic and board init scripts used by 0075
- `board/` — ZCD7106 kernel fragments
- `logs/` — extracted 0072–0074 card logs
- `images/README.md` — image sizes and hashes

## Safety

- Write only Disk 1, the Realtek card reader. Never write Disk 0.
- Leave the front USB-A port unplugged from the PC until VBUS is measured.
- Do not flash MCU firmware.
- Do not send unverified MCU, amplifier, or codec commands.
