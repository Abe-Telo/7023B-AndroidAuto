# Tools

Host tools used later, after the radio is in a known recovery mode and the specific command has been approved.

| Tool | Role | Status |
|---|---|---|
| `Watch-UsbDevices.ps1` | Observe Windows USB devices | Ready. Read-only. |
| `classify_firmware.py` | Hash, classify, and search a firmware file | Ready. Does not write the file it reads. |
| `sunxi-fel` from [linux-sunxi/sunxi-tools](https://github.com/linux-sunxi/sunxi-tools) | Identify an Allwinner SoC in FEL mode, then read memory | Not installed. Not approved to run against the radio. |
| Zadig / WinUSB | Driver swap so `sunxi-fel` can talk to VID `1F3A` PID `EFE8` | Not approved. Windows can show the VID/PID without this driver. |
| Microsoft USBView | Optional tree view from the Windows Driver Kit | Used if it is already installed. This project does not install the WDK. |
| Binwalk, Ghidra, Capstone | Later dump analysis | Not required for the USB diagnostic. |

`sunxi-fel version` and `sunxi-fel sid` are the only FEL commands that are identification-only. `spiflash-info` and `spiflash-read` come after the SoC ID is known and after approval. `spiflash-write` is out of scope until a verified backup and an explicit flash approval exist.

The prebuilt FEL SD stub lives in `sdcard/fel-sdboot.sunxi`. It is an 8 KB BootROM image. It is not a Windows tool and it has not been written to a card.
