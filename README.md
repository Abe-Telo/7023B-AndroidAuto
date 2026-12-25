# 7023B Android Auto investigation

Workspace for enabling genuine Android Auto on an existing 7023B car stereo (platform string `ZCD7106-6925C-V2.0`) without replacing the radio.

The working documents, the Windows USB diagnostic, and the microSD results are in [7023B-AndroidAuto](7023B-AndroidAuto/README.md). The front slot is BootROM SDC0. DRAM init returned 64 MB on DRM04. On 16 Dec 2026 an interrupted update left the screen black, and the original SPI image was written back from the microSD card. That image is [backups/spi-original.bin](7023B-AndroidAuto/backups/spi-original.bin), SHA-256 `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`. The procedure is [SPI_RECOVERY.md](7023B-AndroidAuto/SPI_RECOVERY.md). The locked panel clock and the DRM04–DRM28 glass results are in [TEST_RESULTS.md](7023B-AndroidAuto/TEST_RESULTS.md). The later Linux SD images, diagnostic image, patches, and 0072–0074 logs are in [linux-zcd](7023B-AndroidAuto/linux-zcd/README.md).

The radio's front USB-A port stays disconnected from the PC. That port is a USB host and it supplies 5 V. There is no approved cable that joins it to a computer USB-A port.

## Current diagnostic state

Current handover documents are in [7023B-AndroidAuto/handover](7023B-AndroidAuto/handover/). The latest completed physical test is the 0093 return on 2026-12-25. Factory audio startup ran at UI volume 30. Abe marked FACTORY STARTUP NOT HEARD. Cabin sound FAIL stands. The 0093 return logs are in [7023B-AndroidAuto/linux-zcd/logs/0093-return](7023B-AndroidAuto/linux-zcd/logs/0093-return/). UART2 still has no factory `55 AA` frames and recorded about 58 percent framing errors. MCU `0x83`/`0x84` stay unsent. A5 amplifier activation stays an open investigation. Do not drive unknown pins. Do not deploy a new SD image until that write is approved.
