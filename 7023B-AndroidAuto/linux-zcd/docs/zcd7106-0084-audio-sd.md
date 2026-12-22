# ZCD7106 0084 audio and SD activation

Recorded 2026-12-22 after Abe approved development and deployment of 0084.

## Why 0084 exists

0083 did not exercise the intended audio correction. The audio step observed analog registers and did not play tones.

0083 also did not select the 1 MHz device tree. The FAT file `suniv-f1c200s-lctech-pi.dtb` was replaced with the 1 MHz DTB. OSTree `uEnv.txt` loads:

```
fdt_file=/boot/ostree/buildroot-d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf/devicetree-6.18.42
```

That p2 file stayed the 400 kHz DTB `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`. Live `max-frequency` stayed 400000. Timed `/dev/mmcblk0p2` reads stayed about 47 KB/s.

## Factory analog init used by 0084

`audio.drv` analog init at `0x68c0` maps codec `0x01C23C00` and programs `+0x20`. `sys_config` `audio_para.method=1`.

When method is nonzero, factory firmware:

- clears HPCOM_FC bits 23:22, so HPCOM is floating
- clears COMPTEN bit 21
- unmutes left and right headphone
- ORs mixer mute fields to 6, which is Left/Right DAC plus FM
- enables HPPA
- sets HPVOL 59

Factory play at `0x6b80` then enables the DACs and ramps HPVOL. Factory music does not enable the mixers and does not switch headphone source to mixer.

0084 applies that analog state with HPVOL kept at 20, not 59:

- target `OM_DACA=0xCC068614`
- DACs on, mixers off, HP unmute, HP source DAC
- HPCOM floating, COMPTEN off
- mixer DAC+FM bits 6, HPPA on, HPVOL 20

0082 used `OM_DACA=0xCCE08014`: HPCOM direct, COMPTEN on, mixer bits 0, HPVOL 20.

0084 keeps the verified 0082 AuxDevice sequence: mute, UI 5 / `0x31`, UI 20 / `0x13`, source `0x49`. MCU `0x83`/`0x84` stay unsent. Volume is not raised.

The audio test plays the controlled tones, logs tinymix and codec registers during playback, and restores mute on completion, failure, or timeout.

## 400 kHz recovery

The working 400 kHz / 1-bit DTB is preserved off-card:

- `f1c200s-linux-zcd/output/dtb-check/card-0081.dtb`
- `f1c200s-linux-zcd/output/dtb-check/suniv-f1c200s-lctech-pi-400k-rollback.dtb`
- `f1c200s-linux-zcd/output/rollback-0084/`
- FAT `suniv-f1c200s-lctech-pi-400k-rollback.dtb`

Hash `E385CBD3E4417340BE0042D8D3FAB5F455D8B23791DD655B09728F211C3A4BCE`.

If 1 MHz fails to boot or the card is unreadable in the radio:

1. Put the card in the PC reader.
2. Confirm Disk 0 is the NVMe boot drive and Disk 1 is the Realtek reader.
3. Dump p2, `e2fsck -f`, loop-mount, replace `boot/ostree/buildroot-d1b987930cd77c8c65c27b6f210989ae1a66c23eb20f3f4c7e1e972c4a42f5cf/devicetree-6.18.42` with the 400 kHz rollback DTB, sync, umount, `e2fsck`, remount read-only, and confirm hash `E385CBD3…`.
4. Write p2 back to Disk 1 only after that hash check.
5. Do not replace only the FAT DTB. OSTree does not load the FAT DTB.

Do not advance to 4 MHz or 12 MHz until 1 MHz is verified on the radio.

## Radio boot, read 2026-12-22 4:00 PM ET

0084 executed. Live DTB `max-frequency=1000000`. That value is the configured limit. `mmc0 ios` was missing. Uncached `/dev/mmcblk0p2` reads were 119156 bytes/s, versus 47227 bytes/s on 0083. `DIAG DONE` at 141 s.

Factory analog init wrote `OM_DACA=0xCC068614`. First-tone playback left `0xCCE68614`. Second-tone playback held `0xCC068614`. AuxDevice ACKs and ALSA `rc=0`. Mute restored to `0xC0068600`. Cabin sound is unknown until Abe reports whether the tones were heard.

Do not rewrite the card until Abe approves another revision. Do not advance to 4 MHz automatically.
