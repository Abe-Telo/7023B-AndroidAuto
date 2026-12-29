# 7023B Android Auto investigation

Workspace for enabling genuine Android Auto on an existing 7023B car stereo (platform string `ZCD7106-6925C-V2.0`) without replacing the radio.

The working documents, the Windows USB diagnostic, and the microSD results are in [7023B-AndroidAuto](7023B-AndroidAuto/README.md). The front slot is BootROM SDC0. DRAM init returned 64 MB on DRM04. On 16 Dec 2026 an interrupted update left the screen black, and the original SPI image was written back from the microSD card. That image is [backups/spi-original.bin](7023B-AndroidAuto/backups/spi-original.bin), SHA-256 `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`. The procedure is [SPI_RECOVERY.md](7023B-AndroidAuto/SPI_RECOVERY.md). The locked panel clock and the DRM04–DRM28 glass results are in [TEST_RESULTS.md](7023B-AndroidAuto/TEST_RESULTS.md). The later Linux SD images, diagnostic image, patches, and 0072–0074 logs are in [linux-zcd](7023B-AndroidAuto/linux-zcd/README.md).

The radio's front USB-A port stays disconnected from the PC. That port is a USB host and it supplies 5 V. There is no approved cable that joins it to a computer USB-A port.

## Current engineering documents

Current handover documents are in [7023B-AndroidAuto/handover](7023B-AndroidAuto/handover/). The authoritative factory MCU UART inventory is [MCU_UART_V733.md](7023B-AndroidAuto/linux-zcd/docs/MCU_UART_V733.md) and [MCU_UART_V733.csv](7023B-AndroidAuto/linux-zcd/docs/MCU_UART_V733.csv). The latest completed physical test is the 0102 return. Bluetooth factory restore plus MCU `0x84` was heard. Linux AUDIO produced only a blip. Sustained cabin sound FAIL stands. Do not repeat 0102. Do not send `0xB9`. A5 stays undriven. Do not write the card until a later write is approved.


<img width="2496" height="1464" alt="image" src="https://github.com/user-attachments/assets/2afe9593-ddcf-40d5-81e3-c3ee0c9f9dc8" />

<img width="2490" height="1466" alt="image" src="https://github.com/user-attachments/assets/5de272de-0639-4970-a478-95b32e94e941" />

<img width="800" height="480" alt="image" src="https://github.com/user-attachments/assets/348b31c1-7c9c-47e4-b877-6f0e1d9f45c1" />
