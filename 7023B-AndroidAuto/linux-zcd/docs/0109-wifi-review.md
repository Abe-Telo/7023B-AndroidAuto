# 0109 Wi-Fi staging review

## Evidence

0108 saved UI log shows three T3U presence intervals with driver=0 and netdev=0. Owner saw the generic staging failure. The 0108 worker only calls modules() after stage() succeeds. First Wi-Fi page entry at 74.779 s followed the first AA check pass at 73.728 s. Later manual AA check began at 291.744 s. No stage timestamp or /tmp free-space sample was retained. Neither concurrent AA activity nor a full tmpfs is established for the vehicle.

The returned 1,303,843-byte archive matches the original. With the packaged 0108 ARM tools, substituted mount boundaries and an isolated 4 MiB /tmp, 705 occupied 4096-byte pages left 319 pages and the old copy succeeded. At 706 pages (2824 KiB occupied) the copy failed with ENOSPC. Direct verified staging succeeded under that pressure in a fresh root with no prior extracted modules. MemAvailable cannot measure a per-mount limit. The old worker also succeeds in an unconstrained ARM926 replay. Do not equate a reproduced failure mode with the unknown radio cause.

## Integration

Cursor bc0ac61 removes the copy and pins both archive and firmware. Its release_p2 failure was ignored. A simulated unmount failure left mounted=1 with stage returning 0 and ready present. It also reused paths without reserving them against AA teardown, retried even with Wi-Fi off and finally fell back to ro without noload. This review keeps the direct load, uses a private ro,noload mount, reports fixed mount error classes, checks both pipeline exits, defers on AA busy without sleeping in the request handler and retries release before new work. The AA and Wi-Fi markers are scheduling hints, not an atomic lock. A leftover `/tmp/zcd-aa-busy` file is ignored unless `/tmp/zcd-aa-session` still exists. A leftover `/tmp/zcd-net/staging` file is ignored unless the Wi-Fi worker PID is still alive.

The intermediate 0109 initramfs 193c4a820a2a0d4259ad0f759bd222279756a8f93019c19921d1244318272bf8 contained worker 08d729a5914b064e0644b6538f6f7109ac9cf87e038bb9630e6c267353face0a. It still copied to /tmp and staged after 60 s of continuous AA busy. It was an in-progress build. Recheck the final extracted worker.

Run in an isolated networkless Docker container with ARM binfmt. Pass the built initramfs, kit and the worker extracted from that exact image to bash tools/wifi/test-stage-ownership.sh. The third argument defaults to source for development. Require WIFI_STAGE_OWNERSHIP_OK. The mount functions are substituted. Also run the existing full integration tests including the real loop-image mount suite before deployment. Preserve the AA marker on that branch. This review did not change AA, build the final image or test hardware.
