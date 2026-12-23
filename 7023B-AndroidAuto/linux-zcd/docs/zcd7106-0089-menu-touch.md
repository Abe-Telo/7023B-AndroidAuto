# 0089 menu targets and calibration pause

Recorded 2026-12-23 after the 0089 menu photo. The card was not written.

## What the photo shows

The screen shows `ZCD7106 MENU ZCD7106-20261223-0089` and the menu items `1 FM` through `10 RUN ALL`, then `12 FINISH`. RAM pid 1 started. The 0088 panic before `/init` did not repeat.

## Why the rows are hard to hit

`show_menu` draws a plain text list on `/dev/tty0`. `read_touch_choice 12` maps the full 480-pixel panel height into 12 equal bands. Each band is 40 pixels tall. The drawn text sits at the top of the screen and does not fill those bands. A finger on this resistive panel easily lands in the neighboring band.

The title line is also inside the first band, so a tap near the title can select FM.

## Why the calibration result is hard to read

`calibrate_touch` shows the four corner prompts, then the center coordinates and `swap` / `invert_x` / `invert_y`. It then returns immediately. The menu clears the screen. There is no pause and no CONTINUE tap.

## Proposed change, not installed

- Draw large on-screen buttons instead of a tiny text list.
- Use two menu pages if needed, so each button is tall enough for a finger.
- Map a tap to the button rectangle under the finger, not to 12 equal full-height bands.
- After calibration, keep the result on screen until Abe taps a large CONTINUE button.
- Keep listen-only Bluetooth and MCU, RUN ALL, safe SD removal, and the two-second touchscreen factory reboot.

Do not write this change to the card until Abe approves that image.
