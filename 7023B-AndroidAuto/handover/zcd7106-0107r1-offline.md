# ZCD7106 0107R1 offline package

| Item | Value |
|---|---|
| Build | `ZCD7106-20261229-0107R1` |
| Location | `f1c200s-linux-zcd/output/0107r1` |
| Initramfs `zcd-0103.cpio.gz` | `C684204EEFC408665FE633D6CDF889F1405A7766DB9A3EBAB513E1C338184EC1` (5581041 bytes) |
| Boot script `f1c-boot-0103.scr` | `2C6D2D34CC8D5090E79B7627FA24304A3776D57667459AB24178636F36FED480` (19295 bytes) |
| Boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes) |
| Packaged player `zcd-play` | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes) |
| Packaged UI `zcd-highlander` | `47F9E81B8F674E1675CAE57AB6B9C5E85EB49768D1E9F5B04AA7DBA256543897` (802244 bytes) |
| Packaged panel service `zcd-panel-svc` | `62FBA567DD676BDFBD56AF57CA468F41019F5AB6135DB3D163E8511CAB2160B8` (674156 bytes) |
| Packaged init | `04C0B5D523F781CAFBF5F43E38182ABF1F52B8A89F3FF776477EA7A78A50264B8` (628996 bytes) |
| Packaged recover `zcd-gain-recover.sh` | `ABC131076C6F52D89B53B1FF796D11D1777E2849666EC50C98606E8A01430C09` |
| Packaged touch cal | `invert_x 1`, SHA-256 `0F9E249708C94D82D06DF13005BF7095DFB7624350A3662D2F357B88999746E0` |
| Preserved 0107 initramfs | `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes) |
| Preserved 0107 boot script | `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC` |
| Preserved 0106 initramfs | `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` |

The SD card was not accessed or written. Last recorded card boot magic remains `eGON.BT0`. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No UART, I2C, SPI, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer.

## Verdict

Accept Codex `f909b70` with repairs. Do not install `f909b70` as-is. 0107R1 integrates those repairs and the additional 0107R1 fixes. Linux-generated speaker audio has never produced a recognizable sustained cabin tone. Historical hearing answers stay as evidence. Bluetooth music, FM, telephone, volume rotation and speaker settings remain the working production baseline and are not mandatory diagnostic questions.

## What 0107R1 changes

Production codec gain stays DAC mixer 20, raw DVOL 43, headphone 20. Raised digital and analog diagnostic gain are never combined. Escalation stops after the first sustained tone report. Every diagnostic step restores DVOL 43 and HPVOL 20 before the hearing question. Live elevated-step registers are sampled while gain is still raised, then sampled again after restore.

FM mixed-tone restores elevated gain with `restore-gain-keep` and does not send `0x83` before asking whether the station was audible and whether a Linux beep was heard over it. Protective mute runs after those answers.

Leftover `audio.gain` is recovered independently by `zcd-gain-recover.sh` from ram-init, production helpers and diagnostic cleanup. Recovery never raises production gain. Failed readback keeps the leftover file and blocks production audio.

Button learning is observe-and-log only for ADC and GPIO. A matched Linux media key or decoded MCU event is required. Unsuccessful attempts are logged. Knob tap and knob hold stay separate. Three matching observations are required. Mappings persist to `/var/log/zcd-ui/panel.map`. A failed save keeps the candidate and asks for retry. Stale key/act and MCU down/up events older than 500 ms are rejected. No button assignment is invented.

Automatic day/night cannot enable from incomplete calibration. Highlander headlights illuminate only on a valid calibrated ON. Day and night brightness stay independent. High beam is not shown.

The focused remaining-checks menu is Linux Tone, Steering Angle, Optional Remote, Key Off, Review and Finish. Button Mapping and Headlight Calibration stay in Highlander Settings. Home returns without reboot. Recovery keeps the comprehensive diagnostics.

## Hearing answers

HEARD then HEARD writes success. HEARD then SILENCE or CLICK ONLY does not. HEARD then SKIP stays unconfirmed. BACK, STOP and failed playback never create success. A previous success file is removed at the start of a new run. Conflicting answers are preserved as OBSERVED.

## Offline results

`UI_TESTS passed=84 failed=0`. `UI_0107_TESTS passed=76 failed=0`. `PANEL_UI_TESTS passed=31 failed=0`. `PANEL_TESTS_OK`. `VERIFY_0107_PANEL_OK`. `RETURN_UI_OK`. `RETURN_LAUNCH_OK`. `FEATURES_OK`. `FOCUSED_GAIN_OK`. `GAIN_RECOVER_OK`. `PACKAGE_TESTS passed=426 failed=0`. `PREDEPLOY_0103_OK`. `RUN_0103_OFFLINE_OK`. Unpacked 12990525 bytes, gzip 5581041 bytes, available RAM 26696 kB.

`test_focused_gain.sh` is a stubbed host `sh` test of the real gain script. The same script also ran under packaged ARM BusyBox 1.38.0 with `qemu-arm-static -L` pointing at the 0107R1 initramfs. That ARM run is still a stubbed host-filesystem test. It is not a live radio run.

## Codex review before any SD install

Review leftover-gain recovery, FM mixed-tone mute timing, learning observe-and-log rules, focused menu routing, production gain, and the packaged 0107R1 hashes. Do not install until Abe approves that write. Do not send Abe to the car. Do not repeat 0105R2 or the unchanged 0106 AUDIO test.
