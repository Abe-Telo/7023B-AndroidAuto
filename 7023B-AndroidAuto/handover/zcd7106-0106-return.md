# 0106 return

Read-only return after the first `ZCD7106-20261228-0106` boot. The card was read at 11:24 PM ET on 2026-12-28 and was not written. Disk 0 stayed the NVMe boot drive. Disk 1 stayed the Realtek reader, 127865454592 bytes, SCSI, not boot and not system.

Build `ZCD7106-20261228-0106`. Initramfs `0432ED033F0129A83DFBB9628A84ACF08DD98EA9F174218D697A52872751A95F` (5225051 bytes). p2 stayed `EC6F75241AE9940AE5459EDFACACD1B94ADC27EFD18875A03324348F2BA6A623`. FAT boot script stayed `154027CC4C5E9493C217B40CC67042BFBE6FB61FD87A5C1F71325F938A35D449` (19295 bytes). p3 changed from the install-time `9CD05E97E8B4F2B7B9167B1314183C149CAF3D7A48A7F533CC08E4610A3C5B35` to `A086C99F65087B59E6AB5AE6880F9E3EB71B1CBF5C0F8BEDCC5B6E7657DEEB77`. Boot magic `eGON.BT0`. SPI backups remain `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

## What the card recorded

The 0106 results directory exists and holds only `ram-init.log`:

```
STAGE p3 mounted for diagnostic results
STAGE results stay in RAM until SD save
```

That log has no splash line, no `menu exited` line and no `STAGE results synchronized before detach`. Production UI logs stay in RAM until a clean UI exit. This session did not copy `ui.log`, MCU, touch or knob logs onto p3. `messages`, `uart2-raw.bin`, `uart2-ts.log` and `board-probe.log` are unchanged from the 0105R2 return.

`/var/log/zcd-ui/prefs.conf` is new. Saved values are `volume=16`, `call_vol=15`, `mute=0`, `source=Bluetooth` and `freq=10670`. The UI defaults are volume 20 and source `FM Radio`. Prefs are written after a tap or knob change, so the production UI ran far enough to take input and save settings.

The returned initramfs still contains splash `875323B000BBDB39FA925A8A191C5D752EDE989632BCC3EDB1AEF375F8788C90`, `zcd-fb-menu` and `zcd-highlander`. p2 and the FAT boot files were not rewritten by the radio.

## What Abe saw

Videos `VID20261228231720` and `VID20261228231908` start after boot. The Highlander home screen is visible: `2007 HIGHLANDER`, clock `8:08 AM` then `8:10 AM`, date `TUE, JAN 7`, tiles Phone, Android Auto, Media and Settings, footer FM Radio and BT off then BT on. The Toyota splash is not in either clip.

The physical volume knob works. On-screen volume follows it, including 38, 30, 28, 39, then 16 down to 11. Abe said the volume works, Bluetooth on works, and later that sound does work. The Bluetooth page showed Connection Connected, Title Deep House Mafia, Artist Unavailable.

Touch is delayed and the hit targets do not match the drawn tiles. Home tiles often ignore taps. A later tap opened Media. Bluetooth Play, Next and Prev highlight. Next raised `Bluetooth status is stale. Confirm this command.` Confirm highlighted and did not dismiss the dialog. Home worked once from Media. Back lagged and did not leave immediately. AV In and AUX opened and showed Device Not detected. Reverse camera was not shown. Android Auto did not come up.

The saved clock and date do not match the 11:17 PM ET test time.

## What remains unconfirmed

MCU transmit evidence from this boot was not saved. Cabin sound is Abe's spoken report from the videos, not a saved hearing log. The missing splash line on the saved `ram-init.log` matches the clips, which start after boot and do not show the splash. Do not rewrite the card. Do not repeat 0105R2.
