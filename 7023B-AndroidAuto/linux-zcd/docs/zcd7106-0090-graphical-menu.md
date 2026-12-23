# 0090 graphical diagnostic menu

Offline image prepared 2026-12-23 after Abe asked for a graphical menu with larger side-by-side buttons. The SD card, SPI chip, and MCU were not written. 0090 is not deployed.

## What changed from 0089

0089 drew a 12-line text list and mapped the full 480-pixel height into 12 bands of 40 pixels. A finger easily landed on the neighboring row. The calibration result was replaced by the menu immediately.

0090 draws a framebuffer menu on `/dev/fb0`:

- Four columns and three rows of large buttons.
- Top row: FM, AUDIO, BLUETOOTH, MCU.
- Middle row: CONTROLS, TOUCH, CAMERA, USB.
- Bottom row: SD, RUN ALL, FINISH.
- Each menu button is 187 by 132 pixels.
- A tap selects the button rectangle under the finger. A tap in a gap or on the title selects nothing.
- START, STOP, REPEAT, and BACK are four large buttons.
- FINISH still needs a second CONFIRM tap.
- After the center tap, the calibration result stays on screen until CONTINUE.

The RAM-first boot path is the 0089 path with 0090 names: in-place initramfs at `0x81000000`, `initrd_high=ffffffff`, `panic=0`, `rdinit=/init`, no `root=`, halt if `bootz` returns. Safe SD removal and the two-second touchscreen factory reboot stay in RAM pid 1.

Bluetooth and MCU stay listen-only. No UART, MCU, amplifier, or codec command was added.

## Host result

`PASS host_0090_ram`. `MEMORY_0090_OK`. `PREDEPLOY_0090_OK`.

- Initramfs `zcd-0090.cpio.gz` SHA-256 `B5AB5F24C18466CFEC9017EBC8356C0962C668EC2218756F1B77FED42277AF80`, 4478535 bytes.
- Boot script `f1c-boot-0090.scr` SHA-256 `24863A163389935C723A4E7C65BE6717B45DA22F10F2FE58EBD746A6EE4980A0`.
- In-place initramfs `0x81000000-0x81445647`. Relocated 12 MHz DTB stays `0x817fa000-0x817fed2f`. Those regions do not overlap.
- Kernel `zImage` remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`.

Do not write this image to the card until Abe approves that write.
