# ZCD7106 0106 feature coverage

GREEN physically verified. YELLOW implemented and offline tested. ORANGE partial or needs hardware. RED unresolved. GRAY unsupported.

| Feature | State | Notes |
|---|---|---|
| Toyota splash then production home | YELLOW | Splash renderer reused. Radio has not booted 0106. |
| Home layout, clock, date, volume footer | YELLOW | Native 800x480 renderer. Fixture screenshots labeled. |
| Settings and Diagnostics entry | YELLOW | HOME → Settings → Diagnostics, RETURN TO HOME. |
| 0105R2 diagnostic fallback | YELLOW | Packaged as recovery with 0106 build identity and RETURN TO HOME. Last physical diagnostic return is 0104. |
| Speaker map 0x80/0xA0/0xC0/0xE0 | GREEN | 0104 verified. Shown on balance page. |
| Volume 0-39 and mute | YELLOW | Unmute restores speaker attenuation and master volume. Cabin result for 0106 is untested. |
| Bluetooth reconnect and metadata | GREEN | 0104 verified. UI reads MCU state and metadata files. Play, next and previous need fresh Bluetooth evidence or a one-shot confirm. |
| Incoming, answer, reject, hang-up, transfer | GREEN | 0104 verified commands. UI sends them only on the live radio path. Call screens follow ringing, active and idle. |
| Two-way call audio | GREEN | 0104 verified factory Bluetooth route. Answer opens that route and restores the previous source afterward. |
| Outgoing dialing | ORANGE | Not independently verified. UI marks Call unavailable. |
| Contacts and recents | GRAY | Unavailable until MCU 0x90/0x91 return data. |
| FM 106.7 baseline | GREEN | 0104 heard. |
| FM tune, seek, scan, presets | ORANGE | 0105 tuner packaged. Seek and scan adopt the tuner-reported frequency. 0105R2 parked-car test has not returned. |
| USB/SD detection | YELLOW | Detects block devices. Boot card is not opened as a library. |
| Linux cabin playback | RED | Still unresolved. UI does not block other sources. |
| AUX / AV In | ORANGE | Source pages identify availability. AV handler unverified. |
| Camera preview | GREEN | 0104 color camera. Live preview loads TVD and discovers the camera node before the 0105R2 renderer. |
| PE11 reverse auto-switch | RED | PE11 unverified. Observe only. |
| Steering angle and headlights | RED | No verified live source. Illustration stays artwork only. |
| Knob rotation | YELLOW | 0104 verified. Persistent watcher; UI applies only changed values. Not yet exercised on 0106. |
| Knob push and panel buttons | RED | Unresolved. |
| Android Auto projection | RED | No completed AOAP session. Availability screen only. |
| MCU UART ownership | YELLOW | Service remains exclusive owner. Host tests send nothing. |
| Preference persistence | YELLOW | Atomic prefs file. Not yet exercised on the radio. |
| A5 / PE2 drive | GRAY | Not driven. Electrical mapping unproven. |

Latest physical return remains 0104. 0105R2 was installed and ejected at 8:17 PM ET on 2026-12-28. No newer radio return was present when 0106 was integrated.
