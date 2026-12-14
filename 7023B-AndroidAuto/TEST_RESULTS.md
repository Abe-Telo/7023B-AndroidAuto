# Test results

Experiments are recorded whether they change the radio or only change the plan. The radio has not been plugged into a computer, and no card has been written.

## USB-00 — Can the front USB-A port be connected to a PC?

- **Purpose.** Decide whether Phase 1 may connect the radio to Windows.
- **Commands.** None on the vehicle. Research is in `RESEARCH.md`.
- **Expected result.** A cable and a mode where Windows can see a USB device without tying two 5 V rails together.
- **Actual result.** No such cable exists for the tests that were proposed (normal running, startup, P-Link). The socket is USB-A, used as a host, and it sources 5 V. The PC's USB-A ports also source 5 V. An ordinary A-to-A cable joins those rails. A VBUS-cut cable avoids the 5 V short and still cannot enumerate, because the running firmware keeps the only USB controller in host mode. FEL would change the role, and the board's VBUS switch in that state is unmeasured, so FEL is not an approval to connect either.
- **Risk level.** The rejected cable is high risk. This decision did not connect anything.
- **Recovery.** Not required.
- **Next action.** Leave the radio USB port disconnected from the PC. Use `scripts/Watch-UsbDevices.ps1` to baseline the computer only.

## USB-01 — Windows USB baseline on the laptop

- **Purpose.** Record the laptop's USB tree before any radio test, and confirm the Windows tools exist.
- **Commands.** Read-only `Get-PnpDevice`, `Get-PnpDeviceProperty`, `pnputil /enum-devices /connected /class USB`, `Win32_SerialPort`, and a FEL search of the whole PnP store. Radio disconnected. No driver install.
- **Expected result.** No VID `1F3A` PID `EFE8`.
- **Actual result.** Captured on `LAPTOP-D749I88R` at 4:05 PM Eastern (America/New_York), 14 Dec 2026. Session was Windows PowerShell 5.1.26100.9711, not elevated. `Get-PnpDevice` and `pnputil.exe` 10.0.26100.8972 are present. `usbview.exe` is not installed, and the Windows Kits tools directories are absent. The connected USB class is the Qualcomm xHCI controller, two Synopsys dual-role controllers, and one USB 3.0 root hub. No present device has an instance ID starting with `USB\VID_`. No Allwinner FEL device is in the present set or in the stored PnP history. No FTDI, CH340, or CP210x adapter is present. The only serial ports are Bluetooth COM ports. The filtered inventory was 85 present nodes, all status OK. The JSON is `C:\Users\School\Documents\Android-auto\usb-baseline\baseline-20261214-160533.json`, outside the git checkout. The git work tree was left clean.
- **Risk level.** Low. Nothing was written to a disk and the radio was not connected.
- **Recovery.** Not required.
- **Next action.** Run `Watch-UsbDevices.ps1` itself (baseline, disks, and a 15-second watch) so the script, not only the manual queries, is proven on this PC.

## USB-02 — First run of Watch-UsbDevices.ps1

- **Purpose.** Prove the script, not only the hand-written queries, on the laptop.
- **Commands.** Baseline, disks, and a 15-second watch. Log directory `C:\Users\School\Documents\Android-auto\usb-baseline\script-run`. Radio disconnected. The script file was copied onto the laptop without git.
- **Expected result.** Exit code 0, a shareable summary, FEL count 0, and a disk list with no writes.
- **Actual result.** The file landed at 23687 bytes and parsed. Disks exited 0 and wrote nothing. It listed disk 0, `SDDPTQD-1T00-1124-WD`, NVMe, 1024209543168 bytes, and disk 1, `Realtek PCIE Card Reader`, SCSI, 127865454592 bytes. That card-reader medium is not an approved target. Baseline and watch exited 1. `Set-StrictMode` threw at `Get-PropertyMap` because some `Get-PnpDeviceProperty` results have no `Data` member (`PropertyNotFoundStrict`, line 147 of that build). No summary file was written. The 15-second watch did not start. No device arrived.
- **Risk level.** Low. No disk write, no driver change, radio stayed disconnected.
- **Recovery.** Not required.
- **Next action.** Re-run after the property read ignores a missing `Data` member.

The laptop's USB controllers are dual-role. That does not create a safe way to plug the radio's USB-A host into the laptop. A phone-style USB-A-to-USB-C cable would make the laptop the device and the radio the host, so Windows still would not list the radio. The wrong adapter would join two 5 V sources. The port stays disconnected.

## PW-01 — Password screen, already performed on the unit

- **Purpose.** Find an engineering menu.
- **Commands.** Entered on Logo Setting: 1234, 1617, 8800, 3368. Held Product Info. Opened Factory Default.
- **Expected result.** A factory or engineering page, if one is behind those codes.
- **Actual result.** 1234 opens logo selection. 1617, 8800, and 3368 close the dialog with no new page. Product Info does not respond to a hold. Factory Default is a reset confirmation.
- **Risk level.** The reset confirmation is the hazard. It was not confirmed.
- **Recovery.** Not required.
- **Next action.** Stop password guessing. Any further code is a named, single test with a reason, not a list.

## SD-00 — FEL card

- **Purpose.** See whether the front microSD slot is the BootROM's SDC0.
- **Commands.** Not run.
- **Expected result.** Documented in `sdcard/FEL_SD_BOOT.md`.
- **Actual result.** Not started. The stub is in the repo and hashed. It has not been written to media.
- **Risk level.** Low for the radio if the file written is only `fel-sdboot.sunxi`. High if the destination disk number is wrong, or if a vendor update is copied onto the card.
- **Recovery.** Remove the card and reset. See `RECOVERY_PLAN.md`.
- **Next action.** After USB-01, identify one spare card on the PC. Wait for an explicit yes before any write.

## SD-01 — Drive letter D: on the laptop

- **Purpose.** Tie the letter the operator named to one physical disk before any write.
- **Commands.** Read-only `Get-Disk`, `Get-Partition`, `Get-Volume`, and `Win32_LogicalDisk` on `LAPTOP-D749I88R`. No `diskpart`. No write.
- **Expected result.** One removable disk, distinct from the NVMe system disk.
- **Actual result.** Captured at 4:45 PM Eastern (America/New_York), 14 Dec 2026. `D:` is disk 1, `Realtek PCIE Card Reader`, bus SCSI, 127865454592 bytes, MBR, boot false, system false. Partition 1 is type IFS, 127848677376 bytes. The volume is unlabeled exFAT, 127831900160 bytes, drive type Removable, health Warning. Free space 115401555968 bytes, so about 12 GB of files are already on the card. Disk 0 is `SDDPTQD-1T00-1124-WD`, NVMe, 1024209543168 bytes, GPT, boot true, and its Windows volume is `C:`. Serial numbers were not recorded in this note.
- **Risk level.** The read was low risk. A later write to the wrong number would hit the laptop SSD. Disk 1 is the only removable disk in this snapshot.
- **Recovery.** Not required. Nothing was written.
- **Next action.** Wait for an explicit yes that names disk 1. Then copy the whole card to a backup file. The 8192-byte stub is still unwritten. The volume health Warning is unresolved.

## FW-00 — Firmware classification self-test

- **Purpose.** Prove the classifier labels an eGON stub, a gzip, an 8 MB image, and UTF-16 strings without calling a string hit a feature.
- **Commands.** `python3 scripts/classify_firmware.py --self-test` and `python3 scripts/classify_firmware.py sdcard/fel-sdboot.sunxi --output analysis/fel-sdboot.txt`.
- **Expected result.** Self-test passes. The stub report says Allwinner BROM boot stub and SHA-256 `2ccec08a026840571f3804671ba72afae840db27112a43f2b1f122075bc808bc`.
- **Actual result.** Self-test passed. The stub report matches that hash, size 8192, `eGON.BT0` at offset 4, classification "Allwinner BROM boot stub". The only keyword hit is the header string `eGON`. A static scan of `Watch-UsbDevices.ps1` found the PnP, pnputil, WMI, serial-port, disk, and FEL checks, and found none of the write or driver-install cmdlets.
- **Risk level.** None. Read-only on a file that is already a copy of the public stub.
- **Recovery.** Not required.
- **Next action.** Run the same classifier on any dump before it is described as a full image.
