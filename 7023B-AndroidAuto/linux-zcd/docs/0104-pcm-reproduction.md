# 0104 PCM write failure and offline repair

Vehicle: 2007 Toyota Highlander. Reviewed the extracted ZCD7106-20261228-0104 return. The installed initramfs starts A2F18A6D. No new package or car run. Preserve Cursor's return history and avoid repeating 0104.

## Evidence

All ten play logs ended FAIL with no drain request and no observed draining interval. Audio wait samples included 35 SETUP, four PREPARED and no RUNNING. The old drain error prints last_hw initialized to zero before checking the application position, so that field alone cannot prove a measured hardware position of zero.

| Repetitions | Attempts | Write calls per attempt | Reported accepted | Model rewinds |
|---|---:|---:|---:|---:|
| 1 | 5 | 94 | 96,000 | 93 |
| 3 | 1 | 282 | 288,000 | 281 |
| 6 | 1 | 564 | 576,000 | 563 |
| 8 | 3 | 752 | 768,000 | 751 |

Packaged libtinyalsa.so.2.0.0 SHA-256 66800621CBB39A71988551FAEC2A96C711C45FF04F7AB2405150595939BF188C matches the saved build target. Matching linux-custom .config has CONFIG_ARM=y. sound/core/pcm_native.c disables PCM status and control mmap on this architecture. TinyALSA src/pcm.c pcm_hw_mmap_status therefore allocates a separate sync_ptr. Each pcm_writei calls pcm_generic_transfer, which calls pcm_state and pcm_sync_ptr(pcm, 0). Without SNDRV_PCM_SYNC_PTR_APPL, the kernel applies the supplied application pointer instead of returning its current pointer. The write ioctl advances the kernel pointer but leaves the separate TinyALSA copy stale.

The host replay compiles the matching TinyALSA pcm.c and supplies simulated kernel operations, including mmap failure and the SYNC_PTR direction. Each old write after the first reset the application pointer to zero. The final 768-frame chunk left appl_ptr=768, below the 4096 start threshold. These pointer counts are simulated. The car did not independently record every ioctl. This also explains why a single large 0103R2 write could start and a later repeat could fail.

## Repair and verification

Keep hardware PCM open/negotiation/close via TinyALSA. Prepare once, use the same ALSA WRITEI_FRAMES operation directly on its hardware descriptor, check state and application pointer at the start threshold, keep strict status/drain verification and never silently restart. The player logs the actual mismatched pointers. This is specific to the radio's hardware PCM, not a general plugin transport.

From linux-zcd/tools/diag with the matching TinyALSA 2.0.0 source:

    make test-arm-sync TINYALSA_SRC=/build/tinyalsa-2.0.0
    make test-drain TINYALSA_INC=/build/tinyalsa-2.0.0/include
    make zcd-play
    python3 -B test_zcd_play.py

Both write paths exercised all four lengths. The repaired target helper started once and drained at the requested total for each. Tests cover short write and EINTR, EPIPE, negative transfer result, zero progress, oversized result and stale threshold pointer. Sanitized replay, 14 drain fixtures, 11 player tests and ARM cross-compile passed. A separate BusyBox session reproduced and corrected BACK advancing from MCU into Bluetooth. The corrected path still checkpoints before returning to the menu.

## Integration

Use 402da3b and c707423 on top of the earlier mixer corrections ba0d7c0 and analysis 2f84cd6. Check existing work before applying overlapping changes. The return contains three FM mix restores reading 0x3F048414 (FM only). Do not infer a successful mixer experiment. Check the next package for a real threshold transition, advancing hardware pointer, clean drain, correct mixer selection and an explicit listening result. Do not increase gain as part of the player fix. The separate 0103R2 direct-DAC silence remains unresolved.

The speaker mapping file confirms 80/A0/C0/E0 as front left/front right/rear left/rear right. p_audio passed. p_frombt was skipped during questions after both voice answers and music pause/resume were yes, and the route log reports volume 16 restored. Treat those as individual observations. The full scenario did not receive a final PASS. The color feed contained fixed lines, PE11 mux 7 made the reverse pin observation inconclusive, and 906 frames in 224.306 s is about 4.04 fps. No personal captures included.
