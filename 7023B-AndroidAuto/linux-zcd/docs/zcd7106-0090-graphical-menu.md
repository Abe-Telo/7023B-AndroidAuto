# 0090 graphical diagnostic menu

Installed 2026-12-23 after Abe approved 0090 deployment following the 0089 return. SPI and MCU were not written.

## Why 0089 AUDIO started 121 times and FM started 17 times

The 0089 return `menu.log` has 174 touch samples. 133 of those samples mapped to row 1. After each completed FM or AUDIO run, the next recorded tap is almost always `y` 25–66, `row=1`.

0089 action screens mapped the full 480-pixel height into 4 bands of 120 pixels. START occupied `y` 0–119. A tap near the top of the screen after a finished test therefore started the same test again. AUDIO is a fast mixer dump, so a hold or queued top-of-screen events retriggered many times. FM is slower, so it restarted fewer times.

`zcd-touch-choice` opened `event1` on each wait and accepted the next press-and-release. It did not flush queued events, wait for an already-down finger to lift, debounce, or lock out input after a screen change.

The first FM sequence shows the same pattern: two row-1 taps, then after `STEP OK fm` another `y=25 row=1` immediately starts `MENU FM START` again. FINISH was never selected.

## What 0090 now does

- One intentional press-and-release is one action. A finger that is already down is discarded until it lifts. The panel must be idle about 200 ms before the next selection. Holding a button does not repeat the test.
- Menu buttons stay 187 by 132 pixels. Test screens use large START, STOP, REPEAT, BACK, and HOME buttons. A tap at the old 0089 restart point `y=25` selects nothing.
- After a test, the result stays on screen until REPEAT or HOME. REPEAT runs that test again without a reboot.
- Calibration results stay on screen until CONTINUE.
- Each result shows DIAGNOSTIC and HARDWARE separately, with PASS, FAIL, UNKNOWN, or NOT TESTED. Cabin or glass stays UNKNOWN until seen.
- Live measurements appear while a test runs, with a STOP button.
- FINISH still needs CONFIRM. After RAM detach the screen says SAFE TO REMOVE SD CARD. After the card is removed, holding the screen for two seconds reboots the factory radio.

RAM-first boot and the 12 MHz SD configuration are unchanged: in-place initramfs at `0x81000000`, `initrd_high=ffffffff`, `panic=0`, `rdinit=/init`, no `root=`.

## Host and install result

`PASS host_0090_ram`. `MEMORY_0090_OK`. `PREDEPLOY_0090_OK`. `VERIFY_0090_LIVE_OK`.

- Initramfs `zcd-0090.cpio.gz` SHA-256 `7A7A3DCFE820722E06632CCAF5AC6FFFFC51DF0256F777DA3DB667B1F31FC6AC`, 4482519 bytes.
- Boot script `f1c-boot-0090.scr` SHA-256 `1260649B70CF51777D579F48CD72F9097911007B5B200D9636C16B528F8F20BA`.
- Installed p2 `C6EB4076C3A36E23294DA516ED77BE4D550021A4D055383D20E3DEA8D37598B4`.
- p3 stayed `CF0DBDAD83B4E71E23436353EFBB552A8FFD3916A975809FD7A8154E962961A8`, so the 0089 record is preserved.
- OSTree DTB remains the 12 MHz file `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`.
- In-place initramfs `0x81000000-0x814465d7`. Relocated 12 MHz DTB stays `0x817fa000-0x817fed2f`.
- Kernel `zImage` remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`.

The card was ejected after the live hashes matched.

## 0090 return, 2026-12-23 after 5:25 PM ET

The card came back in the PC reader. The return read did not write the card.

- Return p2 matches installed 0090 `C6EB4076C3A36E23294DA516ED77BE4D550021A4D055383D20E3DEA8D37598B4`.
- Return p3 is `9B6D74ADC47EA247ECFF36CB1ABE46973B4ED5D6C5861D63B2B296642BF95FB6`.
- Calibration completed. Center matched the photo: `RAW_X=2113 RAW_Y=1978 X=387 Y=231`. CONTINUE ran.
- 23 later menu taps hit named buttons, including FINISH 7 times. Every tap was ignored.
- All 0090 tests remain `NOT TESTED`. FINISH and `SAFE TO REMOVE SD CARD` did not run.
- 0089 FM 17 and AUDIO 121 records remain.
- `read_menu_choice` logs the tap, then echoes the hit. `log()` also prints to stdout. `_choice=$(read_menu_choice menu)` therefore captured the log line plus the hit, and `run_choice` ignored it.
- The first boot video shows the menu staying on `TAP A BUTTON` while buttons are tapped.
- The second boot video shows `zcd-menu.sh` line 859 failing to append to `menu.log` with Input/output error after p3 became unwritable.

0091 was later installed as the dispatch correction. See `docs/zcd7106-0091-menu-dispatch.md`.
