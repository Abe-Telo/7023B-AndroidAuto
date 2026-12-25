# Proposed next hardware test

Status: 0094 prepared offline. Not deployed. The card still holds 0093.

Do not write the card until Abe approves this named test.

## 0093 results that this revision uses

0093 is another confirmed cabin sound failure. Factory startup ran. Abe marked NOT HEARD.

Other 0093 facts:

- CAMERA loaded TVD as `sun4i-tvd` on `/dev/video3`, then failed because `basename` is missing. REPEAT treated already-loaded `insmod` as fatal. No preview picture.
- CONTROLS recorded 109 knob steps. Linux receives physical rotary input. UI volume stayed 0 because the watch summed from 0 and clamped negatives. No front-panel key. MCU test was not started. FM, USB, SD, and RUN ALL stayed NOT TESTED.
- UART2 still has 0 `55 AA` frames and about 58 percent framing errors.
- After factory analog `OM_DACA=0xCC068614`, playback left `OM_DACA=0xCCE6861E`. HPVOL moved from 20 to 30. HPCOM_FC bits 23:22 and COMPTEN bit 21 also changed.

## What 0094 adds

Keep the working graphical interface, RAM-first boot, SD result save, safe removal, and touchscreen factory reboot.

1. CAMERA: node names use `${n##*/}`. Already-loaded TVD `insmod` is success. Independent PE11 reverse-trigger watch runs first and does not drive GPIO. Then live TVD preview. Ask SEEN / NOT SEEN / REPEAT / SKIP.
2. CONTROLS: displayed UI volume starts at 20. Each knob event logs direction and resulting volume in real time. Playback stays muted. Front-panel keys stay under investigation. A3 KEY function stays unverified until wiring is confirmed.
3. AUDIO: records the 0093 cabin FAIL. Does not repeat factory startup or tone tests. Reads codec registers, I2C, GPIO, and a short UART2 listen. MCU `0x83`/`0x84` stay unsent. A5 stays undriven.
4. MCU: listen-only UART2 at 115200 and 460800. Transmit stays disabled.
5. Predeployment checks the packaged RAM filesystem. Missing executables, libraries, and applets fail the check. The packaged camera selection path is executed against a fake TVD sysfs.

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

- Initramfs `7B88AEAF78FFD8DDD08219BA4BF9C711ADC8111E05E5D6DC5E85773DF5FED6C3`
- Boot script `DFF8CC4F82ED404B97D4B27978F165871CEE6A27E897E7CC3B1E7DCB2D0E3ED3`
