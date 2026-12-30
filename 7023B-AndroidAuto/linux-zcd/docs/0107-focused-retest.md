# Focused retest after 0106

Owner clarification supersedes optimistic interpretations of earlier taps. No sustained Linux-generated tone has been heard. A click alone does not count. Headlight correlation and physical key bindings still need verification. Bluetooth music works. Pause is recalled with uncertainty and can be checked from the normal media page. Preserve the original records.

## Normal use

Use Bluetooth, FM, telephone, speaker settings and volume in the Highlander interface. No mandatory retesting. Settings → Diagnostics → Linux Audio opens just the gain check. The remaining-checks screen offers Linux tone, steering angle, optional remote, key-off, review and finish. Tap the title for Home. Recovery mode retains the earlier comprehensive diagnostics. This is a workflow change, not an image size reduction.

Use Settings → Controls → Button Mapping for NEXT, PREVIOUS, knob tap, knob hold and the single MODE/HOME/POWER button. Tap three times or hold and release three times for knob hold. A matched media key or decoded MCU event is required. An ADC or GPIO change alone is not an action. Inspect panel-samples.log for bounded observations during learning if nothing matches. Vehicle-specific ambiguous pins remain unbound. Use the headlight calibration from Settings, following the prompts through the final ON then OFF. No automatic lighting without calibration.

## Integration notes

Production UI exit 4 requests a single gain section through the same helper shutdown as exit 2. Integrate UI, launcher, menu, framebuffer, panel service and header together. The focused gain test removes Bluetooth setup, post-drain mute/volume prompts and channel retests. A sustained report offers one replay. A conflicting result is OBSERVED and cannot create a success file. No changes to gain tables. Normal path restores before asking. STOP/error cleanup and abrupt interruption still require integrated package review, including incoming call, reverse, service failure and process termination.

Offline checks include test_return.sh with production exit 2 and exit 4, diag/test_focused_gain.sh as a stubbed test of the real gain script, leftover-gain recovery stubs, ARM panel service host test, ARM framebuffer menu/hit checks and syntax checks. The focused gain script ran on host `sh` and again under packaged ARM BusyBox with qemu. Neither run is a live radio test. 0107R1 is the combined initramfs. The existing 0107 image has none of these changes.
