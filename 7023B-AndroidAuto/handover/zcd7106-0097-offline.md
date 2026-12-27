# ZCD7106 0097 offline diagnostic

**0097 independent Codex review 2026-12-27** Installed 0097 remains on the card and was not rewritten. The radio has not booted 0097. Last cabin result remains 0096 NOT HEARD. Codex `89f9a51`, `ef8d998` and `26ba44d` were independently verified. The repaired observer package is offline only: initramfs `079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711` (5006073 bytes), boot script `3C3670118E6B618056D715E327D1EA90C99D31A38DD65ED0611EFFF57A05A782` (19434 bytes), helper `1747BA0398046301631F7A9DAC3390D4BA7EADF387ACFFC0B747B9C904A1DE73`. Installed helper remains `4DF00E6328B4E7C36C796025038504359B5915529B51488B8994731627D311F5`. Do not write the card until Abe approves that write. See `linux-zcd/docs/zcd7106-0097-speaker-review.md`.

Rebuilt offline 2026-12-26 after the independent review of Codex `1788d2d`, `6ea1d98` and `8236943`. The earlier 0097 archive is preserved. The hashes in the Offline artifacts section below describe that earlier staging package, which was later installed as 0097.

## Drain-review verdicts

- `1788d2d`: supported with corrections. Both live settings chains store restore gate 0. File `+0x150` equals `4 + 0x2C + 0x120`. File `+0x14C` is the misleading word 1 when `REG1` is omitted. `app_root` `0x582C` asks key operation 18. `0x5850` requires `0x80`. `0x5894`–`0x58A8` call `0x2DC8` only when record `+0x120` equals 1. Desktop `+0x144` is the PLAY setter and refuses the write while its enable byte is zero. Desktop DATA `0xE1F22268` initializes to 1. Slots `+0x154` and `+0x158` can change it. `0xC270` loads `0xE1F2221C` and writes `+0x7C`, a different field. A successful settings load returns after that write and keeps the saved record. The default initializer can write record `+0x120` only on the failure path. Other `+0x120` stores exist and were not fully classified. Saved PLAY 57 alone cannot establish normal playback gain. −92.88 dB remains the 0096 after-close codec model.
- `6ea1d98`: the observer repairs are real. The integrated helper parses each status sample once, requires a valid owner PID, keeps XRUN across close, pairs `appl_ptr` with `hw_ptr`, rejects malformed counters, reports pointer regression, opens `/dev/mem` read-only, and closes the descriptor if mapping fails. The trailing log lines stay `PCM WATCH`, `PCM POINTERS ... drain=unknown` and the gain line, so the menu's last-three-line consumer still works. A final sample is not drain proof.
- `8236943`: supported with corrections. Preserved archives match. `tinyplay` `main` stores requested period 1024 and count 2. The initializer at `0x1880` is not that path. Short nonnegative writes are accepted. `pcm_wait` status is ignored. A write error still returns 0. Poll is not drain. Close and kernel release drop. 48,000 frames and the conditional 46,976 / 47,104 / 896 arithmetic hold only if 1024 × 2 is negotiated and writes are accepted. Negotiated values were not recorded on 0096. Pointer 292 is one sample. The packaged player was not changed. The host mock of a stricter player stays disabled and performs no device operations.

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
- The rebuilt watcher requires the player PID, pairs application and hardware pointers, keeps XRUN across close, and reports `drain=unknown`.
- Playback logs state that player exit 0 does not prove the full WAV reached the DAC. A final pointer sample is not drain proof.
- RUN ALL skip keeps an existing PASS or FAIL hearing result. A later real setup failure can still record its own result.
- Camera skip keeps a prior SEEN or NOT SEEN result.
- Timestamped history distinguishes retained skips from new observations.
- Requested volume, DAC hold, headphone request and AuxDevice request are logged separately, then the mixer values are read back.
- MCU snapshots report text-log bytes and raw RX bytes separately.
- PE2 stays observe-only. Gain experiments stay disabled. Ordinary playback stays at volume 20 with the existing DAC hold.
- MCU `0x83`/`0x84`, A5 and unidentified GPIOs stay undriven.

## Offline artifacts

- Build `ZCD7106-20261226-0097`
- Initramfs `C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B` (5006366 bytes)
- Boot script `8278368F8025AE921778666091EC4C6A574D29940C437D04F016771356B2145B` (19434 bytes)
- Boot command `E08AEA9D9DC6A6BB88C49F7BEA7F1AAA700212B95E6A77C371E0F5CC00EC9719` (19362 bytes)
- Init `7203D5C0966D7911887C9A2D417D308B51359A9C6203A30E4BF5262375BC1FFA`
- Menu `6AA6D9D1D163F0424544884EF60550BDFA3A0D6AC5B624D199CA3CCDE244DBFE`
- Audio helper `4DF00E6328B4E7C36C796025038504359B5915529B51488B8994731627D311F5`
- PCM watcher `75D352C0A3AE4CE82C5C76FDF87D68CA05F441DE6C46AFD8E4EA4DD669E3CAD6` (599744 bytes)
- Packaged `tinyplay` unchanged `9E514883C28EA3538A55796418FA2F241E0E93330B4ECF6F9BB90B1A405E2C87`
- Unpacked initramfs 10820199 bytes
- Preserved original 0097 initramfs `FD12F0ED553DC396FF709B1F6BBDEE267F1DAF591302402C3D3AEE1D1758F989` (5005539 bytes) and boot script `9D9292E3A672F3C68C17FB771DCD6DC3ABE5DD3A2AFC7704234CFAB6D7F5581C`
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
