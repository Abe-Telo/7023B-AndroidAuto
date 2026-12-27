# ZCD7106 0097 offline diagnostic

Prepared offline 2026-12-26 after the independent review of Codex `b45e7c7`, `14a3aec` and `8ae13fd`. 0096 remains the installed diagnostic and the historical hearing baseline. 0097 is not installed. The card was not accessed in this session.

## 0096 physical classification

- Interactive AUDIO ran. Abe selected NOT HEARD. Cabin sound FAIL stands.
- PCM reached RUNNING once, hardware pointer 292, while the player was alive.
- The later register snapshot saw a closed stream.
- After close: `DAC_DPC=0x8002B000`, `OM_DACA=0xCCE68614`, digital field 43, headphone field 20.
- `tinyplay` exited 0. That exit does not prove the 48000-frame WAV reached the DAC.
- RUN ALL later replaced the saved audio summary with UNKNOWN. The hearing mark remains in `menu.log`.
- Final historical classification: AUDIO diagnostic software completed. PCM reached RUNNING. Active register interval missed. Cabin sound FAIL. Abe explicitly selected NOT HEARD.

## Factory gain evidence

These are saved settings and factory software behavior. They are not live factory register measurements.

- Both SPI volumes at `0x7E0000` and `0x7F0000` contain live `SETTING.BIN`, 18712 bytes, header `REG1`, cluster chain 3 through 39.
- The type string says FAT16. The 119-cluster volume and the matching allocation chains use FAT12 encoding. Both FAT copies agree.
- After the four-byte header, record zero `+0x0C` is PLAY volume 57 in both copies. The secondary record `+0x2498` `+0x0C` is 60. Record 10 `+0x2470` starts with 18, 23 and `0x43`.
- Extra `REG1` signatures exist outside the live directory file. They are not a second active settings file.
- `app_root` `0x5898` calls the stored PLAY restore only when its compared value equals 1. Desktop slot `0x144` refuses the write while its enable byte is zero. Whether ordinary factory playback applied 57 is still unresolved.
- Record 10 byte 18 is later passed to the AuxDevice volume slot. Bytes 23 and `0x43` were not consumed in the examined startup window. Stored source `0x43` is not proven to be the ordinary playback source.
- The initialized audio driver limits are 30 and 59. A bounded ARM replay of inputs 0 through 60 matched HPVOL 0 for request 0 and `2 * min(request, 30) - 1` otherwise. PLAY 15 maps to 29. PLAY 57 and 60 map to 59.
- Forcing the custom-table flag in memory, with the table still zero, mapped request 15 to HPVOL 0. Init clears that flag. No verified runtime caller installed a custom table or changed the limits.
- Nominal models, not electrical measurements: stored mapped target about -4 dB if digital attenuation stays 0; initial cache 15 about -34 dB; recorded 0096 fields -92.88 dB. The WAV peak is -18.27 dBFS. Excessive attenuation is a strong candidate and not a proven sole cause. 0074 was silent on a different path with less codec attenuation.

## 0097 changes

- First RUNNING capture records the three already verified codec registers even if the follow-up pointer window is missed.
- `zcd-pcm-snap` watches PCM status and those same registers. It writes no hardware state.
- Playback logs state that player exit 0 does not prove the full WAV reached the DAC.
- RUN ALL skip keeps an existing PASS or FAIL hearing result. A later real setup failure can still record its own result.
- Camera skip keeps a prior SEEN or NOT SEEN result.
- Timestamped history distinguishes retained skips from new observations.
- Requested volume, DAC hold, headphone request and AuxDevice request are logged separately, then the mixer values are read back.
- MCU snapshots report text-log bytes and raw RX bytes separately.
- PE2 stays observe-only. Gain experiments stay disabled. Ordinary playback stays at volume 20 with the existing DAC hold.
- MCU `0x83`/`0x84`, A5 and unidentified GPIOs stay undriven.

## Offline artifacts

- Build `ZCD7106-20261226-0097`
- Initramfs `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` (5005539 bytes)
- Boot script `9D9292E3A672F3C68C17FB771DCD6DC3ABE5DD3A2AFC7704234CFAB6D7F5581C` (19434 bytes)
- Boot command `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719` (19362 bytes)
- Init `7203D5C0966D7911887C9A2D417D308B51359A9C6203A30E4BF5262375BC1FFA`
- Menu `6AA6D9D1D163F0424544884EF60550BDFA3A0D6AC5B624D199CA3CCDE244DBFE`
- Audio helper `4DF00E6328B4E7C36C796025038504359B5915529B51488B8994731627D311F5`
- PCM watcher `EB3E09B92D5BEC976A1FD2259E0ACE7F132552CDECFE23CF6D2400BB2D629962` (599488 bytes)
- Unpacked initramfs 10819943 bytes
- `PREDEPLOY_0097_OK`
- Kernel remains `99D704BAE63BB15202296FA264E905314212E9B6DAAFA5BB05AE7CB40D43D508`
- 12 MHz DTB remains `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`
- Last recorded card boot magic, from the 0096 return read: `eGON.BT0`. This session did not re-read the card.

## Proposed deployment layout, not authorized

- FAT `f1c-boot.scr` replaced by the 0097 boot script
- p2 `/boot/zcd-0097.flag` and `/boot/zcd-0097.cpio.gz`
- Kernel and 12 MHz DTB unchanged
- p3 result directory `ZCD7106-20261226-0097`
- Do not write Disk 0 or Disk 1 until Abe approves that exact write

## Safety

No SD access, SPI write, MCU firmware change, UART transmit, codec write, AuxDevice transmit, PE2 drive or gain increase occurred. Both SPI backups remain `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.
