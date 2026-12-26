# 0093 UART2 Bluetooth captures

Listen-only. No UART bytes were transmitted. MCU `0x83`/`0x84` stayed unsent.

| File | Bytes | `55 AA` | `e3 24` | `e3 66` | Head |
|---|---|---|---|---|---|
| bt-connect-ttyS2.bin | 706 | 0 | 47 | 0 | `e3f87738f6e32426fd63f87738f6e359` |
| bt-play-ttyS2.bin | 253 | 0 | 35 | 0 | `e30426fde2f8e324a6fee3f8e345c6fe` |
| bt-search-ttyS2.bin | 279 | 0 | 43 | 0 | `e32426fee32426fee32426fee3bc41f2` |
| bt-pause-ttyS2.bin | 199 | 0 | 32 | 0 | `e32426fbe32426fee22426fbe32426fe` |
| bt-disconnect-ttyS2.bin | 202 | 0 | 36 | 0 | `e32426fde32446fee30426fde32426fc` |

UART1 `ttyS1` captures are 0 bytes except `bt-search-ttyS1.bin`, which is 2 bytes. Meaning of the `e3 24` family remains UNKNOWN.
