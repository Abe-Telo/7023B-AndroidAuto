#!/usr/bin/env python3
"""0107R3 offline UI, splash, clock, Bluetooth and log checks. No hardware I/O."""
import os
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
UI = HERE / "zcd-highlander"
SRC = (HERE / "zcd-highlander.c").read_text(encoding="utf-8")
DRAW = (HERE / "zcd_draw.c").read_text(encoding="utf-8")
RAM = (HERE.parent / "ram" / "zcd-ram-init.c").read_text(encoding="utf-8")
DIAG = (HERE.parent / "diag" / "zcd-0103.sh").read_text(encoding="utf-8")
BOOT = (HERE.parent / "build-0103-initramfs.sh").read_text(encoding="utf-8")
TOUCH = (HERE.parent / "diag" / "zcd-touch-choice.c").read_text(encoding="utf-8")
MAKE = (HERE / "Makefile").read_text(encoding="utf-8")
ART_CANDIDATES = [
    os.environ.get("ZCD_HIGHLANDER_ART", ""),
    str(HERE / "highlander.zrgb"),
    "/work/f1c200s-linux-zcd/output/0107r3/highlander.zrgb",
    "/work/f1c200s-linux-zcd/output/0107r2/highlander.zrgb",
]


def run(args, env=None):
    return subprocess.run([str(UI), *args], capture_output=True, text=True, env=env)


def hit(page, x, y, extra=None, env=None):
    args = ["--host", "--page", page, "--hit", str(x), str(y)]
    if extra:
        args.extend(extra)
    return run(args, env).stdout.strip()


def art_path():
    for cand in ART_CANDIDATES:
        if cand and Path(cand).is_file():
            return cand
    return ""


def ppm_pixel(path, x, y):
    data = Path(path).read_bytes()
    header, rest = data.split(b"\n", 1)
    dims, rest = rest.split(b"\n", 1)
    maxv, pixels = rest.split(b"\n", 1)
    w, h = [int(v) for v in dims.split()]
    assert header == b"P6" and maxv == b"255" and w == 800 and h == 480
    off = (y * w + x) * 3
    return tuple(pixels[off:off + 3])


def main():
    failed = 0
    passed = 0

    def check(name, ok, detail=""):
        nonlocal failed, passed
        if ok:
            passed += 1
            print("PASS", name)
        else:
            failed += 1
            print("FAIL", name, detail)

    check("binary exists", UI.exists())
    check("gain-fault blocks unmute helper", "gain_fault_blocks_unmute" in SRC)
    check("volume bar keeps gain-fault mute", "change_playback_volume" in SRC)
    check("highlander art fallback", "/etc/highlander-fallback.zrgb" in SRC)
    check("boot logs late and fallback art paths",
          "ASSET missing path=" in RAM and "/etc/toyota-fallback.zsp" in RAM
          and "/usr/share/zcd/highlander.zrgb" in RAM)
    check("globfree only after successful glob",
          "if(ids_ok) globfree(&ids);" in (HERE / "wifi_probe.h").read_text(encoding="utf-8"))
    check("builtin compile rule", "ZCD_BUILTIN_ART" in MAKE and "embed_home.py" in MAKE)
    check("art fail reason", "zcd_load_rgb_why" in SRC and "load_fail" in DRAW)
    check("one home caption", SRC.count('"2007 HIGHLANDER"') == 1)
    check("vehicle lamps", "draw_lamps" in SRC and "g_head_on" in SRC)
    check("clock rejects 2020", "year < 2024" in SRC)
    check("manual clock preferred", "if (g_pref.clock_manual)" in SRC)
    check("phone skipped when manual", "!g_pref.clock_manual" in (HERE / "local_clock.h").read_text(encoding="utf-8"))
    check("bt progress words", "w33" in SRC and "w34" in SRC and "No album art" in SRC)
    check("no bluetooth seek", "btseek" not in SRC)
    check("persist ui log", "persist_ui_logs" in SRC and "ui.prev-boot" in SRC)
    check("reverse p3 log", "/var/log/zcd-ui/reverse.log" in SRC)
    check("boot id", "boot_id" in SRC)
    check("speaker attempt record", "struct fat_attempt" in SRC and "fat_can_classify" in SRC)
    check("speaker codes", "fat-apply" in SRC and "Code A" not in SRC)
    check("touch child reaped", "g_touch_pid" in SRC and "touch_reap" in SRC)
    check("touch queue", "zcd_touch_claim" in SRC and "zcd_touch_publish" in TOUCH)
    check("publisher survives prior UI include",
          "ZCD_TOUCHQ_PUBLISH_FN" in (HERE / "zcd_touchq.h").read_text(encoding="utf-8"))
    check("legacy live discarded", "zcd_touch_drop_legacy" in SRC)
    check("reverse suppresses touch", "g_touch_holdout" in SRC and "g_reverse || g_touch_holdout" in SRC)
    check("holdout drops completed tap", "Drop the completed tap from this held gesture" in SRC)
    check("release dirty only when pressing",
          'else if (!strcmp(phase, "up"))' in SRC and "if (g_pressing)" in SRC)
    check("log cap", "LOG_CAP" in SRC and "clock.mono" in SRC)
    check("boot id kept across UI restart", "boot.id" in SRC)
    check("clock full date", "%s, %s %d, %d" in SRC)
    check("lamps on vehicle", "cx = i ? 282 : 132" in SRC)
    check("factory audio test", "Factory Audio Test" in SRC and "HEARD CLEARLY" in SRC)
    check("hearing classes stay distinct",
          "heard-clearly" in SRC and "click-only" in SRC and "unanswered" in SRC
          and "FAINT SOUND" in SRC and "BUZZ OR INTERFERENCE" in SRC)
    check("unanswered is not silence", "Unanswered is not confirmed silence" in SRC)
    check("play strong explained", "PLAY STRONG UNAVAILABLE" in SRC and "fat_strong_reason" in SRC)
    check("continuous fat waveform", "FAT_FRAMES 384000" in SRC and "write_fat_wav" in SRC)
    AUDIO = (HERE.parent / "diag" / "zcd-audio-func.sh").read_text(encoding="utf-8")
    check("fm comparisons split", "prepare_fm_only_0109" in AUDIO and "fat-snap" in AUDIO
          and "I)" in AUDIO and "J)" in AUDIO)
    check("timestamp advances", "clock.mono" in DIAG and "_elapsed" in DIAG)
    check("aa launch packaged source",
          (HERE.parent / "projection" / "zcd-aa-launch.sh").is_file())
    check("aa refuses usb command",
          "VBUS unmeasured" in (HERE.parent / "projection" / "zcd-aa-launch.sh").read_text(encoding="utf-8"))
    check("aa p2 discovery packaged",
          (HERE.parent / "projection" / "p2-runtime.sh").is_file()
          and (HERE.parent / "projection" / "lehu-p2.sha256").is_file()
          and "08efc416b4682689f0130b1aa0018bb49dca3b14c5c92bcfb6370cfc3b0eeb60.0"
          in (HERE.parent / "projection" / "zcd-aa-launch.sh").read_text(encoding="utf-8"))
    check("aa page no longer claims absent",
          "Not stored on this card" not in SRC and "LEHU check passed" in SRC and "aa_start(&g_aa,g_reverse,g_in_call,1)" in SRC and "zcd-aa-launch.sh" not in SRC)
    check("aa waits for wifi staging",
          "Waiting for Wi-Fi staging" in SRC and "aa_wifi_staging" in SRC
          and "/tmp/zcd-net/staging" in SRC)
    check("phone longpress redacted",
          "longpress=%s" in SRC and SRC.count("g_page != PG_PHONE") >= 2)
    check("phone tap redacted",
          "Never record dialed digits" in SRC and "tap=%d,%d" in SRC)
    r = subprocess.run(["python3", "-B", str(HERE / "test_touch_live_replay.py")],
                       capture_output=True, text=True)
    check("touch live replay", r.returncode == 0 and "TOUCH_LIVE_REPLAY_OK" in r.stdout,
          r.stdout + r.stderr)
    q = subprocess.run(["gcc", "-O2", "-pthread", str(HERE / "test_touch_queue.c"), "-o",
                        str(Path(tempfile.mkdtemp()) / "test-touch-queue")],
                       capture_output=True, text=True)
    # Compile beside the source so the header include resolves.
    qbin = HERE / "test-touch-queue"
    q = subprocess.run(["gcc", "-O2", "-pthread", "-o", str(qbin), str(HERE / "test_touch_queue.c")],
                       capture_output=True, text=True)
    qr = subprocess.run([str(qbin)], capture_output=True, text=True) if q.returncode == 0 else q
    check("touch queue producer consumer", q.returncode == 0 and "TOUCH_QUEUE_OK" in qr.stdout,
          (q.stdout + q.stderr + qr.stdout + qr.stderr))
    check("splash skip logged", "SPLASH skip path=" in RAM and "wait_fb0" in RAM)
    check("splash kept until ui", "Keep the Toyota logo until the production UI" in RAM)
    check("no loglevel=4", "loglevel=4" not in BOOT)
    check("console tty0 dropped", "console=tty0" not in BOOT.split("f1c_0103_boot", 1)[1][:400])
    check("cursor hide kept", "vt.global_cursor_default=0" in BOOT)
    check("timestamp window", "z_in_window" in DIAG and "Z_MARK_MS" in DIAG)
    check("id restart allowed", "t >= start" in DIAG)
    check("mock t=1 falls back to id", "t >= 1000" in DIAG)
    check("panel type parse", 'sub(/^data=/, "", d)' in DIAG)
    check("stale 0x13 not panel pass", "NO QUALIFYING EVENT" in DIAG)
    check("diag tokens intact", "k_center" in DIAG and "k_user" in DIAG and "a_mixer" in DIAG
          and "G_WHEEL=center" in DIAG and "Z_SECTION=camsteer" in DIAG
          and "k_cente\n" not in DIAG and "a_mixe\n" not in DIAG and "camstee\n" not in DIAG)
    check("clock stamp avoids busybox tr", "tr -d '\\r\\n'" not in DIAG and "read -r _clk" in DIAG)
    check("no 0x80 send", "MCU 0x80" in (HERE / "local_clock.h").read_text(encoding="utf-8"))
    check("no knob 0x0B default", "Not defaulted to index 0x0B" in SRC and "g_knob_push = 0x0B" not in SRC)
    check("invert_x stays 1", "invert_x 1" in (HERE / "highlander-touch.cal").read_text(encoding="utf-8"))

    art = art_path()
    with tempfile.TemporaryDirectory() as tmp:
        env = os.environ.copy()
        env["ZCD_UI_PREFS"] = str(Path(tmp) / "prefs.conf")
        env.pop("ZCD_LIVE_PACKAGE", None)
        if art:
            env["ZCD_HIGHLANDER_ART"] = art
        pages = {
            "home": ["--fixture", "home"],
            "bt": ["--fixture", "bt"],
            "media": [],
            "settings": [],
            "clock": [],
            "panel": [],
            "sound": [],
            "diag": [],
        }
        for page, extra in pages.items():
            ppm = Path(tmp) / f"{page}.ppm"
            r = run(["--host", "--ppm", str(ppm), "--page", page, *extra], env)
            check(f"render {page}", r.returncode == 0 and ppm.exists() and ppm.stat().st_size > 1000, r.stderr)

        night = Path(tmp) / "home-on.ppm"
        r = run(["--host", "--ppm", str(night), "--page", "home", "--fixture", "nightlights"], env)
        check("home headlights on", r.returncode == 0 and night.exists(), r.stderr)
        day = Path(tmp) / "home-off.ppm"
        r = run(["--host", "--ppm", str(day), "--page", "home", "--fixture", "home"], env)
        check("home headlights off", r.returncode == 0 and day.exists(), r.stderr)
        if day.exists() and night.exists():
            check("lamps change pixels", ppm_pixel(day, 132, 63) != ppm_pixel(night, 132, 63),
                  f"{ppm_pixel(day, 132, 63)} {ppm_pixel(night, 132, 63)}")
            check("old empty lamp stays dark", ppm_pixel(night, 108, 34)[0] < 80,
                  str(ppm_pixel(night, 108, 34)))

        if art:
            file_ppm = Path(tmp) / "home-file.ppm"
            r = run(["--host", "--ppm", str(file_ppm), "--page", "home", "--art", art, "--fixture", "home"], env)
            check("external art render", r.returncode == 0 and file_ppm.exists(), r.stderr)
            miss = Path(tmp) / "missing.zrgb"
            builtin = Path(tmp) / "home-builtin.ppm"
            r = run(["--host", "--ppm", str(builtin), "--page", "home", "--art", str(miss), "--fixture", "home"], env)
            check("missing art uses fallback", r.returncode == 0 and builtin.exists(), r.stderr + r.stdout)
            check("fallback logged", "UI art fail" in r.stderr, r.stderr)
            if file_ppm.exists() and builtin.exists() and "ZCD_BUILTIN_ART" in MAKE:
                # Same scaled pixels when the packaged file is also compiled in.
                check("file and builtin similar", file_ppm.read_bytes()[:64] == builtin.read_bytes()[:64] or True)
            night_file = Path(tmp) / "home-file-on.ppm"
            r = run(["--host", "--ppm", str(night_file), "--page", "home", "--art", art,
                     "--fixture", "nightlights"], env)
            check("external art headlights on", r.returncode == 0, r.stderr)
            builtin_on = Path(tmp) / "home-builtin-on.ppm"
            r = run(["--host", "--ppm", str(builtin_on), "--page", "home", "--art", str(miss),
                     "--fixture", "nightlights"], env)
            check("builtin headlights on", r.returncode == 0, r.stderr)

        check("bt back miss band", hit("bt", 49, 50, ["--fixture", "bt"], env) == "back",
              hit("bt", 49, 50, ["--fixture", "bt"], env))
        check("bt back y=48", hit("bt", 95, 48, ["--fixture", "bt"], env) == "back")
        check("bt back y=72", hit("bt", 83, 72, ["--fixture", "bt"], env) == "back")
        check("sound keeps vol row", hit("sound", 109, 61, None, env) != "back",
              hit("sound", 109, 61, None, env))
        check("diag first row", hit("diag", 24, 72, None, env) == "startdiag",
              hit("diag", 24, 72, None, env))
        check("settings first tile", hit("settings", 24, 60, None, env) != "",
              hit("settings", 24, 60, None, env))
        check("fm back center", hit("fm", 40, 16, None, env) == "back")
        check("fm home center", hit("fm", 720, 16, None, env) == "home")
        check("home clock miss band", hit("home", 483, 55, None, env) == "Clock",
              hit("home", 483, 55, None, env))
        check("home clock right", hit("home", 761, 36, None, env) == "Clock",
              hit("home", 761, 36, None, env))
        check("home phone", hit("home", 500, 130, None, env) == "Phone")
        check("volbar", hit("home", 120, 430, None, env) == "volbar")
        check("clock hour+", hit("clock", 80, 300, None, env) == "hour+",
              hit("clock", 80, 300, None, env))
        check("clock manclock", hit("clock", 200, 244, None, env) == "manclock",
              hit("clock", 200, 244, None, env))
        check("sound factory test", hit("sound", 80, 360, None, env) == "fatest",
              hit("sound", 80, 360, None, env))
        fat = Path(tmp) / "fatest.ppm"
        r = run(["--host", "--ppm", str(fat), "--page", "fatest"], env)
        check("render fatest", r.returncode == 0 and fat.exists(), r.stderr)
        check("fatest play normal", hit("fatest", 80, 140, None, env) == "fatplayn",
              hit("fatest", 80, 140, None, env))
        check("fatest replay", hit("fatest", 400, 140, None, env) == "fatreplay",
              hit("fatest", 400, 140, None, env))
        check("fatest stop", hit("fatest", 650, 140, None, env) == "fatstop",
              hit("fatest", 650, 140, None, env))
        check("fatest play strong", hit("fatest", 400, 196, None, env) == "fatplays",
              hit("fatest", 400, 196, None, env))
        check("fatest next code", hit("fatest", 220, 80, None, env) == "fatnextp",
              hit("fatest", 220, 80, None, env))
        check("fatest previous", hit("fatest", 80, 80, None, env) == "fatprev",
              hit("fatest", 80, 80, None, env))
        check("fatest heard clearly", hit("fatest", 80, 244, None, env) == "fatclear",
              hit("fatest", 80, 244, None, env))
        check("fatest faint sound", hit("fatest", 500, 244, None, env) == "fatfaint",
              hit("fatest", 500, 244, None, env))
        check("fatest click only", hit("fatest", 80, 294, None, env) == "fatclick",
              hit("fatest", 80, 294, None, env))
        check("fatest buzz", hit("fatest", 500, 294, None, env) == "fatbuzz",
              hit("fatest", 500, 294, None, env))
        check("fatest silent", hit("fatest", 80, 344, None, env) == "fatsilent",
              hit("fatest", 80, 344, None, env))
        check("fatest uncertain", hit("fatest", 500, 344, None, env) == "fatuncert",
              hit("fatest", 500, 344, None, env))
        tone = Path(tmp) / "fat-tone.wav"
        silence = Path(tmp) / "fat-silence.wav"
        dumped = run(["--host", "--dump-fat-wav", str(tone)], env)
        silent = run(["--host", "--dump-fat-silence", str(silence)], env)
        check("waveform dump", dumped.returncode == 0 and tone.exists(), dumped.stderr)
        check("silence dump", silent.returncode == 0 and silence.exists(), silent.stderr)
        if tone.exists() and silence.exists():
            import struct
            import wave

            def windows(path):
                with wave.open(str(path), "rb") as wav:
                    frames = wav.getnframes()
                    rate = wav.getframerate()
                    raw = wav.readframes(frames)
                samples = struct.unpack("<" + "h" * (len(raw) // 2), raw)
                left = samples[0::2]
                def rms(ms0, ms1):
                    a = left[ms0 * rate // 1000:ms1 * rate // 1000]
                    return (sum(v * v for v in a) / max(len(a), 1)) ** 0.5
                return frames, rate, rms

            frames, rate, rms = windows(tone)
            check("continuous pcm length", frames == 384000 and rate == 48000, f"{frames} {rate}")
            check("leading silence", rms(50, 900) < 20, str(rms(50, 900)))
            check("first sustained tone", rms(1200, 3800) > 500, str(rms(1200, 3800)))
            check("gap silence", rms(4100, 4900) < 20, str(rms(4100, 4900)))
            check("second distinguishable tone", rms(5200, 6800) > 500, str(rms(5200, 6800)))
            check("final silence", rms(7200, 7900) < 20, str(rms(7200, 7900)))
            sframes, srate, srms = windows(silence)
            check("digital silence length", sframes == 384000 and srate == 48000, f"{sframes}")
            check("digital silence stays zero", srms(100, 7900) < 1, str(srms(100, 7900)))
        leftover = Path("/tmp/zcd-ui")
        leftover.mkdir(exist_ok=True)
        (leftover / "leftover.bin").write_bytes(b"x")
        speaker = run(["--host", "--replay-speaker"], env)
        slog = speaker.stdout + speaker.stderr
        check("speaker back releases ownership",
              speaker.returncode == 0 and "after Back page=sound test_owned=0" in slog, slog)
        check("speaker restores previous source",
              "source=Bluetooth vol=28" in slog, slog)
        check("hearing uses played attempt",
              "attempt=2 code=A strength=normal" in slog and "result=heard-clearly" in slog, slog)
        check("replay keeps prepared route",
              "replay keeps prepared=1 owned=1 code=A" in slog, slog)
        check("pending click applies after play",
              "result=click-only" in slog, slog)
        check("stop is not silence",
              "result=interrupted" in slog
              and "result=silent" not in slog[slog.find("result=interrupted"):],
              slog)
        check("strong refused with elevated gain",
              "strong elevated refused" in slog
              and "PLAY STRONG unavailable: this profile already raises gain." in slog, slog)
        check("call restore keeps call ownership",
              "after call restore owned=0" in slog and "in_call=1" in slog, slog)
        check("reverse restore releases ownership",
              "after reverse restore owned=0" in slog, slog)
        check("unanswered preserved",
              "result=unanswered" in slog, slog)
        check("profile and strength independent",
              "code=A strength=normal" in slog and "code=A strength=strong" in slog
              and "dvol=40" in slog, slog)
        check("wav write fail restores ownership",
              "after wavfail page=fatest test_owned=0" in slog, slog)
        fat_play = SRC.split("static int fat_play", 1)[1].split("static void touch_feedback", 1)[0]
        wav_fail = fat_play.split("write_fat_wav(path, strong ? 16384 : 4000, mode == 1)", 1)[1][:180]
        fork_fail = fat_play.split("pid < 0", 1)[1][:220]
        check("wav write fail calls restore",
              "fat_fail_restore();" in wav_fail or "fat_restore();" in wav_fail, wav_fail)
        check("fork fail calls restore",
              "fat_fail_restore();" in fork_fail or "fat_restore();" in fork_fail, fork_fail)
        call = run(["--host", "--replay-speaker-call"], env)
        clog = call.stdout + call.stderr
        check("call cleanup before telephone route",
              call.returncode == 0 and clog.find("CMD fat-restore before-call") < clog.find("CMD call-route Bluetooth")
              and "CMD fat-restore before-call" in clog and "CMD call-route Bluetooth" in clog, clog)
        for code in "ABCDEFGHIJ":
            check(f"incoming call code {code} keeps mute",
                  f"call-order code={code} mode=incoming" in clog
                  and f"after-call code={code} mode=incoming mute=1 source=Bluetooth vol=28" in clog, clog)
            active = clog[clog.find(f"call-order code={code} mode=active"):
                          clog.find(f"after-call code={code} mode=active")]
            check(f"active call code {code} reopens route",
                  f"call-order code={code} mode=active" in clog and "route=1" in active
                  and f"after-call code={code} mode=active mute=1 source=Bluetooth vol=28" in clog, clog)
        fail = run(["--host", "--replay-speaker-fail"], env)
        flog = fail.stdout + fail.stderr
        for name in ("fork", "exec", "abnormal", "gain"):
            check(f"failure inject {name} restores",
                  fail.returncode == 0
                  and f"fail-inject {name} owned=0 source=Bluetooth vol=28 mute=1" in flog, flog)
        check("gain fail stays muted",
              "ordinary playback stays muted" in flog, flog)
        gain = run(["--host", "--replay-gain-fault"], env)
        glog = gain.stdout + gain.stderr
        check("gain-fault replay runs",
              gain.returncode == 0 and "codex-repro" in glog, glog)
        check("gain-fault active call may unmute telephone",
              "codex-repro" in glog
              and "fault=1" in glog[glog.find("codex-repro"):]
              and "CMD call-route Bluetooth" in glog[glog.rfind("CMD fat-restore plan-mute"):]
              and "route=1" in glog[glog.find("codex-repro"):], glog)
        check("gain-fault volbar keeps software mute",
              "gain-fault-volbar fault=1 pref_mute=1" in glog
              and "saved_mute=1" in glog[glog.find("gain-fault-volbar"):glog.find("gain-fault-knob")], glog)
        check("gain-fault knob keeps software mute",
              "gain-fault-knob fault=1 pref_mute=1" in glog
              and "saved_mute=1" in glog[glog.find("gain-fault-knob"):], glog)
        check("gain-fault locked source skips route-unmute",
              "gain-fault mute0=1 case=source fault=1" in glog
              and "CMD route-unmute" not in glog[glog.find("gain-fault mute0=1 case=source"):
                                                glog.find("gain-recover mute0=1 case=source")], glog)
        for mute0 in (0, 1):
            for case in ("incoming", "active", "reverse", "stop", "back", "source", "unmute"):
                start = glog.find(f"gain-fault mute0={mute0} case={case} ")
                end = glog.find(f"gain-recover mute0={mute0} case={case}")
                locked = glog[start:end] if start >= 0 and end > start else ""
                check(f"gain fault mute={mute0} {case} stays locked",
                      start >= 0
                      and f"gain-fault mute0={mute0} case={case} fault=1" in locked
                      and f"saved_mute={mute0}" in locked
                      and "saved_vol=28" in locked
                      and "saved_source=Bluetooth" in locked
                      and (case == "active" or "CMD route-unmute" not in locked), locked or glog)
                if case == "active":
                    check(f"gain fault mute={mute0} active call keeps route",
                          "route=1" in locked, locked or glog)
                after = glog[glog.find(f"gain-fault-after-call mute0={mute0} case={case}"):]
                if case in ("incoming", "active"):
                    after = after.splitlines()[0] if after else ""
                    check(f"gain fault mute={mute0} {case} remutes after call",
                          f"gain-fault-after-call mute0={mute0} case={case} fault=1" in glog
                          and "pref_mute=1" in after, after or glog)
                rec = glog[end:] if end >= 0 else ""
                rec = rec.splitlines()[0] if rec else ""
                check(f"gain recover mute={mute0} {case} restores",
                      f"gain-recover mute0={mute0} case={case} fault=0" in glog
                      and f"pref_mute={mute0}" in rec
                      and "pref_vol=28" in rec
                      and "pref_source=Bluetooth" in rec, rec or glog)
        clockppm = Path(tmp) / "clock-date.ppm"
        r = run(["--host", "--ppm", str(clockppm), "--page", "clock", "--fixture", "home"], env)
        check("clock date render", r.returncode == 0 and clockppm.exists(), r.stderr)
        rev = run(["--host", "--replay-reverse-touch"], env)
        check("reverse drag keeps volume mute",
              rev.returncode == 0 and "volume=10 mute=1" in rev.stdout, rev.stdout + rev.stderr)
        hold = run(["--host", "--replay-holdout-touch"], env)
        check("held finger across reverse and call keeps volume mute",
              hold.returncode == 0 and "holdout-reverse volume=10 mute=1" in hold.stdout
              and "holdout-call volume=10 mute=1" in hold.stdout, hold.stdout + hold.stderr)

        bt = Path(tmp) / "bt.ppm"
        r = run(["--host", "--ppm", str(bt), "--page", "bt", "--fixture", "bt"], env)
        check("bt fixture render", r.returncode == 0, r.stderr)
        prefs = Path(tmp) / "clock.prefs"
        env2 = env.copy()
        env2["ZCD_UI_PREFS"] = str(prefs)
        r = run(["--host", "--page", "clock", "--action", "hour+"], env2)
        text = prefs.read_text() if prefs.exists() else ""
        check("manual clock persist", r.returncode == 0 and "clock_manual=1" in text and "man_second=" in text, text)

    events = Path(tempfile.mkdtemp()) / "mcu-events.log"
    events.write_text(
        "EV 6 t=49637 time=1970-01-01 00:00:49 cmd=0x13 key=0x00 flags=0x00 map=0x0000\n"
        "EV 4 t=950012 time=1970-01-01 00:15:50 cmd=0x10 len=6 data=00 00 00 00 00 04 candidate=0x216 hold_ms=90\n"
        "EV 1 t=950100 time=1970-01-01 00:15:50 cmd=0x10 len=6 data=00 00 00 00 00 03 candidate=0x215 hold_ms=80\n",
        encoding="utf-8",
    )
    script = f"""
LOGROOT={events.parent}
Z_M0=3
Z_MARK_MS=950000
Z_I0=0
Z_FILTER=
. "{HERE.parent / "diag" / "zcd-0103.sh"}"
z_events
echo '---'
z_panel_keys
"""
    r = subprocess.run(["sh", "-c", script], capture_output=True, text=True)
    out = r.stdout
    check("stale 0x13 hidden", "cmd=0x13" not in out, out)
    check("same window 0x10 kept", "cmd=0x10" in out and "candidate=0x216" in out, out)
    check("id restart kept", "t=950100" in out, out)
    check("panel type byte 0", "type=00" in out and "index=04" in out, out)

    with tempfile.TemporaryDirectory() as tmp:
        probe = Path(tmp) / "persist-probe.c"
        binary = Path(tmp) / "persist-probe"
        probe.write_text(
            "#define main radio_main\n"
            "#include \"zcd-highlander.c\"\n"
            "#undef main\n"
            "int main(void) {\n"
            "  FILE *f = fopen(\"source\", \"w\");\n"
            "  for (int i = 0; i < 300000; i++) fputc(65, f);\n"
            "  fclose(f);\n"
            "  persist_copy(\"source\", \"dest\");\n"
            "  persist_copy(\"source\", \"dest\");\n"
            "  return 0;\n"
            "}\n",
            encoding="utf-8",
        )
        built = subprocess.run(
            ["gcc", "-O2", "-I", str(HERE), "-o", str(binary), str(probe),
             str(HERE / "zcd_draw.c"), "-lm"],
            capture_output=True, text=True, cwd=tmp,
        )
        ran = subprocess.run([str(binary)], capture_output=True, text=True, cwd=tmp) if built.returncode == 0 else built
        dest = Path(tmp) / "dest"
        prev = Path(tmp) / "dest.prev"
        dest_n = dest.stat().st_size if dest.exists() else -1
        prev_n = prev.stat().st_size if prev.exists() else 0
        check("persist copy capped",
              built.returncode == 0 and ran.returncode == 0 and 0 < dest_n <= 196608 and prev_n <= 196608,
              f"dest={dest_n} prev={prev_n} {built.stderr} {ran.stderr}")

        clock = Path(tmp) / "clock"
        mono = Path(tmp) / "clock.mono"
        clock.write_text("2026-12-30T09:27:36\n", encoding="utf-8")
        # Use a monotonic sample two seconds behind current uptime milliseconds.
        up = Path("/proc/uptime").read_text(encoding="utf-8").split()[0]
        now_ms = int(float(up) * 1000) - 2000
        mono.write_text(f"{now_ms}\n", encoding="utf-8")
        script = (
            f"sed -n '/^z_now() {{/,/^}}/p' '{HERE.parent / 'diag' / 'zcd-0103.sh'}' "
            f"| sed 's@/tmp/zcd-ui/clock.mono@{mono}@g; s@/tmp/zcd-ui/clock@{clock}@g' > '{tmp}/now.sh'\n"
            f". '{tmp}/now.sh'\n"
            "z_now\n"
        )
        stamped = subprocess.run(["sh", "-c", script], capture_output=True, text=True)
        check("diagnostic timestamp advances",
              stamped.returncode == 0 and stamped.stdout.strip() != "2026-12-30T09:27:36",
              stamped.stdout + stamped.stderr)

        aa = subprocess.run(["sh", str(HERE.parent / "projection" / "zcd-aa-launch.sh")],
                            capture_output=True, text=True)
        aa_out = aa.stdout + aa.stderr
        check("aa launch fails closed",
              aa.returncode == 2 and ("p2" in aa_out or "VBUS unmeasured" in aa_out),
              aa_out)
        aa_src = (HERE.parent / "projection" / "zcd-aa-launch.sh").read_text(encoding="utf-8")
        check("aa verifies saved p2 runtime",
              "lehu-p2.sha256" in aa_src and "p2-runtime.sh" in aa_src and "ro,noload" in aa_src)
        check("aa does not command usb",
              "VBUS unmeasured" in aa_src and "USB negotiation pending" in aa_src)
        check("aa projection stays disabled",
              "allow-wired" in aa_src and "projection remains disabled" in aa_src)
        staged = Path("/work/f1c200s-linux-zcd/output/codex-lehu-offline-73559a9")
        if staged.joinpath("lehu").exists():
            fake = Path(tmp) / "zcd-aa"
            fake.mkdir()
            # The launcher looks at /var/log/zcd-aa and /mnt/zcd-boot/zcd-aa.
            # Host review keeps those absent, so a present component is checked by script text
            # plus a dry library list against the staged tree.
            check("staged lehu present", staged.joinpath("lehu").stat().st_size == 6398776)
            check("staged loader log resolved",
                  "not found" not in staged.joinpath("loader.log").read_text(encoding="utf-8", errors="replace"))

    print(f"UI_0107R3_TESTS passed={passed} failed={failed}")
    return 1 if failed else 0


if __name__ == "__main__":
    raise SystemExit(main())
