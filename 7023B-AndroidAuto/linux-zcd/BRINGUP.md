# Linux bring-up notes

Times below are from the radio logs. The machine clock for the later write notes is America/New_York.

## Boot path

The SD image boots before SPI. Kernel command line uses `root=/dev/mmcblk0p2` and OSTree. UART1 is disabled so PA2/PA3 stay with resistive touch. `ttyS1` is UART0 on PE0/PE1. `ttyS2` is UART2 on PE7/PE8.

Patch `0064` keeps mmc0 at 400 kHz, 1-bit. 25 MHz / 4-bit failed partition scan. That slow card is why LEHU boots take 10–20 minutes. Kernel and root still come up in about 7 s.

## Touch

F1C RTP is at `0x01C24800`, pins PA0–PA3. 0071 left `TP_EN` clear. 0072 set `TP_EN`. Touch then worked and stayed slow.

## Knobs

Factory pins: PF4/PF5 and PE9/PE10. 0073 registered neither knob because the rotary nodes claimed the pins through pinctrl. 0074 dropped that device pinctrl. Both `soc:knob_pf` and `soc:knob_pe` registered.

## Sound

0074 sampled the codec during an 8 s 1 kHz tone. `OM_DACA=0xCCE0803A`: DAC analog on, HP PA enabled, L/R HP mute bits = 1 (manual: 1 = not mute). Cabin stayed silent, so the remaining mute is after the SoC pins. Factory firmware strings did not yield a verified MCU unmute command. Guessed UART bytes stay unsent.

## 0075 diagnostic

A small listen-only image is faster than another full LEHU boot for pin evidence. It can dump GPIO, KEYADC, codec, UART RX, and PE11. It cannot download MCU firmware. MCU V129.49 is a separate chip and is not inside the 8 MB SPI dump.

## Still open

- Cabin audio and Bluetooth
- Front-panel buttons
- Faster SD clock
- Backup camera and reverse detect on PE11
- 0075 radio boot logs
