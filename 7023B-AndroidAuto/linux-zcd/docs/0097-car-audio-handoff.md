# 0097 audio handoff for Cursor and Abe

No deployment or hardware action is authorized by this note. Read the root AGENTS and handover documents first. Last physical hearing result remains 0096 NOT HEARD. Independent Cursor verification is in `zcd7106-0097-cursor-independent.md`. Installed 0097 already contains the native watcher and is sufficient for the first observation.

## Before a trip

The saved installed build ZCD7106-20261226-0097 has initramfs SHA-256 C61A6789A67298ACD8A74A162D9B383C10E103B9615559D10C6759E37737884B. The offline repair has 079545A6CC3E77374D8A3F698FBB37156BAD1FB4A75A0FB94F42D125CECCE711. Both use the same build label. Identify by hash. Only the two copies of zcd-audio-func.sh differed in a content comparison of init, etc, lib and usr. Both contain the same 2 s native watcher, tinyplay, tone and menu. The repair improves shell observation. Neither introduces a speaker enable or corrects gain. A rewrite solely for native observation has little value.

If Abe later chooses one parked diagnostic session, use interactive AUDIO, START once at the default 20, leave the knob and mute untouched, and mark HEARD or NOT HEARD. Skip RUN ALL and repeat. Use FINISH, confirm, wait for SAFE TO REMOVE SD CARD and follow the displayed factory reboot instructions. If no hearing prompt appears, record the screen and do not infer a hearing verdict. On the factory system note whether a familiar station is audible at its normal setting. This gives a same-visit speaker comparison. No probing or changes to wiring.

## Independent checks for Cursor

Review codex/pa-ownership on top of f9895cd. No SD access or device commands. Run from linux-zcd on copied PC files only.

```sh
python3 -B tools/audio/audit_0097_speaker.py "$SAVED_P2"
(cd tools/audio && python3 -B -m unittest test_review_0097_return)
python3 -B tools/audio/review_0097_return.py "$COPIED_LOG_DIRECTORY"
```

Use debugfs, dtc and fdtget for the saved p2 audit. Preserve menu.log, audio.player, audio-pcm-watch.log, audio-commands.log, audio-result.txt, audio-watch.log and MCU receive logs. Review the raw log if repeated runs, missing fields or conflicts are flagged. The reader reports touch marks only. It cannot verify owner continuity between samples. A positive hardware pointer span measures observed progress at 48 frames/ms. Neither 48,000 submitted frames nor a zero process exit proves completed playback. Check stderr for tinyplay errors even on exit 0. Never promote incomplete sampling to failed playback. Confirm the hearing mark separately.

## Why an amplifier GPIO guess is premature

The saved DTB has a single PIO controller with phandle 0x13. Its explicit GPIO consumers are rotary encoders PF4/PF5 and PE10/PE9. No GPIO hog, PE2 pin group or PA assignment exists. The local suniv pinctrl driver supports PE2 GPIO, CSI, LCD, CLK and IRQ functions. Factory application code sets output mux 1 and changes pull and latch across system states. The 0096 log shows mux 7, pull 0, data 0. Across the tracked logs, 316 PE_DAT text records had bit 2 clear, including duplicate reports. None measures pin voltage.

The donor esp-hosted-ng patch assigns handshake 130 to PE2 outside DT. The ZCD defconfig and local build disable it, S43wifi and S45aa-stack bypass startup, and neither 0097 archive contains that module. Keep it disabled. The local LEHU checkout bc969a4c uses generic ALSA controls in crates/lehu-audio/src/volume.rs. No matching 7023B enable sequence was identified. The Lctech always-on PAM8301 is a different board. Saved logs/0073/board-probe.log shows DAC 63, headphone 58, On/On and DAC route before the beep. Cabin was silent. That run lacks the later AuxDevice restore evidence and a paired PCM trace. Do not copy those levels.

Do not assign PE2 to the PA property. The driver requests an initial low and switches with speaker activity, with possible delayed shutdown. Factory PE2 is high at startup before host 0x82, low around standby/shutdown and conditionally high after 0x99 on restore. That timing differs from stream lifetime. A5, MCU mute and internal amplifier standby may be separate circuits. Establish a net or matching schematic before any pin experiment. A later passive factory trace can establish message ordering, but cannot prove wiring by itself.

Next offline priority is to check whether existing saved data or a matching schematic links a physical amplifier standby or mute net to a controller. If no link emerges, keep that conclusion open. For player work, require actual frame accounting, explicit drain outcome and surfaced write failures in host fixtures before changing the diagnostic player. No gain change, GPIO experiment, MCU transmit, deployment or push is requested here.
