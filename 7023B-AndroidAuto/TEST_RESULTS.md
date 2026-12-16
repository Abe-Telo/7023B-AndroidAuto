# Test results

Experiments are recorded whether they change the radio or only change the plan. The radio has not been plugged into a computer. Diagnostic cards were written after SD-01. The hardware results are in HW-01 and HW-02. The factory FEX body stays out of git. The SPI image that restored the radio is `backups/spi-original.bin`. The procedure is `SPI_RECOVERY.md`.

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
- **Actual result.** Open when this entry was written. HW-01 answers it: the front slot is SDC0. RAW01 and RAW02 booted from SRAM and wrote raw sectors.
- **Risk level.** Low for the radio if the file written is only `fel-sdboot.sunxi`. High if the destination disk number is wrong, or if a vendor update is copied onto the card.
- **Recovery.** Remove the card and reset. See `RECOVERY_PLAN.md`.
- **Next action.** HW-01. The "wait before any write" line is the state of this entry, and the later SRAM results supersede it.

## SD-01 — Drive letter D: on the laptop

- **Purpose.** Tie the letter the operator named to one physical disk before any write.
- **Commands.** Read-only `Get-Disk`, `Get-Partition`, `Get-Volume`, and `Win32_LogicalDisk` on `LAPTOP-D749I88R`. No `diskpart`. No write.
- **Expected result.** One removable disk, distinct from the NVMe system disk.
- **Actual result.** Captured at 4:45 PM Eastern (America/New_York), 14 Dec 2026. `D:` is disk 1, `Realtek PCIE Card Reader`, bus SCSI, 127865454592 bytes, MBR, boot false, system false. Partition 1 is type IFS, 127848677376 bytes. The volume is unlabeled exFAT, 127831900160 bytes, drive type Removable, health Warning. Free space 115401555968 bytes, so about 12 GB of files are already on the card. Disk 0 is `SDDPTQD-1T00-1124-WD`, NVMe, 1024209543168 bytes, GPT, boot true, and its Windows volume is `C:`. Serial numbers were not recorded in this note.
- **Risk level.** The read was low risk. A later write to the wrong number would hit the laptop SSD. Disk 1 is the only removable disk in this snapshot.
- **Recovery.** Not required. Nothing was written.
- **Next action.** This entry stopped at identification. HW-01 is the later result. Serial numbers stay out of this file. The volume health Warning was unresolved at 4:45 PM.

## FW-00 — Firmware classification self-test

- **Purpose.** Prove the classifier labels an eGON stub, a gzip, an 8 MB image, and UTF-16 strings without calling a string hit a feature.
- **Commands.** `python3 scripts/classify_firmware.py --self-test` and `python3 scripts/classify_firmware.py sdcard/fel-sdboot.sunxi --output analysis/fel-sdboot.txt`.
- **Expected result.** Self-test passes. The stub report says Allwinner BROM boot stub and SHA-256 `2ccec08a026840571f3804671ba72afae840db27112a43f2b1f122075bc808bc`.
- **Actual result.** Self-test passed. The stub report matches that hash, size 8192, `eGON.BT0` at offset 4, classification "Allwinner BROM boot stub". The only keyword hit is the header string `eGON`. A static scan of `Watch-UsbDevices.ps1` found the PnP, pnputil, WMI, serial-port, disk, and FEL checks, and found none of the write or driver-install cmdlets.
- **Risk level.** None. Read-only on a file that is already a copy of the public stub.
- **Recovery.** Not required.
- **Next action.** Run the same classifier on any dump before it is described as a full image.

## HW-01 — SRAM boot, SPI-A, and DRAM training

Recorded 15 Dec 2026 (America/New_York) from the laptop notes and the verified SPI-A read. This entry has no credentials and no factory script. The completed image is now `backups/spi-original.bin`.

- **Purpose.** Record what the SRAM diagnostics and the factory FEX already showed.
- **RAW01 and RAW02.** Proved SRAM SD boot and raw writes. The front slot is SDC0.
- **RAW03.** ARM926 MIDR `0x41069265`. SPI JEDEC `1C 70 17` (8 MB). DRAM was entered and did not return.
- **SPI-A.BIN, incomplete.** SHA-256 `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84`. The last 498,688 bytes, from file offset `0x786400`, were still the `0xA5` fill. The file contains the ZCD7106 factory FEX. DRAM parameters: 168 MHz, DDR, 16-bit, cas field 4. That field is flags. Timing CAS is 2. The constant is `0xA7CEC942`. LCD 800×480 data is for later software. Boot0 does not program LCD or LED pins. LEDs PD20, PD21, and PE4 are mux 0 inputs. HW-02 is the completed pair.
- **DRM01.** Stopped at the DDR/SDR type scan.
- **DRM02.** DDLYR moved from `0x00090900` to `0x00090901`. Bit 0 stayed set on all 8 pipes.
- **DRM03.** The factory clock switch works: CPU 408 MHz, AHB 204 MHz, APB 102 MHz, peripheral 816 MHz. SD writes survived. The timer counted. DDLYR bit 0 was still stuck. The next skipped factory step is the codec sequence at `0x1E74`.
- **Risk level.** The published record is the hash and these measurements. The SPI chip was read. This note does not erase it or program it.
- **Recovery.** Remove the diagnostic card and restart the car. The SPI image remains the software that runs with the card out.
- **Next action.** HW-02. DRM04 issued the DRAM initialization command this series had skipped. The codec sequence at `0x1E74` stayed skipped. This note does not program SPI, the LCD, or the LED pins.

## HW-02 — DRAM success, the SPI pair, and the panel through DRM28

Recorded from the car reads through 5:16 AM Eastern (America/New_York), 16 Dec 2026. Every image in this section ran from the microSD boot slot. Removing the card and restarting returns the radio to the SPI firmware. None of these images programmed or erased the SPI chip or the MCU. An extracted FEX file stays out of git. The later restore of the chip is SPI-REC, below.

### DRAM

DRM04-20261215A, checksum `F1EDCA8A`, length 12288, ran in the car. The read at 1:06 AM Eastern on 15 Dec 2026 kept a good CRC on every new record.

Sector 1814: SCTLR before `0x00080048`, written `0x00080049`, after `0x00080048`, 4 polls, note `sctlr bit0 cleared`. All eight delay-line scans cleared in 4 to 7 polls. The type count is 8 clears and 0 stuck, with DDLYR bits 5:4 set on 5 pipes, recorded as DDR. The read-pipe search left SCTLR `0x00080108` and DDLYR `0x00101000`, pipe 4. Capacity is 64 MB, column 10, row 13, DDR. The memory check reported 0 mismatches. Clocks after the switch stayed CPU 408 MHz, AHB 204 MHz, APB 102 MHz, peripheral 816 MHz. The timer delta was `0x0034669E`. DRM05 repeated the same DRAM result.

The visible DRM04 result was the backlight. The programmed backcolor was white (`0x00FFFFFF`) and sector 1830 shows the color cycle was entered. Later backcolor writes did not change the glass. Register readback: video PLL `0x91000000` with the lock bit set, TCON `0x800001A0`, dot clock `0xF0000008`, DEBE mode 3, PWM period `0x00C700BE`. PD16–PD19 were function 2. PE12 was function 4, the lamp. PD20 and PD21 still read function 7.

### SPI pair

The factory script has one chip select. JEDEC `0x0017701C` is one 8 MiB (64 Mbit) device. The 15 Dec 2026 read finished both copies of that chip. They match.

SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`

Each file is 8,388,608 bytes. The earlier hash `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is the incomplete file. Its tail was still `0xA5`, and the second file of that attempt was an 8 MiB `0xA5` fill. The completed image contains 22,599 bytes of `0xA5`, scattered through the data. The first bytes are the factory `eGON.BT0` header, length 13824. The files stay on the laptop. They are not in this repository.

### Locked panel clock

DRM08 put the 525-line field on the wire. The glass showed the vertical bars rolling about one screen per second. 270 MHz / 8 is 33.75 MHz. 1055 × 525 × 60 Hz is 33.23 MHz, about 1.6 percent fast.

DRM09 wrote vertical timing `0x042A0021`, the 533-line field (hardware field = lines × 2, so `(1066<<16)|33`). The register read back as that value. The two TCON `0xFC` samples were `0x30390000` and `0x319B0000`. Bit 31 was clear, so the FIFO did not underflow. The line field moved from 57 to 411 in 2,984,672 counts of the 24 MHz timer, 0.124 seconds. That is a 3.00 MHz dot clock, which is 24 MHz / 8. The video PLL word `0x81000000` has N and M both zero, and that encoding is 24 MHz.

DRM10 wrote video PLL `0x81002C03`. That is 24 MHz × 45 / 4 = 270 MHz. The divider stayed 8 and the vertical field stayed `0x042A0021`. The car read at 1:21 PM Eastern on 15 Dec 2026: PLL `0x91002C03` (the programmed word plus the lock bit), TCON clock `0x80000000`, divider `0xF0000008`, vertical `0x042A0021`. Scan lines 180 and 432, the same 0.124 second gap, match 33.75 MHz through a 533-line frame. Bit 31 was clear. The first framebuffer word was `0xF800F800`. The bars held still. That is the locked clock: PLL `0x81002C03`, divider 8, vertical `0x042A0021`. Later images kept those three values.

### What each image showed

| Image | Car result |
|---|---|
| DRM04 | DRAM initialized. 64 MB, 0 mismatches. Both SPI copies match the hash above. Backlight on. The white backcolor was programmed and was not a confirmed scanned color. |
| DRM05 | Bars were in memory (`0xF800F800`, DEBE mode `0x103`). The glass showed the backlight. |
| DRM06 | Same DRAM and memory result. The on-screen log was not seen. TCON clock was still the 1× PLL. |
| DRM07 | Black screen, no backlight. The program never reached the lamp. A marker write targeted a banned sector and the writer hung. The 525-line timing did not run. |
| DRM08 | Rolling color bars. 525 lines at about 33.75 MHz. |
| DRM09 | 533-line field confirmed. Dot clock measured at 3.00 MHz. The picture still rolled. FIFO bit clear. |
| DRM10 | Steady red, green, blue, white, and black bars. PLL locked, divider 8, vertical `0x042A0021`, FIFO clear. |
| DRM11 | Written, then replaced before the car visit. |
| DRM12 | SCREEN 1 through SCREEN 8 logged. The glass kept picture 1, the steady bars. |
| DRM13 | All eight pictures logged. The glass kept the console painted before the numbers. |
| DRM14 | All eight numbers logged. The glass kept the first picture. |
| DRM15 | All eight stages logged. The glass flashed blue when the display engine restarted and kept the earlier picture. |
| DRM16 | Memory held white, red, green, then a black/white split. The glass stayed blue and half white. FIFO underflow is below. |
| DRM17 | Engine left running. Memory held green, then blue and yellow. FIFO bit stayed clear. The glass stayed blue and white. Write-back status ran and the cleared buffer stayed empty. |
| DRM18 | Memory held green, then blue and yellow. FIFO bit stayed clear across 48 samples and both write-back trials. The glass stayed blue and white. Write-back did not capture a frame. The recovery log has no separate DRM19 visit; the byte-address trial is this result. |
| DRM20 | White text frame in memory, checksum `3A388D21`, first word `0xFFFFFFFF`, FIFO clear, line 508. The glass showed steady horizontal cyan and pink bands. No letters. The second stage did not record. |
| DRM21 | Text frame in memory, checksum `391E3C5F`, first word 0, FIFO clear, line 513. The glass showed the same bands. |
| DRM22 | Four frames correct in memory. FIFO clear and the line counter moved on every sample. The glass stayed blue and white. |
| DRM23 | Written at 4:09 AM Eastern on 16 Dec 2026 and replaced before a car visit. Never booted. |
| DRM24 | Black glass, backlight on. Sectors 1781–1788 stayed empty. The second-stage entry fault is below. |
| DRM25 | All five pictures were in memory. Clean white, then FIFO underflow. Details below. |
| DRM26 | Built and not written. The pack stores the ELF entry and the boot jumps to that word. |
| DRM27 | Written at 4:47 AM Eastern and replaced before a car visit. Never booted. |
| DRM28 | Ran. Entry `0x80000000`. Brief white, then a stable vertical split. FIFO flag set after the first sample. Details below. |

### Smear and FIFO underflow

TCON register `0xFC` bit 31 is the FIFO underflow flag. Bits 25:16 are the scan line.

DRM16 restarted the display engine. The framebuffer checksums changed (`47B8A7EF` white, `3198566A` red, `2E0E54C2` green, `7A5135EE` black/white split) and a 100×60 sample matched the split. Bit 31 was clear on the first frame (`0x10160000`, line 22) and set after the restart (`0x90690000`, `0x90E90000`, `0xB1C00000`). The glass stayed blue and half white.

DRM17 and DRM18 left the engine running. Bit 31 stayed clear while memory changed from green to blue/yellow. The glass stayed blue and white. Write-back raised a busy bit and left the sentinel words in place.

DRM20 and DRM21 scanned a correct text frame with bit 31 clear. The glass showed horizontal cyan and pink bands and no letters. Both the split commit and the one-shot enable smear that frame. DRM22 then logged four different frames, each with bit 31 clear and a moving line counter, while the glass stayed blue and white. The pixels in DRAM were not the pixels on the panel.

### DRM25 clean white

DRM25-20261216D, checksum `321226A2`, length 7168, ran in the car. The read was 4:42 AM Eastern on 16 Dec 2026. Sector 1787 is `LOADED`. The stage header was 3236 bytes, CRC32 `68DCEF63`, destination `0x80000000`.

The glass went black, then a uniform solid white, then white on the left with flickering blue, then solid white again. Picture 4 is the only full-white frame. That is the clean white. Its framebuffer checksum is `47B8A7EF` and its first word is `0xFFFFFFFF`.

| Sector | Picture | Frame checksum | First word | TCON `0xFC` | Line | FIFO |
|---|---|---|---|---|---|---|
| 1781 | 1, HSYNC inverted | `4EC968AE` | `00000000` | `B12E0000` | 302 | underflow |
| 1782 | 2, VSYNC inverted | `F03D2C21` | `F800F800` | `91370000` | 311 | underflow |
| 1783 | 3, dot clock inverted | `60239A8D` | `FFFFFFFF` | `91370000` | 311 | underflow |
| 1784 | 4, data enable inverted | `47B8A7EF` | `FFFFFFFF` | `91370000` | 311 | underflow |
| 1785 | 5, XRGB8888 bars | `4353B650` | `00FF0000` | `B04F0000` | 79 | underflow |

Every first word matches the picture in memory. DEBE mode stayed `0x103`. Pictures 2, 3, and 4 logged the same stuck scan word `0x91370000`, line 311, while three polarities were applied. The survey read CPU id `0x41069265`, video PLL `0x91002C03`, and divider word `0xF0000008`. The text and the color bars were in memory and did not appear as drawn. Records 1781–1787 were still on the card when DRM28 was installed.

### Second-stage entry

DRM24-20261216C jumped to the first byte of the raw second-stage binary. `objcopy` starts that binary at the lowest load address. With `-Os`, `wait_ticks` landed at `0x80000000` and `stage_main` at `0x800007F4`, 2036 bytes later. The ELF entry was not compared with the first byte. The CPU ran the timer wait. The pictures never started. The glass was black with the backlight on, and sectors 1781–1788 stayed empty. The stage header itself was intact: 3224 bytes, CRC32 `23F04A5E`, destination `0x80000000`.

DRM25 links `stage_main` at `0x80000000`. The ELF entry, the load address, and the first instruction are that function. The pictures ran, and the clean white is the result of that entry.

From DRM26 on, the pack stores the ELF entry and the boot jumps to that word. The build stops unless the ELF entry, the load address, the linker origin, the map's `stage_main`, and the first disassembled function are the same address, and unless the first call in `stage_main` is the arrival record. DRM28's car record is that check on the radio: sector 1790 is `ENTRY`, CPU `0x41069265`, entry `0x80000000`. Sector 1798 is `LOADED`, 3436 bytes, CRC32 `E2780BAE`.

### DRM28

DRM28-20261216G, checksum `D371FA30`, length 7680, SHA-256 `80955CBE8D633A8D64FA5086AD8DB6ECE2FA300118E72D3AFC4372EE1B0EE673`, was written and ejected at 5:03 AM Eastern on 16 Dec 2026. It replaced DRM27, which was never booted. The panel is armed after memory training. Data-enable polarity `0x18000000` is written once, the same polarity as the DRM25 clean white. The timing is not rewritten between pictures.

The clip, about 5:10 AM Eastern, shows the glass go dark, then briefly full white, then a stable vertical split: pale pink on the left, blue with horizontal scan lines on the right. No letters and no color bars. The boot checksum matched. Picture memory matched DRM25: bars checksum `F03D2C21`, first word `0xF800F800`; white checksum `47B8A7EF`, first word `0xFFFFFFFF`. Polarity stayed `0x18000000`. DEBE stayed `0x103`.

Six TCON `0xFC` samples per picture:

| Picture | Samples |
|---|---|
| 1, text | `30010000` line 1, flag clear; then `B0020000` line 2, flag set, and the flag stayed set through line 23 |
| 2, bars | `900A0000` line 10, flag set, four more times, then `901F0000` line 31 |
| 3, white | `900A0000` line 10, flag set, three more times, then `901F0000` line 31 twice |

The first sample of the boot was clear. About 100 ms later the flag was set, and it was still set after each wait, after both picture changes, at the comparison read (`0xB1310000`, line 305), and through the knob watch. Waiting and changing the picture did not clear it. The line number crept. It did not freeze at 311 the way DRM25 pictures 2–4 did. Sector 1794 read the five DRM25 scan words back and matched them, mismatch count 0. Sectors 1781–1787 were not overwritten.

The same boot enabled the key ADC with control word `0x02000141` and, for about 40 seconds, read that result and the data registers of ports A, B, C, E, and F. No pin was muxed for the watch. Port D is the panel bus. Sector 1795 showed no change on those ports. The ADC code moved 39, 40, 39. The codec, amplifier, LEDs, touchscreen, USB, UART, and MCU were not driven.

- **Risk level.** The published record through DRM28 is these measurements and the SPI hash. Through DRM28 the chip was read. It was not erased or programmed.
- **Recovery.** Remove the diagnostic card and restart the car.
- **Next action.** The framebuffer is correct in DRAM and the locked clock is known. The glass still smears that frame, and the FIFO underflow flag sets after the panel is armed. This note does not write the card, the SPI chip, or the MCU.

## SPI-REC — original image written back

- **Purpose.** Put the original 8 MB image back on the SPI chip after an interrupted firmware update left the screen black.
- **Commands.** `sdcard/diag/sram-spirec/build-inner.sh` on Ubuntu 24.04, then `sdcard/diag/Install-SpiRecovery.ps1`. The card was Disk 1, the Realtek reader, 127865454592 bytes. Disk 0 was not written.
- **Expected result.** The flasher hashes the card copy, requires JEDEC `1C 70 17`, erases, programs, and halts at stage 15 with SHA-256 `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`.
- **Actual result.** The card was written and ejected on 16 Dec 2026. The boot image was 21504 bytes, eGON checksum `DEB13102`, sectors 16 through 57. The 8 MB file was at LBA 58440 for 16384 sectors, and a raw read of those sectors matched the backup. The loader was 7489 bytes with `ORIGEXT1` at offset 7349. Abe reported the radio back up the same day. Sector 2000, read before that boot slot was later cleared, was stage 15: JEDEC `1C 70 17`, `first` `FFFFFFFF`, and that SHA-256. The MCU was not written.
- **Risk level.** The chip was erased and programmed with its own backup. A power cut during the erase or the program leaves the chip incomplete. The same card is the way to finish the write.
- **Recovery.** [SPI_RECOVERY.md](SPI_RECOVERY.md).
- **Next action.** After the radio was up, the boot slot was cleared and an MP5 package was put on the FAT volumes so the menu update could be tried. That package is not this backup, and it is not in git. Choosing MCU is still closed.
