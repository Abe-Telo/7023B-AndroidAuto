# 0102 return

Read-only return after the 0102 radio boot. The card was not written.

p2 stayed `D50916AD144CD98FB74B04955E8AB9F475ED396B90A5C85B9C7EF8E4D04F0083`. p3 became `20F7CB9A830048C1154B28D515887CDCFD1DA630FF6BEB0B78B35E33F7A81507`. Boot magic was unread because `PhysicalDrive1` access was denied. FAT script stayed `5EBA95B113C0FC5F2812C984076AB050FDCE1465F5E4999AE9DF438A531334EE`. SPI hashes stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`.

Abe reported hearing music, and a small speaker blip in AUDIO with no real tone. Keep that spoken report separate from the on-screen taps.

Bluetooth: CAR-KIT connected, music playing. Factory restore without `0x84` NOT HEARD. Raw restore without `0x84` NOT HEARD. Factory restore plus MCU `0x84` HEARD. Winner `factory-mcu`. This is the first confirmed Linux-boot cabin music.

AUDIO: tap HEARD. Player accepted 96000 frames and recorded `drain=OK`. Source `0x49` acknowledged. Volume 20. MCU `0x84` completed before playback. After the return Abe said the AUDIO section produced only a blip, like a speaker connected to a battery. A blip is not a sustained two-second tone. Sustained Linux AUDIO tone FAIL stands.

FM: reception PASS rssi=98 stereo=1. Abe tapped SKIP. Cabin UNKNOWN. The later `0x84` prompt came after the 15-second listen, Aux mute, and tuner standby.

MCU TX: 14 complete allowlisted `0x83`/`0x84` writes. PE2 stayed mux 7 data 0. PE11 stayed low. Gain stayed 20. FINISH and `SD SAVE OK`.

Do not repeat 0102. Do not rewrite the card. Do not raise gain.
