# Original firmware

This directory is for a byte-for-byte backup of this radio. The bytes stay out of git until two reads match.

Nothing is stored here. RAW03 read JEDEC `1C 70 17`, 8 MB. One read, SPI-A, is identified by SHA-256 `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` in `TEST_RESULTS.md`. That file is not a matching pair, and it is not copied into this folder. Do not copy another radio's dump here.

When a backup is made:

1. Read the flash twice.
2. Keep both files.
3. Record SHA-256 of each read in `backups/MANIFEST.md` style notes (that folder is local-only).
4. The two hashes must match before either file is described as a backup.
