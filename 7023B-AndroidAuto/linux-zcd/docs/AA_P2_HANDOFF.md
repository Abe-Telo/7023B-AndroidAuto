# Wired Android Auto on the Highlander — independent offline branch

Based on PR 41 snapshot 49d5698, not the concurrent speaker repair. No card, USB, MCU or SPI device was used. No deployable image or release permit was produced. Cherry-pick the component work separately, retaining the current speaker fixes and UI tests. Do not replace the active checkout or deploy this test tree as a complete revision.

## Evidence

The factory USB phone path is not the evidence for Android Auto. LEHU is a separate Linux program. The saved p2 image from 0107R2, SHA-256 CEE18F74084C9E8C2B29FB0BBB502D2F2A9C7D9C329A71CAFFDFFA361D77A6D6, contains an OSTree deployment at:

    /ostree/deploy/buildroot/deploy/08efc416b4682689f0130b1aa0018bb49dca3b14c5c92bcfb6370cfc3b0eeb60.0

All 92 entries from the staged bundle match when mapped to usr/bin, usr/lib and usr/share/alsa. ARM LEHU 0.3.0 SHA-256 0d13232df2a4a6bbff69846f3f7377d7008444f8ba0e8a59685d46da1fa2eb6a. No second copy of LEHU is necessary if the prepared p2 preserves that deployment. Check the prepared p2 independently. The current UI's two component directories miss this path. Never start the old S48lehu service alongside the Highlander.

The saved 6.18.42 kernel has DRM_SUN4I, input evdev, USB MUSB dual role, timerfd and eventfd, modular VIDEO_SUNXI_CEDRUS and no CONFIG_NAMESPACES. The DTB sets MUSB host, video engine and display enabled. The module aliases match. Load v4l2-jpeg before sunxi-cedrus as camera startup does. No need to enter Camera first. These are software prerequisites only. event1 1c24800.rtp and invert_x 1 are from the saved return. The proposed config asks for 800x480 H.264 30 fps with software volume control and no radio date, reboot or poweroff commands.

## Offline validation

Run inside the isolated zcd7106-build:24.04 container with ARM binfmt, no network and no external devices. Mount the source, saved regular files and /host cross compiler read-only. Use absolute file paths. Do not supply devices.

    bash tools/projection/verify-combined.sh /o/zcd-0103.cpio.gz /r/p2-0107r2-return.ext4
    sh tools/projection/test-controller.sh

The combined test repacks a temporary copy of BFA53511DF790DF03B75756E316A9E46D4F86AA0E3F5D5528D6EBEEA587BA77C with the independent ARM UI, init and config. Size in this run was 5831635 bytes. Its temporary archive is discarded. It is not a replacement for a release build. The packaged ARM shell verified the manifest and executed LEHU version, config and decoder probes. A separate real LEHU startup inside the empty-device chroot exited with status 1 at missing /dev/dri, as intended. No successful projection is claimed. Controller fixtures test lifecycle only. No SD mount or physical H.264 render was tested.

## Integration before live approval

- Preserve the release hold. This branch ships no /etc/zcd-aa/allow-wired. The supervisor checks for it before doing anything with a device. Verify the final build against the newest prepared p2, including the manifest and file modes. The older zcd-aa-launch.sh remains an inactive compatibility script.
- Review privilege separation before a live launch. The old service used f1c. This RAM UI controller inherits its parent identity. Restrict the application to required devices and temporary settings. Confirm whether other LEHU network/update services need disabling. Keep the optional controller isolated from MCU ownership.
- The controller reserves dedicated mount paths, requests read-only ext4 noload and checks the known deployment. Test real mount, cleanup and reboot after failure, plus forced termination during mount and decoder probing. Never ignore a busy mount. The init fallback checks remaining SD dependencies.
- Verify front USB-A power/host conditions, real device enumeration, DRM master, H.264 decoder, memory including CMA, phone AOAP, touch calibration, Waze, frame pacing, and previous-source audio independently. A successful configuration check is not a phone session.
- Preserve the physical encoder and call/reverse priority. Test actual LEHU control of input devices and whether it consumes the same keys. Confirm video and camera resource handoff, process termination, no touch leakage, disconnect scripts, 60-second connect timeout, and return to Home. The UI suspends its own drawing while the process runs. No in-projection Home overlay yet. Linux speaker output and phone time remain separate issues.
