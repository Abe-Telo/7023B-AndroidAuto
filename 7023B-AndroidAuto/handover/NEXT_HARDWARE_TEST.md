# Proposed next hardware test

Status: 0095 prepared offline. Not deployed. The card still holds 0093. 0094 was an earlier offline build and was not installed.

Do not write the card until Abe approves this named test.

## 0093 results that this revision uses

0093 is another confirmed cabin sound failure. Factory startup ran. Abe marked NOT HEARD.

Other 0093 facts:

- CAMERA loaded TVD as `sun4i-tvd` on `/dev/video3`, then failed because `basename` is missing. REPEAT treated already-loaded `insmod` as fatal. No preview picture.
- CONTROLS recorded 109 knob steps. Linux receives physical rotary input. UI volume stayed 0 because the watch summed from 0 and clamped negatives. No front-panel key. MCU test was not started. FM, USB, SD, and RUN ALL stayed NOT TESTED.
- UART2 still has 0 `55 AA` frames and about 58 percent framing errors.
- After factory analog `OM_DACA=0xCC068614`, playback left `OM_DACA=0xCCE6861E`. HPVOL moved from 20 to 30. HPCOM_FC bits 23:22 and COMPTEN bit 21 also changed.

## What 0095 adds

Keep the working graphical interface, RAM-first boot, 12 MHz SD configuration, SD result save, safe removal, and touchscreen factory reboot.

1. BOOT: skip the inherited PE4 pulse. Factory `led_b` is PE4. Skip the inherited DRAM header rewrite. Do not treat either skip as an audio or MCU fix.
2. CAMERA: node names use `${n##*/}`. Already-loaded TVD `insmod` is success. `VIDIOC_S_INPUT` failure stops preview. Timeout uses elapsed time. Rendering uses the negotiated stride. Host tests run TVD discovery. Independent PE11 reverse-trigger watch runs first. Ask SEEN / NOT SEEN / REPEAT / SKIP.
3. CONTROLS: UI volume starts at 20. Clockwise and counterclockwise are tested separately. Touchscreen, knob, and panel-key events are reported separately. Playback stays muted. A3 KEY function stays unverified until wiring is confirmed.
4. AUDIO: records the 0093 cabin FAIL. Does not repeat factory startup or tone tests. Reads codec registers, I2C, GPIO, and a short UART2 listen. Distinguishes chip ACK from cabin sound. MCU `0x83`/`0x84` stay unsent. A5 stays undriven. Rear RCA outputs stay observe-only.
5. MCU: listen-only UART0 and UART2 at 115200 and 460800, with termios readback, monotonic timestamps, receive-error deltas, and factory checksum validation. Transmit stays disabled.
6. Predeployment checks the packaged RAM filesystem, including repeat camera selection, unsupported UART arguments, and packaged helper strings.

## What the next physical test will establish

- Whether skipping the inherited PE4 pulse changes boot, LED, camera, UART, or cabin behavior.
- Whether the restored TVD preview shows a live picture.
- Whether UART0 or UART2 at 115200 or 460800 yields factory `55 AA` frames or lower framing errors.
- Whether clockwise and counterclockwise knob steps both appear, and whether any panel-key event appears.
- Whether cabin sound remains FAIL with no new amplifier or MCU command.

Do not request another car visit for a minor software-only correction. This combined 0095 image is the next meaningful physical test, and only after Abe approves deployment.

## Safety

- Listen-only UART. No MCU, amplifier, or codec write commands on the AUDIO investigation screen.
- CONTROLS stays muted. It does not apply AuxDevice volume bytes.
- No SPI or MCU firmware writes.
- No donor firmware.
- Do not drive unknown pins.
- Hardware commands still need technical verification before any later transmit test.

## Approval needed

Abe must approve the build id, hashes, and card write before this image is installed.

Prepared hashes, not installed:

- Initramfs `F2E3DCBB41CDDE270776AB068AE283FC33DB33BA66FB03B3D6EDE0F444D4D98F`
- Boot script `3A4858ED7D2215980AEE97AD627A2323E88B2D5BA25FA3912CD2ABC1514C77B5`
- Init `5D2251FC09A83DE2A90057F7DC15DB0D41647C17FD2219B08CAA689B38AB7F90`
