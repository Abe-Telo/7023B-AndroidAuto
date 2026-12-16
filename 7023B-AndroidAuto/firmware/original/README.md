# Original firmware

This directory stays empty in git. The byte-for-byte backup of this radio is [backups/spi-original.bin](../../backups/spi-original.bin), and the way to write it back is [SPI_RECOVERY.md](../../SPI_RECOVERY.md).

The 15 Dec 2026 read finished both copies of the one 8 MB SPI chip. They match. SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` is recorded in `TEST_RESULTS.md`. JEDEC of that read is `0x0017701C`. The earlier hash `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is the incomplete file. Do not copy another radio's dump here.

When a backup is made:

1. Read the flash twice.
2. Keep both files.
3. Record SHA-256 of each read next to the notes in `backups/README.md`.
4. The two hashes must match before either file is described as a backup.
