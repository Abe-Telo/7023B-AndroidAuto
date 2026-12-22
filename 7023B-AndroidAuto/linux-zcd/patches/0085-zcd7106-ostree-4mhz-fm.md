# 0085 OSTree 4 MHz and factory FM listen

Abe approved development of 0085 and the next 4 MHz / 1-bit SD experiment at 4:12 PM ET. Deployment is not approved.

- Start from the verified 1 MHz DTB `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`.
- Change only `max-frequency` from `1000000` to `4000000`.
- Keep `bus-width = <1>`.
- Install that DTB on the p2 OSTree path named by `uEnv.txt`.
- Keep the 1 MHz and 400 kHz rollbacks off-card.
- Do not advance beyond 4 MHz until a radio boot validates the card.

The 0085 diagnostic replaces the 0084 tone step with a factory FM reception and cabin listen test. Proposed tuner writes are in `docs/zcd7106-0085-fm-sd.md`. Those writes have not been executed.
