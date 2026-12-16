# 7023B Android Auto investigation

Workspace for enabling genuine Android Auto on an existing 7023B car stereo (platform string `ZCD7106-6925C-V2.0`) without replacing the radio and without writing its internal firmware.

The working documents, the Windows USB diagnostic, and the microSD results are in [7023B-AndroidAuto](7023B-AndroidAuto/README.md). The front slot is BootROM SDC0. DRAM init returned 64 MB on DRM04. The completed SPI pair, SHA-256 `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`, stays out of this repository. The locked panel clock and the DRM04–DRM28 glass results are in [TEST_RESULTS.md](7023B-AndroidAuto/TEST_RESULTS.md).

The radio's front USB-A port stays disconnected from the PC. That port is a USB host and it supplies 5 V. There is no approved cable that joins it to a computer USB-A port.
