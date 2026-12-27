# 0098 independent boot-logo audio review

Independent review of Codex `238bbc3` and `ce59923` against the immutable SPI backup. Baseline GitHub main `6802a30`. No SD write during this review, no UART transmit, no GPIO write and no gain change.

## Verdicts

`238bbc3` is accepted. GitHub main had kept the independent lifecycle audit and the original six amplifier tests, and had omitted Codex `audit_amp_lifecycle.py`, `audit_restore_copy.py` and four later regression tests. Those files are restored beside the independent implementations.

`ce59923` is accepted with limits. Factory `app_config.bin` sits at SPI `0x27800`, size `0xD44`, SHA-256 `7A1224D053CF23915E1F450A25394371748618079E3FC2DC7ED4C6DB5039891D`. `logo_para` / `logo_type` decodes to the word at SPI `0x283CC`, which is zero. If that configuration is loaded, `app_root` `0x945E8` and `0x947F0` skip the logo ON request at `0x94624` and the logo OFF request at `0x94814`. A failed configuration read stores zero at the same selector. Other `0x628` callers remain, including later FM, media and video-in paths. This does not prove that factory firmware sends MCU `0x84` during startup-logo playback on this radio.

## Remaining amplifier question

The previously verified factory sequence stays: PE2 high, audio driver initialization, MCU `0x82`, MCU `0x83` during resource initialization, main application launch, then later FM or media selection that can request MCU `0x84`. PE2 and MCU unmute may be separate amplifier prerequisites. Neither electrical relationship is proven. 0098 stays listen-only. Cabin sound remains FAIL until Abe hears it.
