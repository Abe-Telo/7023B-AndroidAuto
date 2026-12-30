# ZCD7106 0106 feature coverage

GREEN physically verified. YELLOW implemented and offline tested. ORANGE partial or needs hardware. RED unresolved. GRAY unsupported.

| Feature | State | Notes |
|---|---|---|
| Toyota splash then production home | YELLOW | Splash renderer reused. Radio has not booted 0106. |
| Home layout, clock, date, volume footer | YELLOW | Native 800x480 renderer. Fixture screenshots labeled. |
| Settings and Diagnostics entry | YELLOW | HOME → Settings → Diagnostics, RETURN TO HOME. |
| 0105R2 diagnostic fallback | YELLOW | Packaged as recovery with 0106 build identity and RETURN TO HOME. Last physical diagnostic return is 0105R2. |
| Speaker map 0x80/0xA0/0xC0/0xE0 | GREEN | 0104 verified. Shown on balance page. |
| Volume 0-39 and mute | YELLOW | Unmute restores speaker attenuation and master volume. Cabin result for 0106 is untested. |
| Bluetooth reconnect and metadata | GREEN | 0104 verified. UI reads MCU state and metadata files. Play, next and previous need fresh Bluetooth evidence or a one-shot confirm. |
| Incoming, answer, reject, hang-up, transfer | GREEN | 0104 verified commands. UI sends them only on the live radio path. Call screens follow ringing, active and idle. |
| Two-way call audio | GREEN | 0104 verified factory Bluetooth route. Answer opens that route and restores the previous source afterward. |
| Outgoing dialing | ORANGE | Not independently verified. UI marks Call unavailable. |
| Contacts and recents | GRAY | Unavailable until MCU 0x90/0x91 return data. |
| FM 106.7 baseline | GREEN | 0104 heard. |
| FM tune, seek, scan, presets | ORANGE | 0105 tuner packaged. Seek and scan adopt the tuner-reported frequency. 0105R2 did not run the FM seek or scan tests. |
| USB/SD detection | YELLOW | Detects block devices. Boot card is not opened as a library. |
| Linux cabin playback | RED | Still unresolved. UI does not block other sources. |
| AUX / AV In | ORANGE | Source pages identify availability. AV handler unverified. |
| Camera preview | GREEN | 0104 color camera. 0105R2 live preview saw 318 frames. Live preview loads TVD and discovers the camera node before the 0105R2 renderer. |
| PE11 reverse auto-switch | YELLOW | 0105R2 recorded PE11 low in Reverse and high again in Park. 0106 claims PE11 as a pulled-up input, shows the camera while it stays low, and restores mux and pull afterward. Not yet exercised on 0106. |
| Steering angle and headlights | RED | 0105R2 decoded no steering angle. Parking lines stayed fixed. Headlights were skipped. Illustration stays artwork only. |
| Knob rotation | YELLOW | 0104 verified. 0105R2 knob audio check passed with three knob changes. Persistent watcher; UI applies only changed values. Not yet exercised on 0106. |
| Knob push and panel buttons | RED | 0105R2 knob push stayed unavailable. MODE, NEXT and POWER stayed partial with an `adc_low` candidate and no MCU panel-key events. |
| Android Auto projection | RED | No completed AOAP session. Availability screen only. |
| MCU UART ownership | YELLOW | Service remains exclusive owner. Host tests send nothing. |
| Preference persistence | YELLOW | Atomic prefs file. Not yet exercised on the radio. |
| A5 / PE2 drive | GRAY | Not driven. Electrical mapping unproven. |

Latest physical return is 0105R2. The card was read at 10:10 PM ET on 2026-12-28 and was not written. See `zcd7106-0105r2-return.md`.
