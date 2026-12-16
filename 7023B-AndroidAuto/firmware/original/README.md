# Original firmware

This directory is for a byte-for-byte backup of this radio. The bytes stay out of git.

Nothing is stored here. The 15 Dec 2026 read finished both copies of the one 8 MB SPI chip. They match. SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498` is recorded in `TEST_RESULTS.md`. JEDEC of that read is `0x0017701C`. The earlier hash `c9f03b0f1ebed1f75fc3cf491ea335b2ff519fcdff5ddeadb127f10d1ac08a84` is the incomplete file. Neither file is copied into this folder. Do not copy another radio's dump here.

When a backup is made:

1. Read the flash twice.
2. Keep both files.
3. Record SHA-256 of each read in `backups/MANIFEST.md` style notes (that folder is local-only).
4. The two hashes must match before either file is described as a backup.
