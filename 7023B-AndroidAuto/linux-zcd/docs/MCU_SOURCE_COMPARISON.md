# Which outside sources match this 7023B?

The reference is our original 8 MiB SPI host backup and the saved Linux-boot UART2 captures. The backup contains the factory host code. No separate MCU image has been read. See the [progress tracker](MCU_PROGRESS.md), [register of commands](MCU_UART_V733.md) and [six-boot review](MCU_UART_V733_DEEP.md). Inventory coverage after the independent PR 19 review is 64 direction-specific entries.

| Source | Match | Limit for protocol work |
|---|---|---|
| [4PDA #5080](https://4pda.to/forum/index.php?showtopic=896283&st=5060) | The author lists ZCD7106-6925C-V2.0, exactly the string in our SPI at 0x2840C, alongside a V2.2 board label. | The unit is described as 7010B. The author distinguishes a V2.2 backup from V1.6 and reports failed boots with other dumps. The archive returned HTTP 403. No byte comparison or verified opcode source. |
| [Elektroda #3](https://www.elektroda.com/rtvforum/topic3911444.html) | A second owner reports CAR-KIT V129.49 and 2022.02.27. The first owner reports V129.18. | The second software label lacks the C in 6925C. Matching displayed version does not establish matching code, board, or host driver. The date in that report and the project build date may refer to different components. |
| [Bluetooth SIG AVRCP 1.6.3](https://files.bluetooth.com/wp-content/uploads/dlm_uploads/2024/10/AVRCP_v1.6.3.pdf#page=62) | GetPlayStatus describes duration and position. [Appendix E](https://files.bluetooth.com/wp-content/uploads/dlm_uploads/2024/10/AVRCP_v1.6.3.pdf#page=146) describes title, artist and album. | GetPlayStatus uses four-byte millisecond fields. Saved 33/34 are two-byte candidate MM:SS values. AVRCP attribute IDs cannot assign UART IDs, field order or button commands. |
| [Cinoy catalogue p.274](https://www.cinoy.com.br/wp-content/uploads/2024/08/CATALOG-2024-FULL-NOVO.pdf#page=274) | Indexed page text shows the hsn_6925 stem. Our V7.33 code contains that filename family. | Indexed text identifies SK-848V6.9C-C200S and V7.5BT-FK-TP. Different product strings. Direct PDF retrieval failed, so punctuation in the indexed filename is unverified. No packet table. |

None of the four establishes a new private opcode. To compare any later dump offline, first identify the board and host build, then compare extracted UART_COM, KEY_IC, desktop and app_root hashes separately. Even an identical UART_COM only proves common host driver code. Compare the command caller and payload before transferring a meaning.

## Version display recovered from this backup

- Direct UART_COM handles RX 1B at U15B8. KEY_IC K1320 stores the first two payload bytes. Ioctl 19 at K00C0 returns (first << 8) OR second.
- app_root opens the key device and asks for ioctl 19 at A8FFFC. A90018–A90028 pass the high and low bytes as decimal numbers to the format at A9019C, V%02d.%02d. Width two is a minimum. Thus hexadecimal 81 31 would display V129.49. No RX 1B appeared in the six captures, so this prefix remains a prediction. V7.33 is a separate driver string.
- The factory family selector U07A4 masks the first version byte with BF and compares against 81 and 82. In one identification branch U2ACC–U2AD8 selects the 6925 string at U2C04. Several version values share it. A shared filename cannot identify the MCU binary. This review only reads instructions and data.

## How close the Linux implementation is

Run `python3 tools/audio/audit_uart_crosscheck.py /path/to/spi-original.bin /path/to/extract-0102-return` in linux-zcd on a Linux host with cc. This verifies selected ARM instructions from the hash-pinned backup, compiles only the Linux frame helper and checks every one-byte ID/value pair against an arithmetic model of U2814–U285C. All 65,536 cases agree. This comparison tests serialization only. The factory does not necessarily implement those IDs, and special builders have separate formats.

The C helper validated and reproduced the exact bytes for all 23,265 saved RX packets and all 14 recorded 0102 TX frames. The TX source is host history, not an independent wire recording. No device is opened. Linux does not duplicate all factory callbacks, automatic responses, startup state or special commands. Version display formatting is tested with synthetic data. This change adds no transmission capability.
