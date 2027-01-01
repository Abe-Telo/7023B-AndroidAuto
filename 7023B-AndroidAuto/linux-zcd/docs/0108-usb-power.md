# Front USB power and Archer T3U, 0108

Decision: keep the 0108 host configuration. No evidence calls for a new MCU request, GPIO drive, PE2 change or device tree regulator. Direct adapter power remains unverified. No physical card or radio used for this review.

From linux-zcd run python3 -B tools/wifi/audit_usb_power.py BACKUP RETURN_DIR PACKAGE_DIR with dtc installed. Inputs are the original 8 MiB spi-original.bin, the saved output/0107r3-return directory and output/0108. Use regular offline copies only.

## Factory and Linux

The hash-checked SPI script at 0x607C lists usb_para at 0x66A4 and usbc0 at 0x66CC. Global enable 1, controller count 1, mode 0. Controller enable 1, port type 2, detect type 3, scan delay 2. These numbers are config fields, not UART commands. The MINFS entry at 0x25428 is usb_host0.drv. Its expanded code has configuration lookups at 0x8428/843C/8450 followed by SVC 0x1800 for usb_id_gpio, usb_det_vbus_gpio and usb_drv_vbus_gpio. None of those three settings appear in the controller section. Generic driver support does not establish an assigned pin, a fixed supply or MCU control.

The saved p2 OSTree Linux 6.18.42 kernel 99d704ba and DTB 5363cb7e have the MUSB controller in host mode with PHY enabled. Neither node specifies VBUS. The dummy supply warning in p3/messages precedes host registration and later enumeration. It is not a voltage reading. The 0108 boot script still loads the existing p2 kernel and DTB.

## Saved observations

0083/84/85/86 board-probe logs contain 8/8/4/8 samples at 480 Mb/s of 22d9:2765 on 1-1. 0095 and 0097 menu logs show 22d9:2765 and 22d9:2769 at 480 Mb/s. 0103R2 menu recorded 22d9:2765. These are observations of a battery-powered phone over multiple runs. No equivalent measured T3U load, voltage or current margin. No overcurrent line in the checked p3/messages. Prior 0074 Babble in hardware notes has no proven electrical cause.

## Adapter

Final 0108 initramfs 111f640c and separate kit 56fccb71. All 16 ordered modules have matching release and ordered dependencies. rtw88_8822bu has the 2357:012d alias and the 8822b firmware is present. This is a static match. Radio binding and association remain untested. rtw88_usb exposes switch_usb_mode, default Y. If a repeated disconnect occurs on driver binding, record kernel events and power first. Do not infer undervoltage from a disconnect alone.

## Before direct use

Keep Wi-Fi off initially. Confirm the front USB-A port power and current capability using a suitable USB power tester and known safe load within the documented port rating. A no-load reading alone cannot establish margin. If power capability is unknown, prefer a compliant externally powered USB data hub with documented upstream backfeed protection after confirming normal port voltage. A hub changes the topology, so record that separately. Never connect a PC host port to the radio host port or inject power through a Y lead. Record enumeration, driver binding, association, DHCP and SSH separately. Stop on power instability, resets or abnormal heating.
