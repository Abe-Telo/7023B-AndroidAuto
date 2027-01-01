# ZCD7106 0107R2 return

Read-only return after the 0107R2 radio boot. The card was not rewritten. p2 stayed `CEE18F74084C9E8C2B29FB0BBB502D2F2A9C7D9C329A71CAFFDFFA361D77A6D6`. Initramfs stayed `EDC98F99148F1E00378A7FDA8DE82AAA2EBAEC0B7BC19B76C02F2EC2F21447D6`. FAT script stayed `5CE916363C217A58F5D59B94EE83A4F9E63FCCDF11DED7F89DFA922F61DF04DC`. p3 is now `BD7C2B520B1A73CED89377FD97D27BDD7D1437D4C2FD31E975285C36772B85C3`. Boot magic was unread because `PhysicalDrive1` access was denied. Last recorded boot magic from an earlier successful read remains `eGON.BT0`. Live flag `ZCD7106-20261230-0107R2`. SPI was not read for this return. Saved copies live under `f1c200s-linux-zcd/output/0107r2-return/`.

Two 0107R2 boots are on p3. The first finished diagnostics and saved `ui.log`. The second started production UI. Second-boot `ui.log` was not persisted.

| Function | Result |
|---|---|
| Highlander image | FAIL. Every checkpoint `art=0`. Fallback drew `2007 HIGHLANDER` twice. Packaged `highlander.zrgb` remained present. |
| Splash | FAIL. `splash_rendered=0 SPLASH missing`. Package still contains `splash.zsp`. |
| Cursor | Video showed a blinking console cursor. Logs do not record cursor state. |
| Headlights / day-night | PASS. `adc` 32/39, `night` 0 then 1. |
| Reverse / PE11 | Video PASS. Saved checkpoints stayed `reverse=0`. First-boot `ui.log` recorded PE11 claim. |
| Touch Back | FAIL. 82 taps, 34 misses, 0 `hit=back`. Saved misses at x=49-95, y=48-72. |
| Touch Home | PASS. Four `hit=home`. |
| Physical PREVIOUS / NEXT | FAIL. No `0x10`/`0x11`. Diagnostic NEXT PASS used a stale `0x13` with `panel_keys=0`. |
| Volume knob | PASS. |
| Bluetooth | PASS. Connected music. Title text in video is not independently confirmed in logs. |
| FM / telephone | UNTESTED this boot. |
| Clock | MIXED. Manual `clock_manual=1` `2026-01-30 14:02` frozen. MCU `07 E4 01 08` = 2020-01-08. Diagnostic timestamps `1970-01-01`. |

Do not repeat 0107R2. Do not rewrite the card until a later write is approved. See `linux-zcd/docs/zcd7106-0107r3-offline.md` for the offline 0107R3 repairs.
