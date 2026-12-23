# 0088 safe detach and touch mapping

Prepared 2026-12-22 after the 0087 radio return. The live card still holds 0087. This revision is not ready for a card write.

## 0087 result

0087 booted, wrote `MENU FINISH`, started RAM finish, and showed `SAFE DETACH FAILED`. The helper did not save the failing errno. Details are in `output/card-read/extract-0087-return/ANALYSIS.md`.

## Touch mapping

`sun4i-ts` reports ABS_Y from 0 to 4095. 0087 divided the raw Y value by 480, so the saved 0075 values 853 and 1429 both selected FINISH. 0088 reads `EVIOCGABS` and maps the raw range onto the menu rows. Host checks:

- Y 853, rows 10, range 0..4095 → row 3
- Y 1429 → row 4
- Y 200 → row 1
- Y 4000 → row 10

## Shutdown diagnostics

The finish helper now keeps `/var/log/zcd-ram-finish.log` and `/ram/finish/zcd-ram-finish.log` open. It records mounts, pid 1 executable, root, and cwd, and every unmount errno. A failed detach shows:

```
SAFE DETACH FAILED
FAIL <operation> errno=<n>
POWER OFF THE RADIO
DO NOT REMOVE THE SD CARD
```

If p3 was already unmounted, the helper tries a normal remount of p3 and writes the failure log there. Lazy unmount and `MNT_DETACH` are still unused. `SAFE TO REMOVE SD CARD` still requires `/proc/mounts` to show no `mmcblk` or `/dev/root` mount.

## Why pivot_root from the current boot cannot finish the detach

Host experiment `sdroot-pin-experiment.txt`:

- pid 1 started from the SD-like root. `pivot_root` succeeded. `umount /oldroot` failed with errno 16. pid 1 executable became `/oldroot/init`.
- pid 1 started from RAM. The SD-like disk was mounted only as data. That data unmount succeeded.

The current OSTree boot starts `ostree-prepare-root`, then BusyBox `/sbin/init`, from p2. `f1c-boot.cmd` loads the kernel and device tree with no initramfs. A child helper cannot make that SD root unmountable while pid 1 still runs from it.

## 0088 RAM init

`zcd-ram-init` is the RAM-started pid 1 helper. Host test confirms the intended rule: SD partitions are data mounts, and `SAFE TO REMOVE` is printed only after those mounts are gone. The helper is not yet the radio's pid 1. That needs an initramfs or another boot path that starts pid 1 from RAM. Until that path is built and validated, do not write the card and do not request another car visit.

## Host validation

`PASS host_0088` and `HOST_0088_OK`. The interactive menu host test still runs the nine screens. UART helpers still refuse transmit. The verified 12 MHz OSTree DTB is unchanged. The live card was not written.
