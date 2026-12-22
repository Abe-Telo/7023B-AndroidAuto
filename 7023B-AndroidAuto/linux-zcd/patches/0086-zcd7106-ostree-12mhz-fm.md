# 0086 OSTree 12 MHz and factory QN8035 init

Abe approved 0086 completion and deployment at 5:12 PM ET. The live card now holds 0086. The radio has not booted it yet.

- Build the 12 MHz DTB from the verified 4 MHz DTB. Change only `max-frequency` from `4000000` to `12000000`. Keep `bus-width = <1>`.
- Place that DTB on the p2 OSTree boot path named by `uEnv.txt`. Live p2 hash `16EC5B446C39590AE153D10AB2A049C469648A101132B29E7AB3D50864A48A17`. Live OSTree DTB `5363CB7E06C15B240EE0179492C27C9E0F6F73EEE67C20DF9AE42D2DB40203AC`.
- Keep 4 MHz, 1 MHz, and 400 kHz recovery DTBs on FAT.
- Implement the approved factory QN8035 runtime operations documented in `docs/zcd7106-0086-fm-sd.md`.
- Run the three-phase FM test in one boot. Apply cabin FM audio only when reception is established.
- Integrate the verified 4 MHz limit into production source. Keep 12 MHz on the diagnostic track until a radio boot validates it.

The complete factory table is in `docs/zcd7106-0086-fm-sd.md`.
