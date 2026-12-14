# 7023B Android Auto

Investigation workspace for a 7023B head unit, platform `ZCD7106-6925C-V2.0`, MCU `V129.49`, build `2021.10.22 19:35:21`. The aim is genuine Android Auto on this radio, with the original SPI firmware left in place until a backup exists.

## Cable

Leave the radio's front USB-A port disconnected from the computer.

That socket is a USB host. It supplies 5 V so a phone or a USB stick can plug into the radio. A computer USB-A port also supplies 5 V. Joining them with a male-to-male cable ties the two 5 V supplies together. Cutting the 5 V wire does not turn the radio into a USB device while its own firmware is running. The diagnostic script watches the computer only.

## Documents

| File | Contents |
|---|---|
| [DEVICE_PROFILE.md](DEVICE_PROFILE.md) | Confirmed readings versus unchecked hardware guesses |
| [RESEARCH.md](RESEARCH.md) | USB role, BootROM, P-Link, firmware files, Android Auto on F1C200S |
| [TEST_RESULTS.md](TEST_RESULTS.md) | Experiments, including the ones that stopped before touching hardware |
| [COMPATIBILITY.md](COMPATIBILITY.md) | Which Android Auto approaches can run on this board |
| [RECOVERY_PLAN.md](RECOVERY_PLAN.md) | How to get back, and what is forbidden until a backup exists |
| [NEXT_STEPS.md](NEXT_STEPS.md) | The Windows commands to run, and the order after that |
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
firmware/         original, research, experimental (binaries gitignored)
backups/          Local-only reads
logs/             Local USB captures
analysis/         Classifier reports
sdcard/           fel-sdboot.sunxi and the write plan
references/       Source list
```

## Rules that already apply

No flash write, no chip erase, no MCU update, no donor firmware, no overwrite of a backup, no disk format, no USB driver install, and no development-board image in the radio. Physical checks happen with the vehicle parked.
