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

## Warm start follow-up on codex/aa108

Target under 5000 ms from an explicit launch or recognized phone attachment to the first usable projected frame for a previously authorized phone. No measured pass. A cold read of roughly 19 MB at the nominal 12 MHz one-bit ceiling exceeds 12 seconds. The saved radio partition contains the reviewed files. Never preload a second copy into scarce RAM.

One background attempt begins after five seconds on Home with no call, touch, reverse, camera or speaker test and at least 24000 kB MemAvailable. Retry eligibility every two seconds for about 90 seconds. Manual check remains available. A missing live release file (current package) selects the lower-priority check only and releases mounts after verification. A subsequent successful check may be cached for 60 seconds. No automatic phone negotiation. For a separately validated wired release, prepare pauses a child after integrity and configuration checks. A user request can be queued. Only the same child with its existing read-only mount can resume, after resource, permission and ownership checks. The worker rechecks permission, reverse, devices, touch and decoder. No reusable verified token. Cancellation, reverse, call and diagnostic exit tear down preparation. Linux may evict file cache under pressure. Do not assume the 24000 kB threshold or a five-second warm-up delay is optimal until measured on target.

Timing file /tmp/zcd-aa-times goes to /var/log/zcd-ui/aa-times.log through UI persistence. Shell uptime_s uses /proc/uptime. UI uptime_ms is monotonic. Track background_start, mounted, verified, linked, configured and check_passed or prepared. For future live sessions track start_requested, warm_start or cold_start, resumed, decoder_probe, exec and connected_marker. USB counts are polled on the AA page. They include adapters. LEHU session.rs calls on_connect at Phase::Identified before Phase::Live. Neither this marker nor the USB count proves usable projection. Measure the first visible, responsive frame with synchronized video or new presentation instrumentation before claiming the target. No personal device identifiers are required.

This 0108 tree now carries that work with the panel, Wi-Fi, SSH, gain-fault mute and display recovery changes. Offline initramfs `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5` (5807974 bytes). `/etc/zcd-aa/allow-wired` stays absent. Isolated ARM LEHU against the saved 0107R2 p2 copy paused after verification. Revoking a fixture permit before resume refused launch. Back cancelled the check in 41 ms. `Phase::Identified` and `/tmp/zcd-aa-connected` are not a first frame. No live permit or physical projection result.
