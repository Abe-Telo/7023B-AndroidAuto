# ZCD7106 0107R1 offline package

| Item | Value |
|---|---|
| Build | `ZCD7106-20261229-0107R1` |
| Location | `f1c200s-linux-zcd/output/0107r1` |
| Initramfs `zcd-0103.cpio.gz` | `9818EAB7753EC617551CA7E147AFF2B93191D54A407FCA83ABA2E446A73D72EE` (5583490 bytes) |
| Boot script `f1c-boot-0103.scr` | `1C42C414A3BD0303DED94CCCDAAF6444E0DC4CBF08E7ED8D963E4BEAF2820E4F` (19295 bytes) |
| Boot command `f1c-boot-0103.cmd` | `43F4E31E19B17F5E80C7B77BB9491EE6B6A61BD8E6D323D515F59FFE6E78A4D6` (19223 bytes) |
| Packaged player `zcd-play` | `590ECF0DA9A42845E3308C67F48E7A179E60318622305D5550BE0759E368AC03` (18832 bytes) |
| Packaged UI `zcd-highlander` | `240D25AF8978CB810A56BA4471AD2CD4F40ED9A314EFAB9F87E2548415154252` (802336 bytes) |
| Packaged panel service `zcd-panel-svc` | `52DB24E7B0A3777E1E126DE7650B3905CE86A175010BA4315C3299D2576450AF` (674052 bytes) |
| Packaged init | `04C0B5D523F781CAFBF5F43E38182ABF1F52B8A89F3FF776477EA7A78A50264B8` (628996 bytes) |
| Packaged recover `zcd-gain-recover.sh` | `ABC131076C6F52D89B53B1FF796D11D1777E2849666EC50C98606E8A01430C09` |
| Packaged touch cal | `invert_x 1`, SHA-256 `0F9E249708C94D82D06DF13005BF7095DFB7624350A3662D2F357B88999746E0` |
| Preserved f30cd4e 0107R1 initramfs | `C684204EEFC408665FE633D6CDF889F1405A7766DB9A3EBAB513E1C338184EC1` (5581041 bytes) |
| Preserved intermediate 0107R1 initramfs | `4518D037FADE03536CA2A920403CDF61711E5FB01501260A34DE5E07EEFC460F` (5582399 bytes) |
| Preserved 0107 initramfs | `74A223D4549655409CAB337B58632BC7DCB44DA180695ADBD77AA78AA5A053A4` (5576868 bytes) |
| Preserved 0107 boot script | `9FCD03D315918E82F1E9058FECDFF28DF7CF4E88537E80F78E9E3B9867BB37CC` |
| Preserved 0106 initramfs | `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` |

The SD card was not accessed or written for this rebuild. Last recorded card boot magic remains `eGON.BT0`. SPI backups stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. No UART, I2C, SPI, MCU, amplifier, codec, AuxDevice, PE2 or A5 command was sent from this computer.

## Verdict

Codex `dfe6d37` is partially confirmed against this radio's SPI backup and extracted KEY_IC. The 32-entry profile-zero table, upper-index mappings, unclassified `0x1C` evidence, and stale ADC rejection are accepted. The claim that payload type 1 uses table `0xE0A03940` is not confirmed. Independent disassembly shows RX `0x10` and `0x11` payload types 0 and 1 both jump to the same `panel_key` lookup. This radio has `panel_key=0`, so both types use the 32-word table at `0xE0A03BC0`. Table `0xE0A03940` is `panel_key` profile 1 and is unused on this radio. Payload types stay separate in MCU `press_ms[type][index]` and in mapping.

Linux-generated speaker audio has never produced a recognizable sustained cabin tone. Historical hearing answers stay as evidence. Bluetooth music, FM, telephone, volume rotation and speaker settings remain the working production baseline and are not mandatory diagnostic questions.

## What this rebuild changes

KEY_IC profile-zero table `0xE0A03BC0` is decoded as 32 words: `223 22F 212 215 216 000 000 20C 20D 229 217 224 223 22B 000 000 000 22F 202 215 216 206 207 229 225 223 218 211 211 000 000 22A`. PREVIOUS indices `0x03` and `0x13` both map to host `0x215`. NEXT indices `0x04` and `0x14` both map to host `0x216`. Factory production candidates remain type 0 indices `0x03`, `0x04`, `0x07` and `0x08` only. Upper indices and payload type 1 stay unassigned until learned. Button Mapping states that upper factory indices `0x13` and `0x14` stay unconfirmed.

MCU `0x1C` is recorded as unclassified raw evidence and never feeds learning. ADC and touch timestamps must fall inside the observation window. Replay of saved 0105R2 logs found 24 stale ADC records in `c_mode`, `c_next` and `c_power`, and those records did not classify.

Learning remains available for NEXT and PREVIOUS short and hold, knob push and hold, and MODE/HOME/POWER. ADC and GPIO stay observe-and-log only. A matched Linux media key or decoded MCU event is required.

Production codec gain stays DAC mixer 20, raw DVOL 43, headphone 20. Raised digital and analog diagnostic gain are never combined. Leftover `audio.gain` is recovered independently by `zcd-gain-recover.sh`. FM mixed-tone restores elevated gain with `restore-gain-keep` and does not send `0x83` before the station and Linux-tone answers. Touch calibration stays `invert_x 1`. Missing UI falls back to diagnostic recovery.

## Hearing answers

HEARD then HEARD writes success. HEARD then SILENCE or CLICK ONLY does not. HEARD then SKIP stays unconfirmed. BACK, STOP and failed playback never create success. A previous success file is removed at the start of a new run. Conflicting answers are preserved as OBSERVED.

## Offline results

`INDEPENDENT_PLAY_CACHE_AUDIT_OK`. `GAIN_CACHE_REPLAY_OK`. `HPCOM_ROUTE_DIFF_OK`. `PANEL_TIMING_R1_OK`. `PANEL_TIMING_REPLAY_OK`. `UI_TESTS passed=84 failed=0`. `UI_0107_TESTS passed=76 failed=0`. `PANEL_UI_TESTS passed=35 failed=0`. `PANEL_TESTS_OK`. `VERIFY_0107_PANEL_OK`. `RETURN_UI_OK`. `RETURN_LAUNCH_OK`. `FEATURES_OK`. `FOCUSED_GAIN_OK`. `GAIN_RECOVER_OK`. `PACKAGED_LEARNING_OK`. `PACKAGE_TESTS passed=437 failed=0`. `PREDEPLOY_0103_OK`. `RUN_0103_OFFLINE_OK`. Unpacked 12991121 bytes, gzip 5583490 bytes, available RAM 26696 kB.

`test_focused_gain.sh` is a stubbed test of the real gain script. It ran on host `sh` and again under packaged ARM BusyBox 1.38.0 with `qemu-arm-static -L` pointing at the 0107R1 initramfs. Neither run is a live radio run.

## Install

Do not send Abe to the car until the card is verified ready. Do not repeat 0105R2 or the unchanged 0106 AUDIO test.
