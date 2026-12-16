# Recovery

`tools/mp5-image.ps1 -Command recovery-test` erases one 4 KiB sector in a RAM copy, checks the mismatch, programs it back with NOR semantics (a bit can only be cleared), and verifies the copy. It does not open a disk and it does not write the radio. `MP5_APPROVE_SPI_WRITE=1` still refuses, because no programmer is attached.
