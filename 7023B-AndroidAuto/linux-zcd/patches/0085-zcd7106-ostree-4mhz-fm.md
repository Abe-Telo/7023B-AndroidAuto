# 0085 OSTree 4 MHz and factory FM listen

Abe approved deployment of 0085 at 4:22 PM ET.

- Start from the verified 1 MHz DTB `A32A5B2F0B7B99B1199356C328AD846BB6A08346BAFE72C98BD9A6523670FAFE`.
- Change only `max-frequency` from `1000000` to `4000000`.
- Keep `bus-width = <1>`.
- Install that DTB on the p2 OSTree path named by `uEnv.txt`.
- Keep the 1 MHz and 400 kHz rollbacks on FAT and off-card.
- Do not advance beyond 4 MHz until a radio boot validates the card.

The 0085 diagnostic replaces the 0084 tone step with a factory FM reception and cabin listen test. Deployed tuner writes are the volatile operating-register sequence in `docs/zcd7106-0085-fm-sd.md`. Crystal and manufacturing registers are not written. MCU `0x83` and `0x84` are not sent.
