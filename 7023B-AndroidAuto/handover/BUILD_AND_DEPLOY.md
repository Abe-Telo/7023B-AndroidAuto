# Build and deployment

Checked 2026-12-25. The SD card is in the PC reader and still holds diagnostic revision `ZCD7106-20261225-0093`. Do not write a new image until Abe approves that write.

## Tracks

- Diagnostic track: RAM-first graphical menu, listen-only UART, recovered I2C operations, camera preview, knob watch, result save, factory reboot.
- Production track: Linux head-unit software and genuine Android Auto / LEHU. Keep this separate from the standalone diagnostics.

Validate a hardware driver on the diagnostic track before putting it in the production image.

## Current card

| Item | Value |
|---|---|
| Kernel | `ZCD7106-20261221-0081`, `zImage` `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508` |
| Diagnostic revision | `ZCD7106-20261225-0093` |
| Installed / return p2 | `5841C1380C4E6325AC42BD7C2FAFCCA2B269265F96A9A0C6F28DB79350265F60` |
| Return p3 | `D816128F8575232893F90C1376E64020DE41F4CCDCAD6B9EFA80AA662827F6C6` |
| Initramfs | `B0C66571B80ED41F58266954F3097288A19CB60E5B4C1A5126DDAB28D9A4E14B` |
| FAT boot script | `85ED527370D4BA1B6E785DC769C9B16BF9681A4DACD4AB7C60B4A788C82D9E15` |
| Live DTB | 12 MHz / 1-bit `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC` |
| Production SD limit | 4 MHz until Abe approves a production clock change |
| Recovery DTBs on FAT | 4 MHz, 1 MHz, 400 kHz |

## Build

The Linux tree is `f1c200s-linux-zcd`. Diagnostic RAM images are built by the revision host scripts, currently `tools/host-0094-ram.sh`. Host checks used for 0094:

- `PASS audio_listen_host`
- `PASS production_dispatch`
- `PASS host_0094_ram`
- `MEMORY_0094_OK`
- `PACKAGED_LIBS_OK`
- `PACKAGED_CAMERA_PATH_OK`
- `IMAGE_CHECK_OK`
- `PREDEPLOY_0094_OK`

Prepared 0094 hashes, not installed:

- Initramfs `7B88AEAF78FFD8DDD08219BA4BF9C711ADC8111E05E5D6DC5E85773DF5FED6C3`
- Boot script `DFF8CC4F82ED404B97D4B27978F165871CEE6A27E897E7CC3B1E7DCB2D0E3ED3`

The 612 MB SD images stay out of git.

## Write rules

1. Disk 0 is the laptop NVMe boot drive. Never write it.
2. Disk 1 is the Realtek card reader. Write it only after Abe approves that specific write.
3. Confirm boot magic `eGON.BT0` at card offset 8192 before and after a write.
4. Prefer a p2 plus FAT boot-script update over rewriting the whole image. Commit the ext4 journal.
5. Read back hashes. Eject only after a successful verify.
6. Do not write SPI or MCU. Do not flash donor firmware.

## 0093 software defects and the 0094 offline fix

These 0093 defects are recorded. 0094 is prepared offline and is not deployed.

- Camera preview failed because the RAM image has no `basename` applet. 0094 uses `${n##*/}`.
- Already-loaded `insmod sun4i_tvd` was treated as fatal. 0094 treats that as success.
- CONTROLS summed knob events from 0 and clamped negatives, so a net counterclockwise turn left UI volume at 0. 0094 starts at UI 20, updates on each event, and stays muted.
- Predeployment now fails if a packaged executable, library, or applet is missing.

## GitHub

- `main` holds the earlier bring-up notes, SPI recovery, and the SPI backup already published there.
- `cursor/linux-diag-images-da59` holds the later diagnostic sources, logs, and handover documents.
- Publish documentation to `main` without merging untested diagnostic code.
- Do not force-push. Preserve the development branch and its history.
