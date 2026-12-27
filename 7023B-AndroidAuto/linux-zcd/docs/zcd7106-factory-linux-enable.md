# Factory versus Linux playback-enable checklist, 2026-12-27

This offline pass reconstructed the factory start path, scored the saved 0093 and 0096 logs, and decoded host `0x96`, `0x97`, and `0x9F` from this radio's factory code. No card write, MCU transmit, GPIO write, or gain change was made. Cabin sound remains FAIL. These are software records. They do not prove cabin unmute.

Reproduce with:

```
python3 tools/audio/audit_factory_linux_enable.py EXTRACTED SPI UART_ELF LOG0093 LOG0096
python3 tools/audio/test_factory_linux_enable.py
```

Pinned hashes: `app_root` `8b6774da…a34b`, `desktop.mod` `9f83faa2…a1ce`, `init` `f3aa9997…1536`, decoded `AuxDevice.drv` `4be5ea6f…04f3`, V7.33 `uart_com` code `95586afb…787e`, archive ELF `41130dfd…a79b`. SPI backup remains `0D7C0ED9…21498`. Saved 0093 `menu.log` `ea80e516…2a95`. Saved 0096 `audio-commands.log` `99410ed8…2fff` and `mcu-svc-rx.bin` `98f5e398…ed94`.

## Factory start path

1. `init` `0x4B0` calls the PE2 high helper at `0x6AC`.
2. `init` `0x4C4` requests `\drv\audio.drv`. The nearby string is `b:\AUDIO\CTRL`.
3. `init` `0x514` sends host `0x82` payload 0 through desktop slot `0x620`.
4. AuxDevice `MOpen` `0x4` and ioctl 1 both reach first-open `0xF20`. First-open writes source twice, speaker group, tone, volume, then tone again.
5. Desktop slot `0x5DC` / `0x8330` accepts `0x41`/`0x42`/`0x43`/`0x49`/`0x50`, calls AuxDevice ioctl 1, then looks up record 10 through `0xC7DC` and stores the source at record byte 2. That `mov r0,#0xa` is a record lookup. The older 0093 label “delay 10 ticks” is superseded.
6. Desktop slot `0x600` / `0x8408` uses ioctl 4, which writes the source through `0xA00`. Slot `0x604` uses ioctl 5 for volume.
7. `init` `0x2A50` sets the stored level, then requests enable only when that level is nonzero.
8. `app_root` start `0x94610` selects source `0x49`, then `0x94624` requests enable 1. A later start branch at `0x94814` can request mute 0.
9. Application event 0 sends host `0x99` at `0xC278`, then `0x82` at `0xC28C`, after a successful allocation.
10. `init` `0xA4C8` sends host `0x9F` near the second `application://app_root` string.

A wrapper return does not prove I2C delivery or an electrical effect. Cached enable does not prove cabin unmute.

## Remaining host bytes

| Byte | Factory userspace | V7.33 ioctl 2 | Meaning on this MCU |
|---|---|---|---|
| `0x96` | LINE IN start `0xF478` payload 0. Other `mov r0,#0x96` sites store GUI values. | Generic send unless a later special case is shown | UNKNOWN |
| `0x97` | LINE IN stop `0xF544` between two mute requests. Only app_root `mov r0,#0x97`. | Generic send unless a later special case is shown | UNKNOWN |
| `0x9F` | `init` `0xA4C8` through slot `0x620` | Compare `0x110`, branch `0x148`, helper `0x2A18` loads `UART_UPDATA!` | Driver update-start path. MCU behavior unverified |

AuxDevice speaker max-attenuation byte `0x9F` is an I2C command. It is a different use of the same numeric value. Host `0x96`/`0x97`/`0x9F` stay unsent. Update mode stays closed.

## Saved Linux boots

| Stage | Factory | 0093 | 0096 |
|---|---|---|---|
| PE2 high | `init` `0x4B0` | No PE2 record | Observe-only mux 7, data 0, registers not written |
| Codec analog | `audio.drv` / `AUDIO\CTRL` | `OM_DACA=0xCC068614` read back; after-factory `0xCCE6861E` | Same analog write; during-playback `0xCCE68614` |
| AuxDevice restore | First-open then source/volume ioctls | Menu ACKs: mute five bytes, then `0x49 0x49 0x80 0xC0 0xA0 0xE0 0x67 0x77 0x09 0x67 0x77` before each tone. Command log has `rc=0` and no ACK lines. Obsolete labels still say ioctl 9 and delay 10. | Protective mute ACKs `0x3F 0x9F 0xBF 0xDF 0xFF`. Restore ACKs at UI 20 with volume byte `0x13`. |
| PCM | Factory PLAY path | `tinyplay` `rc=0` twice. No `hw_ptr` record. | One RUNNING pointer 292, then player exited. PLAY READY classified FAILED. |
| MCU `0x82`/`0x84`/`0x99` | Startup and event 0 | Unsent | Unsent. RX has `0x12`/`0x13`/`0x14`/`0x19`/`0x33`/`0x34` only. |
| Hearing | Unrecorded here | Abe marked NOT HEARD. Cabin FAIL. | Abe marked NOT HEARD. Cabin FAIL. Later RUN ALL wrote UNKNOWN. |

0093 and 0096 applied reconstructed AuxDevice restore bytes and factory analog. Both stayed silent. Matching those two software stages was not sufficient. Missing factory MCU requests and undriven PE2 remain candidates. They are not proven causes. Electrical output was not measured.

## What this does not finish

Cabin FAIL stands. Do not repeat 0093 or 0096. Do not transmit `0x82`, `0x83`, `0x84`, `0x88`, `0x8B`, `0x96`, `0x97`, `0x98`, `0x99`, `0x9A`, or `0x9F`. Do not drive PE2 or A5. Do not raise gain. No new car test is authorized.
