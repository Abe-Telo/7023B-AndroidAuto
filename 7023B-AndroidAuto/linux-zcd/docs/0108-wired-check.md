# 0108 wired Android Auto runtime check

Base 3e6048c. This is an integration patch, not a replacement card image.
0107R3 ui.log recorded checks at 83554, 106666 and 130318 ms, Back at 153504 ms. The gaps match a synchronous system call, not measured projection speed. The old helper could hash twice, attempted a check without reserving the session directory and returned failure even for the expected disabled state.

The UI now uses the session controller to run only p2-runtime.sh check in a lower-priority child with a private work directory and read-only noload p2 mount. No helper shell on Back or reverse. Check only once per minute after success. Progress, Back, Home, cancellation, calls, reverse and timeout remain polled. A separate live session clears its connection deadline on the LEHU connect marker. No live permit is staged. Preserve the manifest with LF endings. A Windows CRLF checkout failed isolated BusyBox verification while the actual archived manifest was correct.

Home > Android Auto > Check runtime requires no phone. Review the elapsed time, device and host count, AOA, available memory, DRM and touch presence. USB counts include adapters. Presence is not device ownership. Wait for completion on one run. On another run cancel during checking. Finish normally to save ui.log. The summary logs elapsed time, status, USB bus, DRM, touch and memory, no serials. The readiness check does not negotiate USB or load modules.

## Offline verification

- Saved return p2 SHA256 a84eb697a2f0b2f57a76e2b9723a961765ba3764aa9081b8968c53c177c6b5e4. In an isolated container run tools/projection/test-p2-runtime.sh with the saved ext4 image and candidate archive. LEHU 0.3.0 validated configuration for hardware H.264, 800x480 at 30 fps and inverted X. Isolated startup stops at missing /dev/dri. Corrupt and missing copies fail.
- Run tools/projection/test-controller.sh with the ARM compiler at /host. Host and ARM test session and check lifecycles, call, reverse, forced cleanup, stop and duplicate rejection.
- In tools/ui compile test_aa_responsive.c with zcd_draw.c -O2 -static -lm. Run under timeout in a disposable chroot with only the test executable and empty tmp. Host and ARM passed against a deliberately stalled child. No real mounts or USB. The three UI suites recorded 84/76/161 passes before final live timeout and log formatting adjustments. Rebuild the final package and rerun regression after integration.

## Before real projection

Resolve front-port USB power and host suitability. Check actual DRM ownership, touch event identity and exclusive input handoff, Cedrus decoding, memory under load, phone accessory negotiation, audio ownership and camera/call preemption on the radio. Presence of modules in the archive is insufficient. Keep release disabled pending verification. No evidence on Android Auto speed or Waze from these checks.
