# Original firmware

`spi-original.bin` is the immutable 8 MiB SPI image.

- Size: 8388608
- SHA-256: `0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498`
- The file is read-only. `tools/mp5-image.ps1` refuses to continue if the hash changes.

On 16 Dec 2026 the copies named `SPI-A.BIN` and `SPI-B.BIN` on the SD card hashed to the same value. The script reads `spi-original.bin` only.

The binary stays out of git.
