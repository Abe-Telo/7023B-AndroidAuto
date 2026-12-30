# ZCD7106 0106 Highlander production interface

Build `ZCD7106-20261228-0106` is the first integrated production interface for the 2007 Toyota Highlander radio. It is a native 800x480 framebuffer application. It does not use Chromium, Electron, or a desktop environment.

The complete 0105R2 diagnostic remains packaged as the fallback. The SD card was not accessed for this offline build.

## Startup

1. RAM init draws the factory Toyota splash when the splash asset is present.
2. Init starts `/usr/diag/zcd-ui.sh` unless `/etc/zcd-ui-diag` exists or the UI binary is missing.
3. The launcher starts the MCU service once, then the Highlander UI.
4. If the UI exits with status 2, the 0105R2 diagnostic menu runs. A title tap returns to the production home when the UI is still present.
5. If the UI cannot start, the diagnostic menu runs as recovery.

The MCU service remains the exclusive UART2 owner at 460800. The production UI writes `mcu-tx.cmd`, `mcu-stage` and `mcu-consent` under the existing 0103 consent rules. Host and fixture modes never open UART, I2C, SPI or the SD card.

Selecting FM opens the tuner, applies the verified FM mixer and `plan-fm-factory` route, then MCU unmute `0x84` unless the user is muted. Selecting Bluetooth applies `plan-bt-factory` and the same unmute. Tune, seek and scan open the tuner first. Seek and scan adopt the frequency reported by `zcd-fm-tuner`. Unmute restores speaker attenuation with `plan-speakers` before master volume. Call pages apply `call_vol`. Bluetooth play, next and previous send immediately while MCU Bluetooth evidence is fresh, and otherwise require a one-shot confirm that writes `mcu-btconfirm`. Answering a call opens the verified Bluetooth telephone route and restores the previous source when the call ends. Live preview runs `zcd-camera-preview.sh`, which loads `sun4i_tvd` and discovers the TVD node. Home artwork is cached after the first load.

Diagnostics stops the production MCU service and input helpers, then starts its own UART owner. Returning from diagnostics stops that owner and restarts the production MCU service, touch stream and persistent knob watcher.

## Screens

Home follows the approved Highlander layout: vehicle artwork on the left, live clock and date, Phone, Android Auto, Media and Settings, and a persistent volume footer. Demo Call, fictional contacts and simulated station names are absent.

Other production pages: phone keypad, incoming and active call, media sources, Bluetooth player, FM radio, sound, equalizer, balance and fade, connections, display, clock, camera, vehicle, call settings, diagnostics, system, contacts, recents, and Android Auto availability.

## Hardware integration

Verified 0104 functions are wired through the existing helpers:

- AuxDevice volume and mute plans
- MCU telephone answer `0x87`, reject `0x86`, hang-up `0x85`, transfer `0x93`, keypad `0x8C`
- Bluetooth play/pause `0x88`, next `0x8A`, previous `0x8B`
- MCU clock, Bluetooth state, call state and metadata files
- FM tune, seek and scan through `zcd-fm-tuner` with the existing execute and consent gates
- Camera preview through the 0105R2 renderer
- PE11 reverse input: low in Reverse, high in Park, camera shown while reverse is held
- Volume knob rotation through the existing input watcher, clockwise increases

0105R2 returned from the parked-car test. PE11 was low in Reverse and high again in Park after it was claimed as a pulled-up input. The production UI claims that same input, shows the camera while PE11 stays low, and restores the saved mux and pull afterward. PE11 is never driven. Steering angle, knob push and panel buttons stay unverified. Linux cabin audio remains unresolved. Android Auto projection is not started. Tuner seek and scan were not run in the 0105R2 session.

Outgoing dialing is shown as unavailable. Contacts and recents stay unavailable until MCU `0x90`/`0x91` return data. PE2 and A5 are not driven.

## Preferences

User preferences are written atomically to `/var/log/zcd-ui/prefs.conf`. Factory SPI settings are not modified.

## Artwork

Highlander artwork and the Toyota splash stay local. Git does not store those images. A local 0106 build packages the verified splash and `highlander.zrgb` when those files are supplied. Decorative turn arrows are removed from the home artwork because steering is unverified.

## Recovery

`/etc/zcd-ui-diag` forces the diagnostic menu. Missing UI also falls back to diagnostics. 0105R2 artifacts in `output/0105r2` are preserved.
