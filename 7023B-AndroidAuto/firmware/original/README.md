# Original firmware

This directory is for a byte-for-byte backup of this radio, after a method exists that can read the SPI flash without erasing it.

Nothing is stored here yet. The chip size has not been read from this unit. Do not copy another radio's dump into this folder and do not treat another dump as a backup of this one.

When a backup is made:

1. Read the flash twice.
2. Keep both files.
3. Record SHA-256 of each read in `backups/MANIFEST.md` style notes (that folder is local-only).
4. The two hashes must match before either file is described as a backup.
