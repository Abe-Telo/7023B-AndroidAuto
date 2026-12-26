# Audio architecture

Checked 2026-12-25 after Abe's 4:09 PM ET 0095 observations. Cabin sound FAIL stands. Factory AuxDevice startup ran on 0093 and Abe marked NOT HEARD. 0095 played no sound and displayed MUTE. 0096 is prepared offline with unmuted playback at volume 20, live volume and mute, and MCU listen at UART2 460800. MCU `0x83`/`0x84` stay unsent. A5 was not driven. Do not repeat the identical 0093 or 0095 audio tests.

## Signal path recovered so far

```
media / UI PCM
  -> factory cedar / b:\AUDIO\PLAY
  -> audio.drv codec interface 1
  -> SoC internal DAC, analog headphone/line outs
  -> external audio processor at TWI0 7-bit 0x44
  -> unread cabin amplifier
  -> speakers on harness B1-B8
```

FM analog enters through `fm.drv` on TWI0 slave `0x10`, then the codec analog mixer. Bluetooth audio uses AuxDevice source `0x50` after CAR-KIT play.

IIS on PD7–PD11 is named in `iis_para` and is not the live factory playback path. Those pins are LCD data while the panel is on.

## SoC analog output

- FACTORY-CODE: `init` loads `audio.drv`, opens `b:\AUDIO\CTRL`, default interface 1.
- FACTORY-CODE: `audio.drv` `paNotMuteBit` is the SoC codec PA, not a cabin amplifier GPIO.
- PHYSICALLY VERIFIED on 0093: factory analog `OM_DACA=0xCC068614` read back. After playback `DAC_DPC=0x80021000` and `OM_DACA=0xCCE6861E`. After mute `OM_DACA=0xC0E68600`. `tinyplay` returned `rc=0` twice.
- Linux suniv `OM_DACA` map: HPVOL bits 5:0, HPPAEN bit 15, COMPTEN bit 21, HPCOM_FC bits 23:22, L/R HP PA mute bits 26/27, DAC enables bits 30/31.
- FACTORY-CODE / Linux map: factory `0xCC068614` has HPVOL 20, HPCOM_FC 0, COMPTEN 0. Playback `0xCCE6861E` has HPVOL 30, HPCOM_FC 3, COMPTEN 1, LINEIN mixer bit also set. Mute `0xC0E68600` clears HPVOL and the HP PA unmute bits.
- PHYSICALLY VERIFIED: cabin stayed silent. The analog headphone-path change is not a cabin result.

A successful codec register write is not a cabin result.

## External audio processor at 0x44

- FACTORY-CODE: `AuxDevice.drv` opens `b:\BUS\TWI0`. Live write helper uses 7-bit slave `0x44`, write address byte `0x88`, one command byte per transaction.
- FACTORY-CODE first-open order: `src src 0x80 0xC0 0xA0 0xE0 0x67 0x77 vol 0x67 0x77`.
- FACTORY-CODE mute: `0x3F 0x9F 0xBF 0xDF 0xFF`.
- FACTORY-CODE sources: AUX `0x41`, FM `0x42`, music `0x49`, Bluetooth region `0x50`. Source `0x43` is accepted by the desktop setter.
- FACTORY-CODE volume: UI clamp `0x27`. UI 30 maps to chip byte `0x09`.
- PHYSICALLY VERIFIED: 0082, 0092, and 0093 I2C writes ACKed.
- EXTERNAL-BOARD: related ZCD7106 listings name TM2313. TM2313 datasheet address is 7-bit `0x44` and the command map matches PT2313/TDA7313.
- UNRESOLVED: chip mark on this board.

Linux 0093 applied the recovered factory startup. The cabin stayed silent. AuxDevice routing is required and has not been shown to be sufficient.

## Amplifier enable, standby, and mute

- FACTORY-CODE: `sys_config` `mute_para` count is 0. No `antenna`, `amplifier`, `amp_en`, `pa_ctrl`, or `pa_gpio` string was found.
- EXTERNAL-BOARD: related boards name YD7388 or TDA7388. TDA7388 needs the standby pin and the mute pin above 3.5 V to play, and below 1.5 V to mute or shut down.
- HYPOTHESIS: the unread cabin amplifier is held in mute or standby on Linux boots.
- UNRESOLVED: which net drives those amplifier pins on this board.

Do not assume the MCU or harness A5 is responsible without evidence.

- FACTORY-CODE: PE4 is `led_b`, not an amplifier enable. The inherited 0093 boot pulse on PE4 is an unsupported Lctech ESP32 assumption. It is not a proven cause of the cabin FAIL.
- Rear RCA labels A-OUT-L and A-OUT-R are observe-only. No RCA GPIO write is authorized.
- I2C ACK from slave `0x44` is chip communication. It is not cabin sound.

## MCU commands 0x83 and 0x84

- FACTORY-CODE: desktop helper `0xD8FC` stores a Boolean audio request at state+8. Request 0, selected stored volume 0, or an active inhibit flag selects host `0x83` payload 0. Otherwise request 1 selects host `0x84` payload 0. The cache is written before those checks. The send result is discarded. Cached enable does not prove physical unmute. Send helper `0xD00C` opens `b:\USER\UART_COM`, ioctl 2, `r2` command, `r3` payload.
- Computed frames, not sent: `55 AA 01 83 00 7C` and `55 AA 01 84 00 7B`.
- FACTORY-CODE: `0x83` is mute or zero volume. `0x84` is unmute or nonzero volume.
- UNRESOLVED: cabin behavior. These frames stay unsent until Abe approves the documented test.
- Proposed later test, not approved: listen on UART2 460800, send one `0x84`, watch MCU frames and cabin, then send `0x83`. Recovery is power-off and factory reboot. Do not enter firmware-update mode.

## Harness A5

- PHYSICALLY VERIFIED label text: `Power Antenna/amplifier Turn On`.
- FACTORY-CODE and Linux 0093 are not known to drive A5.
- MCU firmware is unread, so MCU drive of A5 stays UNKNOWN.
- Do not drive A5 or any unknown pin.

## What 0093 already tested

0093 AUDIO ran recovered factory startup at UI volume 30. AuxDevice ACKs succeeded. Abe marked FACTORY STARTUP NOT HEARD. That result stands. Do not rerun 0093. Do not raise volume. Do not send guessed amplifier bytes.

## Next audio work

1. Keep offline decode of mute, standby, amplifier enable, A5, MCU initialization, and external audio routing.
2. Recover who drives TDA7388-class STBY/MUTE if that chip class is later confirmed.
3. 0096 AUDIO is unmuted playback at volume 20 with live volume and mute. That is a new MCU-listen and routing path, not a repeat of 0093 or 0095.
4. Keep MCU `0x83`/`0x84` unsent until Abe approves the documented test.
5. Do not write 0096 until Abe reviews the recovered commands and proposed tests and approves that write.

## 2026-12-25 independent 0096 review

302fdc8 checks protective mute, analog register readback, mixer and AuxDevice failures. The menu waits for the one-second player and attempts protective shutdown before asking for a cabin result. Failed playback leaves cabin UNKNOWN. Volume zero silences output. Only Linux KEY_MUTE is eligible for a panel toggle. Knob push remains unidentified. No new MCU commands or longer tone.

## 2026-12-26 repaired 0096 integration

Touch MUTE and UNMUTE now apply immediately. Player timeout uses a 10-second wall clock. Cabin sound remains FAIL from 0093 and 0095. Repaired 0096 has not been booted. MCU `0x83`/`0x84` stay unsent. A5 stays undriven.

## 2026-12-26 offline audio and MCU findings

Factory interface 1 clears digital attenuation at audio.drv 0x6D20. PLAY ioctl 0x19 selects an ordinary volume path distinct from the 0x3C digital control. AuxDevice ioctl 5 sets volume. Ioctl 9 modifies source, correcting older log labels. Linux applies UI volume to both codec stages and AuxDevice. Nominal DAC plus HP loss is 71.28 dB for 0093 after playback and 92.88 dB during 0084 second playback and predicted for 0096. WAV peak −18.27 dBFS. These are model estimates. 0074 had 5 dB codec loss but a different path and was silent. No gain increase or MCU test follows from this result.

## 2026-12-26 independent Codex 1c5a36f review

Codex commit `1c5a36f` was reviewed against extracted factory firmware, the Linux suniv codec driver, diagnostic scripts, and saved hardware logs. Factory digital DAC, analog headphone, and AuxDevice volume are separate stages. Desktop slot `0x604` uses AuxDevice ioctl 5 for volume. Ioctl 9 modifies source. Desktop `0xD8FC` stores a Boolean audio request, then selects `0x83` or `0x84`. Cached enable does not prove physical unmute. 0096 now holds DAC Playback Volume at 20, lets headphone and AuxDevice follow the UI volume, records codec and mixer snapshots, and leaves MCU transmit gated. Hardware gain values were not raised. Steady-state factory DAC and headphone settings remain unresolved. Cabin audio remains FAIL. The card was not written.

Repaired offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write.

## 2026-12-26 independent Codex 47c3244 PE2 review

Codex commit `47c3244` was reviewed against the extracted factory firmware and the saved 0093 and 0095 logs. Factory init drives PE2 high at startup and low at shutdown. `app_root` drives PE2 low on standby and high on conditional restore. Host requests `0x82`, `0x98`, `0x99` and `0x9A` sit beside those transitions and stay separate from mute `0x83`/`0x84`. Source `0x43` skips the restore request and the high transition. Saved `PE_CFG0` values give PE2 mux 7. No evidence identifies PE2 as amplifier enable, board power, display control, or harness A5. Those roles remain hypotheses. 0096 now logs `PE_CFG0`, `PE_PULL0` and `PE_DAT` before and during audio tests without writing those registers. PE2 stays undriven. MCU commands stay unsent. The card was not written.

Prepared offline 0096 hashes: initramfs `8653B787EB4921BBA141D8D83C33117444B470FB52687333C8A5EF8E3F254EA6` (4664106 bytes), boot script `251336E78AAAFC493021C26096710AD2DF8388556D8D226535F721276B5F4B4B` (19434 bytes). Boot command `DA4800D4C6EAF57DAC5D58EBD3F6BFA04B9655488CEA65141B9C76D751897F2E` is unchanged. `PREDEPLOY_0096_OK`. Do not write the card until Abe approves that write. See `linux-zcd/docs/FACTORY_PE2.md`.
