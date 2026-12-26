# 0095 return analysis

Read-only, 2026-12-25 after 4:04 PM ET. The card was not written.

- Return p2 `1157C1028BAD61D6B6F98604BD7EB827285BF98ED4D7F7EA79805DD9256E9C01` matches installed 0095.
- Return p3 `73051DB3FD608741C72AE43A6BD252EEFB371805C594AAE247488DE0CE53C36F` holds `ZCD7106-20261225-0095` plus the earlier records.
- FAT boot script `73CDAB37FEC575E4C60DC4212E0DE6AC739349594B00AF79279BEF136C7236AE`. Kernel and 12 MHz DTB unchanged.
- Calibration completed: `swap=0 invert_x=1 invert_y=0`. CONTINUE worked. Later taps started AUDIO, FM, BLUETOOTH, MCU, CONTROLS, CAMERA, USB, SD, and FINISH.
- AUDIO recorded the 0093 cabin FAIL. No factory startup. No tone. Cabin not newly tested. Hardware UNKNOWN. I2C `0x10` and `0x44` ACKed. PE_DAT=`0x00001000`.
- FM 106.7 path ran. Hardware PASS. Cabin UNKNOWN.
- BLUETOOTH listen completed all five windows. UART2 at 115200 still has 0 `55 AA`. UART0 silent. Hardware UNKNOWN. Cabin UNKNOWN.
- MCU first run was stopped, then repeated. UART2 at 460800 captured 429 bytes, 33 factory `55 AA` frames, all checksum OK, command `0x12`, 0 framing errors in that 10 second window. UART2 at 115200 still has 0 `55 AA`. UART0 silent. No bytes transmitted.
- CONTROLS: knob_cw=56 knob_ccw=55 touch=61 panel=0. UI volume start 20 end 29. Hardware PASS both knob directions. No panel key. A3 KEY unverified.
- CAMERA: PE11 stayed 0 for 8 seconds. Preview opened `/dev/video3` `sun4i-tvd` input 1, 720x576 stride 720, 52 then 53 frames, rc=0. REPEAT then STOP. No SEEN or NOT SEEN. camera.diag and camera.hw stayed NOT TESTED.
- USB saw OnePlus 12. SD integrity matched. FINISH `SD SAVE OK`.
- Live `PE_CFG0=0x37777755`. 0093 had recorded `PE_CFG0=0x37707755`.
