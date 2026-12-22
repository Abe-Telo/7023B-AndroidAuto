# ZCD7106 SD clock stages

The current card DTB stays at patch 0064: `bus-width = <1>`, `max-frequency = <400000>`. That is the rollback.

A later approved image may raise only the 1-bit clock. Do not retry 4-bit until a 1-bit stage has booted and the partition scan has succeeded.

| Stage | bus-width | max-frequency | Role |
| --- | --- | --- | --- |
| 0081 / 0064 | 1 | 400000 | Known-working rollback |
| 0082-s1 | 1 | 1000000 | First modest raise |
| 0082-s2 | 1 | 4000000 | Second raise if s1 boots |
| 0082-s3 | 1 | 12000000 | Third raise if s2 boots |

`max-frequency` is the device-tree limit. The actual clock is the host `ios` rate, which this kernel cannot show while `CONFIG_DEBUG_FS` is off. Throughput is a timed read, not the DTB number.

0082 keeps the boot DTB at 400 kHz / 1-bit. The 1 MHz DTB is prepared as a separate file and is not selected. Do not advance to 4 MHz or 12 MHz until 1 MHz has booted.
