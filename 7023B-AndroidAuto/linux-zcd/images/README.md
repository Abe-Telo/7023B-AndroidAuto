# Linux SD images

These files are too large for git. GitHub rejects files over 100 MB.
The saved images live on the build PC and, when a release is published, as GitHub release assets.

| Build | File | Bytes | SHA-256 |
| --- | --- | --- | --- |
| ZCD7106-20261221-0074 | sdcard-0074.img | 612893184 | 7580E60F12668E6D2247320CB445F269B22F0B73ED884D3B187CFF2B7F71C4EE |
| ZCD7106-20261221-0075 | sdcard-0075.img | 612893184 | 763CBC1A367D905A075CCB8F3D2900A3971FA4EA2AD75275B76618D5812E31A4 |

0074 is the last full LEHU image. 0075 is the listen-only pin-and-bus diagnostic image.
Write only the Realtek card reader, Disk 1. Do not write Disk 0. Do not write the 8 MB SPI chip.
