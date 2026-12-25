# 0091 menu dispatch correction

Prepared offline on 2026-12-23 after the 0090 return. Installed on 2026-12-24 after Abe approved 0091 deployment. SPI and MCU were not written. The graphical layout and the RAM-first boot are unchanged from 0090.

## Why 0090 ignored every menu tap

0090 `log()` printed each diagnostic line to stdout. `read_menu_choice` logged the tap and then echoed the hit name. The main loop captured both, so `_choice` became a multi-line string. `run_choice` ignored it. Calibration CONTINUE worked because that path does not capture `log()` stdout.

Host test `ZCD_HOST_TEST=1` skipped the live loop and fed `ZCD_MENU_SCRIPT` choices, so it did not catch the bug.

## What 0091 changes

- `log()` writes only to the RAM log file.
- `read_menu_choice` returns only the button identifier.
- Helper stderr goes to RAM `helper.err`, not to the SD log.
- Diagnostic results stay in `/ram/ZCD7106-20261223-0091` during the menu.
- FINISH copies those results to `/var/log/ZCD7106-20261223-0091`, syncs, then pid 1 detaches.
- A failed save or detach shows DO NOT REMOVE THE SD CARD. SAFE TO REMOVE is shown only after a verified detach.
- The 4×3 menu, 187×132 buttons, START, STOP, REPEAT, BACK, HOME, RUN ALL, FINISH, CONFIRM, and CONTINUE stay in the same places.
- One press-and-release remains one action. A finger that is already down is discarded until idle.

RAM-first boot and the 12 MHz SD configuration are unchanged: kernel `0x80008000`, initramfs `0x81000000`, 12 MHz DTB `0x80C00000`, `initrd_high=ffffffff`, `panic=0`, `rdinit=/init`, no `root=`.

## Host validation

The production dispatch test feeds real button coordinates through `read_menu_choice` and `run_choice`. Each named button must execute its function before RUN ALL. The build fails if a tap is ignored or if a test never starts.

- `PASS press_release_one_action`
- `PASS production_dispatch`
- `PASS log_write_fail_contained`
- `PASS host_0091_ram`
- `MEMORY_0091_OK`
- `PREDEPLOY_0091_OK`

Initramfs `zcd-0091.cpio.gz` SHA-256 `A6F0EFDC7F82F56C7AC528A487C12963C85F2B0C37351674EA1681A6A7691B0C`, 4485237 bytes. Boot script `f1c-boot-0091.scr` SHA-256 `E41844BBAD0A540AFED2AC0BCCAFC98A0586EA1707F73B3ECC32028D8C35AA35`. In-place initramfs `0x81000000-0x81447075`. Kernel `zImage` remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`. The 12 MHz DTB remains `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`.

0091 booted. Return p2 `4D2646B326E4EA0A65E0C28E05F9DC1A33F549C951E2497BC11BD7677C6DD368`. Menu taps started named tests. FINISH saved results. TOUCH, USB, SD, and RUN ALL remain `NOT TESTED`. The card is in the PC reader and was not written.
