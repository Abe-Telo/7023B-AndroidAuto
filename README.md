# 7023B Android Auto investigation

Workspace for enabling genuine Android Auto on an existing 7023B car stereo (platform string `ZCD7106-6925C-V2.0`) without replacing the radio and without writing its internal firmware.

The working documents, the Windows USB diagnostic, and the microSD results are in [7023B-AndroidAuto](7023B-AndroidAuto/README.md). The front slot is BootROM SDC0. The SPI image stays out of this repository. Its SHA-256 and the DRAM measurements are in [TEST_RESULTS.md](7023B-AndroidAuto/TEST_RESULTS.md).

The radio's front USB-A port stays disconnected from the PC. That port is a USB host and it supplies 5 V. There is no approved cable that joins it to a computer USB-A port.
