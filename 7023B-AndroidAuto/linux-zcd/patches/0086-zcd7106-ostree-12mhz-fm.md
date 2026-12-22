# 0086 OSTree 12 MHz and factory QN8035 init

Abe approved 0086 preparation at 4:50 PM ET and 5:05 PM ET. Deployment is not approved.

- Build the 12 MHz DTB from the verified 4 MHz DTB. Change only `max-frequency` from `4000000` to `12000000`. Keep `bus-width = <1>`.
- Place that DTB on the p2 OSTree boot path named by `uEnv.txt` in an offline image. Do not write the live card.
- Keep 4 MHz, 1 MHz, and 400 kHz recovery DTBs off-card and ready for FAT.
- Implement factory QN8035 init for the approved writes: reset, clock source, `0x15=0xDC`, `0x16=0x02`, `0x17=0x54`, `0x54=0x47`, `0x2D=0xD6`, and `0x43=0x10`.
- Keep remaining factory writes unsent until Abe approves those exact bytes together.
- Apply cabin FM audio only when reception is established.
- Integrate the verified 4 MHz limit into production source. Keep 12 MHz on the diagnostic track.

The complete factory table is in `docs/zcd7106-0086-fm-sd.md`. The live card still holds 0085.
