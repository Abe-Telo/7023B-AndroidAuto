# 0095 combined physical test

Status: 0095 is installed and verified. The SD card was ejected from the PC reader after the live check. 0095 has not been booted on the radio. 0094 was an earlier offline build and was not installed.

Installed hashes:

- Initramfs `F602C18A2ECDF8A4202AA542CE144D193843FE501837BC585CA724322C6C2F6C`
- Boot script `73CDAB37FEC575E4C60DC4212E0DE6AC739349594B00AF79279BEF136C7236AE`
- Init `5D2251FC09A83DE2A90057F7DC15DB0D41647C17FD2219B08CAA689B38AB7F90`
- Installed p2 `1157C1028BAD61D6B6F98604BD7EB827285BF98ED4D7F7EA79805DD9256E9C01`
- p3 unchanged `D816128F8575232893F90C1376E64020DE41F4CCDCAD6B9EFA80AA662827F6C6`
- Kernel `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`
- 12 MHz DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`

## What this one boot covers

Keep the working graphical menu, RAM-first boot, 12 MHz SD configuration, result save, safe SD removal, and two-second touchscreen factory reboot.

Run CAMERA, CONTROLS, MCU/UART, and BLUETOOTH from the menu. Do not use RUN ALL for this combined test. RUN ALL skips the guided Bluetooth phone session and the camera SEEN / NOT SEEN question.

Do not open AUDIO to play sound. 0095 AUDIO does not play a tone or factory startup. Cabin audio is not newly tested. The 0093 cabin FAIL stands.

Do not transmit guessed MCU commands. MCU `0x83`/`0x84` stay unsent. Do not drive A5. Do not write SPI or MCU.

## Combined procedure

1. Insert the SD card in the radio and power the unit. Wait for the graphical menu `ZCD7106-20261225-0095`. Complete touch calibration if asked.
2. Open CAMERA. The reverse watch reads PE11 for 8 seconds. If it is safe, shift to reverse during that watch, then return to park. The preview then runs for 8 seconds on the factory TVD path, input 1. Mark SEEN if a live camera picture appears, NOT SEEN if it does not, REPEAT to run preview again, or SKIP. A preview failure is recorded as a diagnostic FAIL.
3. Open CONTROLS. Playback stays muted. UI volume starts at 20. Turn the volume knob clockwise, then counterclockwise. Press any front-panel keys that are present. Touch the screen only as needed to STOP the watch. Clockwise, counterclockwise, touch, and panel-key events are recorded separately. A3 KEY function stays unverified until its wiring is confirmed.
4. Open MCU/UART. Leave the radio idle. The listen-only compare captures UART0 and UART2 at 115200 and 460800, 10 seconds each. Transmit stays disabled. A capture failure is recorded as a diagnostic FAIL.
5. Open BLUETOOTH. From the phone, search for the car kit, connect, start media playback, pause, then disconnect, following the on-screen windows. UART listen is 20 seconds for search and connect, then 15 seconds for play, pause, and disconnect. Discovery transmit stays unsupported. Cabin sound is not newly tested. A capture failure is recorded as a diagnostic FAIL.
6. Open FINISH. Wait until the screen says SAFE TO REMOVE SD CARD. Remove the card. Then hold the screen for two seconds to reboot the factory radio.
7. Return the SD card to the PC reader. Do not write it.

## What this test can establish

- Whether the restored TVD preview shows a live picture.
- Whether PE11 changes during reverse.
- Whether clockwise and counterclockwise knob steps both appear, and whether any panel-key event appears.
- Whether UART0 or UART2 at 115200 or 460800 yields factory `55 AA` frames or lower framing errors.
- Whether the guided Bluetooth listen session captures UART traffic during phone search, connect, play, pause, and disconnect.
- Whether skipping the inherited PE4 pulse changes boot, LED, camera, UART, or menu behavior. That skip is not claimed as an audio or MCU fix.

## Safety

- Listen-only UART. No MCU, amplifier, or codec write commands.
- Do not repeat unsuccessful audio sequences.
- CONTROLS stays muted.
- No SPI or MCU firmware writes.
- Do not drive A5 or any unknown pin.
- Preserve existing diagnostic records and firmware backups.
