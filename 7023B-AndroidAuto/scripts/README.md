# Scripts

## Watch-UsbDevices.ps1

Windows-only. Read-only.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Watch-UsbDevices.ps1 -Mode baseline
powershell -NoProfile -ExecutionPolicy Bypass -File .\Watch-UsbDevices.ps1 -Mode disks
powershell -NoProfile -ExecutionPolicy Bypass -File .\Watch-UsbDevices.ps1 -Mode watch -DurationSeconds 15
```

The process execution policy lasts for that process. It does not change the machine policy.

The script uses `Get-PnpDevice`, `Get-PnpDeviceProperty`, `Get-CimInstance` (`Win32_SerialPort`, `Win32_DiskDrive`, `Win32_LogicalDisk`), `Get-Disk`, `pnputil /enum-devices`, and `Win32_DeviceChangeEvent` when WMI registration succeeds. USBView is recorded if it is already installed. The script does not download it.

Logs land in `..\logs\`.

## classify_firmware.py

Python 3. Read-only.

```bash
python3 classify_firmware.py --self-test
python3 classify_firmware.py ..\sdcard\fel-sdboot.sunxi --output ..\analysis\fel-sdboot.txt
```

## What these scripts refuse to be

They contain no `Format-Volume`, `Clear-Disk`, `Initialize-Disk`, `pnputil /add-driver`, `pnputil /delete-driver`, or `sunxi-fel spiflash-write` invocation. A static scan in the test notes checks the PowerShell file for those strings.
