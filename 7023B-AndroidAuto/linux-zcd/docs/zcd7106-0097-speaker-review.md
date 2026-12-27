# Independent 0097 speaker and observer review, 2026-12-27

This offline pass independently checked Codex commits `89f9a51`, `ef8d998` and `26ba44d` against the original mute/enable working files, this radio's extracted firmware, the saved PC copy of installed 0097 p2, and the matching suniv codec source. No card write, MCU transmit, GPIO write or gain change was made. 0097 has not been physically tested. The last cabin result remains 0096 NOT HEARD.

## Installed image

Saved p2 `8BCA92DC48F4BBAB2D1DC18C102EC3D05A03A89F476D230F0975AB93912D889C` (536870912 bytes) contains kernel `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`, DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC` and initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B`. Flag `ZCD7106-20261226-0097`. Installed helper remains `4DF00E6328B4E7C36C796025038504359B5915529B51488B8994731627D311F5` with a 600 ms shell readiness budget.

## Kernel and device tree

The gzip member starts at kernel offset 27605. The decompressed Speaker widget callback is `0xC04DB1BC`, image offset `0x4D31BC`. That function calls `gpiod_set_value_cansleep`, then on power-up loads 700 and calls `msleep`. The only `MOV R0, #700` in the image is at `0x4D31E8`. Probe offset `0x4D4010` loads the string `allwinner,pa` and requests `GPIOD_OUT_LOW`.

Installed codec node `/soc/codec@1c23c00` routing is `Headphone HP`, `Headphone HPCOM`, `Speaker HP`, `MIC Mic`. The node has no `allwinner,pa`, `allwinner,pa-gpio` or `allwinner,pa-gpios` property. With no descriptor, `gpiod_set_value_cansleep` returns without driving a pin. The 700 ms sleep still runs.

Linux DAPM powers `HPCOM` and `HPCOM Protection`. That sets `OM_DACA` bits 21 through 23, mask `0x00E00000`, and accounts for factory method=1 `0xCC068614` versus Linux playback `0xCCE68614`. The 0084 second silent tone already held `0xCC068614`. Removing HPCOM alone is not shown to restore cabin sound.

Suniv `use_pmdown_time=1`. ASoC default `pmdown_time` is 5000 ms. DAPM start runs from PCM prepare. A later start inside that window can skip widget power-up. 0084 first-tone playback recorded `0xCCE68614`; the second tone, after another factory analog write, stayed `0xCC068614`. That is consistent with a warm path. It is not a measured 5000 ms interval.

The Lctech Pi device-tree comment that a PAM8301 is always on is a comment about that donor board. It is not evidence for this radio.

## Observer repairs

The unpatched helper timed out when a fixture stayed in SETUP until 700 ms. The same unpatched helper classified ACTIVE after the PCM owner changed from the player PID to 999999 during the first-running snapshot. The repaired helper uses a 1200 ms polling budget, polls immediately, and rejects that owner change. The native watcher remains `--watch-ms 2000`.

0096 used a 600 ms budget and still recorded SETUP samples, then RUNNING `hw_ptr=292`, then player exit. The 700 ms speaker event does not explain that 0096 readiness failure, and it does not establish lost frames.

## Offline candidate

The repaired offline package is separate from the installed image. Initramfs `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711` (5006073 bytes). Boot script `3C3670118E6B618056D715E327D1EA90C99D31A38DD65ED0611EFFF57A05A782` (19434 bytes). Boot command remains `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719`. Helper `1747BA0398046301631F7A9DAC3390D4BA7EADF387ACFFC0B747B9C904A1DE73`. PCM watcher and `tinyplay` are unchanged. Volume stays 20. `PREDEPLOY_0097_OK`. Do not write the card until Abe approves that write.
