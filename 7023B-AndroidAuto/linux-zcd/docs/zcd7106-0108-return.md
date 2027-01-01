# ZCD7106 0108 return

Read-only return after the first 0108 radio boot. The card was not rewritten. p2 stayed `95658152205B792CD72E0D01642A34DCBC9595222DDD9438F49D55886C7D2A2A`. Initramfs stayed `111F640C096975F0E8422468C16897F12AC1C8D5087E9E5C2564BF3219D259E5`. Wi-Fi kit stayed `56FCCB71736770DD66631807FDF29A6463C534F4DF2242D2CA80E609CCF0AD52`. FAT script stayed `B2D849493C6B917A16129CA91B9CAD0D13288C6239681E2083531395F02E13F1`. p3 is now `F0288F45A1AF2D11561406E8E486C4FE1BD000A1C02BDFCA391DA2961CD88138`. Boot magic was unread because `PhysicalDrive1` access was denied. Last recorded boot magic remains `eGON.BT0`. Live flag `ZCD7106-20261231-0108`. SPI stayed `0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498`. Saved copies live under `f1c200s-linux-zcd/output/0108-return/`.

0108 booted into the production UI. The session ended with save and shutdown. `ui.log` persisted.

| Function | Result |
|---|---|
| Wi-Fi package | FAIL. Owner saw `Wi-Fi package missing or invalid`. Returned archive and pin still match. Live `stage()` cause was not logged. |
| T3U driver | FAIL. `t3u=1 driver=0` whenever the adapter was present. No `wlan0`. |
| Android Auto runtime | PASS for the LEHU check. Background 36632 ms, manual 46098 ms. `Hosts 1 / devices 1 / AOA no`. Not projection. |
| Factory Audio Test | UNCONFIRMED. Codes A-H ran. No `heard` result. Owner reported faint sound, pops, and H radio buzz. `CLICK OR POP` classifies only after play completion. Later faint sound was not duplicated. |
| Linux cabin tone | UNCONFIRMED. PCM `drain=OK` is not cabin sound. |
| Art / splash lookup | FAIL. Files are in the initramfs. Runtime `errno=2`, `art=2`. Splash preference was off. |
| Volume encoder | PASS this boot. Saved volume moved through 24, 30, 35 and 39. |
| Reverse / PE11 | Log only. `reverse.log` recorded `reverse=1`, camera start on `/dev/video3`, then cancel. Checkpoints stayed `reverse=0`. Owner did not report the camera this trip. |
| Panel `0x10`/`0x11` | FAIL. None recorded. Test Mapping refused without a saved mapping. |

MCU TX this boot: `0x84` 40, `0x83` 4. PE2 stayed observe-only. Production gain recovered to DVOL 43, mixer 20, HPVOL 20.

Do not repeat 0108 until Codex reviews this return. Do not rewrite the card until a later write is approved. Do not send Abe to the car. See the Codex return notes in the project store and `FACTORY_CONTROL_INDEX.md`.
