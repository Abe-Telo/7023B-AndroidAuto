# 0107R1 return and offline repairs

Abe reports the phone and reverse camera worked. Camera left a strip of Home visible. The Highlander graphic was absent, a cursor-like mark blinked, knob operation was unreliable, and missed taps prevented diagnostics, saving and a Linux tone assessment. Headlight detection was previously confirmed by the owner in diagnostics. Automatic Home indication on this boot was unobservable. Keep Linux audio untested for this boot.

The saved p2 SHA-256 was BC115C8D8D4AB12CB5F0F6C661F44DBE3DD84FC02E602063DFA6F650AE434293. The last checkpoint did not identify the specific page. Saved AUX selection does not establish what sounded. Three startup sequences do not establish why the sessions ended.

## Local repairs on codex/r1-return based on 63506a5

- 85e6ca4 and 1be54fb repair FM retry, display state, bounded checkpoints and touch queue synchronization.
- 6c90b7e fixes the diagnostic producer writing tap.q while the reader waited at tap. Rebuild both the touch helper and shell. Production retains a queue, diagnostics use an atomic three-field latest event. Run python3 tools/diag/test_return_touch.py PATH_TO_ARM_ZCD_FB_MENU in a disposable Linux environment with the supplied touch calibration. All 172 simulated menu and layout targets passed. The test compiles the corrected producer with a FIFO input and uses the real shell reader.
- 532aaa2 uses the factory debounced light classifier directly in Auto. Manual modes override. The eight-stage check is optional. Headlights update on the car. Automatic reverse requests 800x480 and maintains volume without a footer. The steering diagnostic retains its controls. The Linux text cursor is hidden on tty0. The image now loads by default and streams by row. The missing image and blinking mark could not be reproduced on a real framebuffer.
- Short factory profile-zero track events use verified host actions when received. Learned mappings take precedence. Knob rotation is independent of learning. A physical knob push or power code still needs an input event. ADC and GPIO do not trigger guessed actions. SEL rotation applies tone and speaker changes. Call volume is synchronized on entry.

## Verification limits

The original ARM UI and panel service passed 84 + 76 + 35 checks and packaged learning with simulated inputs. Updated UI suites, return launcher, feature and knob regressions passed. The 35-page center check covered 304 touch targets. This checks hit routing, not all downstream hardware. Rebuilt ARM Home matched the original image region with saved preferences, and a separate host test denied malloc requests above 300000 bytes. The ARM camera renderer self-test passed. No full replacement boot package built or installed. Rebuild the UI, camera and touch binaries together, include their updated scripts, rerun package checks, and verify on hardware before claiming live fixes. No SD, SPI or UART hardware access.
