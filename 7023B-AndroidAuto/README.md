# 7023B Android Auto

Investigation workspace for a 7023B head unit, platform `ZCD7106-6925C-V2.0`, MCU `V129.49`, build `2021.10.22 19:35:21`. The aim is genuine Android Auto on this radio. On 16 Dec 2026 the original SPI image was written back after an interrupted update. [SPI_RECOVERY.md](SPI_RECOVERY.md) is that procedure, and the image is [backups/spi-original.bin](backups/spi-original.bin).

The front microSD slot is BootROM SDC0. RAW01 and RAW02 ran from SRAM. RAW03 read ARM926 MIDR `0x41069265` and SPI JEDEC `1C 70 17` (8 MB). DRM04 initialized DRAM: 64 MB, DDR, memory check matched. Both copies of the one 8 MiB SPI chip match. [TEST_RESULTS.md](TEST_RESULTS.md) identifies that pair as SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. That file is now [backups/spi-original.bin](backups/spi-original.bin). The factory FEX body stays out of git. The panel clock that held a steady picture is PLL `0x81002C03`, divider 8, vertical `0x042A0021`. Later images, through DRM28, put the right pixels in DRAM. The glass smeared them or set the FIFO underflow flag. DRM25 showed a clean white field after the second stage was entered at its real start.

## Cable

Leave the radio's front USB-A port disconnected from the computer.

That socket is a USB host. It supplies 5 V so a phone or a USB stick can plug into the radio. A computer USB-A port also supplies 5 V. Joining them with a male-to-male cable ties the two 5 V supplies together. Cutting the 5 V wire does not turn the radio into a USB device while its own firmware is running. The diagnostic script watches the computer only.

## Documents

| File | Contents |
|---|---|
| [DEVICE_PROFILE.md](DEVICE_PROFILE.md) | Confirmed readings versus unchecked hardware guesses |
| [RESEARCH.md](RESEARCH.md) | USB role, BootROM, P-Link, firmware files, Android Auto on F1C200S |
| [TEST_RESULTS.md](TEST_RESULTS.md) | Experiments, including DRAM, the SPI pair, and DRM04–DRM28 |
| [COMPATIBILITY.md](COMPATIBILITY.md) | Which Android Auto approaches can run on this board |
| [SPI_RECOVERY.md](SPI_RECOVERY.md) | The 16 Dec 2026 restore: backup, card writer, car steps, sector 2000 |
| [RECOVERY_PLAN.md](RECOVERY_PLAN.md) | Earlier plan: FEL, a programmer, and the MCU choice that stays closed |
| [NEXT_STEPS.md](NEXT_STEPS.md) | Locked panel clock, and the smear that is still open |
| [linux-zcd/README.md](linux-zcd/README.md) | Linux SD images, patches, overlay, and card logs |
| [handover/PROJECT_STATE.md](handover/PROJECT_STATE.md) | Current verified subsystem state |
| [handover/TEST_HISTORY.md](handover/TEST_HISTORY.md) | Completed tests and whether they may be repeated |
| [handover/HARDWARE_MAP.md](handover/HARDWARE_MAP.md) | Pins, harness labels, and UART map |
| [handover/HARDWARE_COMPATIBILITY.md](handover/HARDWARE_COMPATIBILITY.md) | Related-board research, comparison only |
| [handover/MCU_REVERSE_ENGINEERING.md](handover/MCU_REVERSE_ENGINEERING.md) | MCU protocol and extraction status |
| [linux-zcd/docs/MCU_UART_V733.md](linux-zcd/docs/MCU_UART_V733.md) | Authoritative factory MCU UART command inventory |
| [linux-zcd/docs/MCU_UART_V733.csv](linux-zcd/docs/MCU_UART_V733.csv) | Same inventory as a spreadsheet |
| [handover/UART_INVESTIGATION.md](handover/UART_INVESTIGATION.md) | Factory UART protocol, 0095 captures, 460800 receive |
| [handover/AUDIO_ARCHITECTURE.md](handover/AUDIO_ARCHITECTURE.md) | Codec, AuxDevice `0x44`, amplifier, MCU mute candidates |
| [handover/BUILD_AND_DEPLOY.md](handover/BUILD_AND_DEPLOY.md) | Build, card-write rules, and current hashes |
| [handover/RECOVERY.md](handover/RECOVERY.md) | SD and SPI recovery |
| [handover/REFERENCES.md](handover/REFERENCES.md) | External technical references |
| [handover/AI_ENGINEERING_HANDOFF.md](handover/AI_ENGINEERING_HANDOFF.md) | Permanent AI engineering handover |
| [handover/NEXT_HARDWARE_TEST.md](handover/NEXT_HARDWARE_TEST.md) | Proposed next combined test, not deployed |
| [linux-zcd/logs/0095-return/ANALYSIS.md](linux-zcd/logs/0095-return/ANALYSIS.md) | 0095 return: camera preview, UART2 460800 clock frames |
| [sdcard/FEL_SD_BOOT.md](sdcard/FEL_SD_BOOT.md) | The 8 KB FEL stub and the rules for a later card write |
| [references/SOURCES.md](references/SOURCES.md) | Primary links |

## Run the USB diagnostic

Windows PowerShell 5.1 or later, on the PC, radio unplugged from that PC:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Watch-UsbDevices.ps1 -Mode baseline
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Watch-UsbDevices.ps1 -Mode disks
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\Watch-UsbDevices.ps1 -Mode watch -DurationSeconds 15
```

`baseline` writes a snapshot and exits. `watch` prints arrivals and removals. `disks` lists disks and does not write one. Logs go to `logs/`. Commit the short `summary-*.txt` contents into `TEST_RESULTS.md` if they need to be shared. Leave the JSON, which can contain serial numbers, on the PC.

Allwinner FEL, if it ever appears, is USB VID `1F3A` PID `EFE8`. The script highlights it. Seeing it is not expected during this baseline.

## Firmware classification

```bash
python3 scripts/classify_firmware.py --self-test
python3 scripts/classify_firmware.py sdcard/fel-sdboot.sunxi
```

The classifier hashes and labels a file. It does not write the radio, and a keyword hit is not a feature.

## Layout

```text
scripts/          Windows USB monitor, firmware classifier
tools/            Notes on sunxi-fel and the drivers that are not installed
firmware/         original, research, experimental (those binaries stay gitignored)
backups/          spi-original.bin, the image the recovery writes
logs/             Local USB captures
analysis/         Classifier reports
sdcard/           fel-sdboot.sunxi and the write plan
references/       Source list
```

## Rules that already apply

No MCU update, no donor firmware, no overwrite of `backups/spi-original.bin`, no disk format, no USB driver install, and no development-board image in the radio. The one SPI write this repo documents is [SPI_RECOVERY.md](SPI_RECOVERY.md): the card programs that backup, and only after the hash and JEDEC `1C7017` both match. Physical checks happen with the vehicle parked.



<img width="2496" height="1464" alt="image" src="https://github.com/user-attachments/assets/2afe9593-ddcf-40d5-81e3-c3ee0c9f9dc8" />

<img width="2490" height="1466" alt="image" src="https://github.com/user-attachments/assets/5de272de-0639-4970-a478-95b32e94e941" />

