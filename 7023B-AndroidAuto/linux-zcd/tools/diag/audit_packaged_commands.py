"""Compare diagnostic script commands with the packaged BusyBox applets."""
from pathlib import Path
import re
import sys

ROOT = Path(__file__).resolve().parents[2]
SCRIPTS = [
    ROOT / "tools/diag/zcd-menu.sh",
    ROOT / "tools/diag/zcd-audio-func.sh",
    ROOT / "tools/diag/zcd-audio-listen.sh",
    ROOT / "tools/diag/zcd-camera-preview.sh",
    ROOT / "tools/diag/zcd-reverse-watch.sh",
    ROOT / "overlay/usr/bin/zcd-fm-test.sh",
    ROOT / "rootfs-overlay/usr/bin/zcd-fm-test.sh",
]
APPLETS = {
    "mount", "umount", "sync", "mkdir", "cat", "ls", "grep", "dd", "od",
    "sleep", "echo", "cp", "date", "cut", "head", "awk", "cksum", "dmesg",
    "tee", "chmod", "rm", "mv", "wc", "tr", "sed", "uname", "devmem",
    "printf", "kill", "touch", "usleep", "tail", "dirname", "basename",
    "stat", "readlink", "insmod", "lsmod", "rmmod", "modprobe",
    "i2cget", "i2cset", "i2cdump", "i2cdetect", "sh", "busybox",
}
BUILTINS = {
    "cd", "exit", "return", "shift", "set", "unset", "export", "local",
    "eval", "exec", "wait", "trap", "read", "true", "false", "test",
    "break", "continue", ":", ".", "source", "alias", "type", "hash",
    "command", "builtin", "ulimit", "umask", "times", "pwd",
}
HELPERS = {
    "tinymix", "tinyplay", "zcd-play", "zcd-aux", "zcd-aux.bin", "zcd-fm",
    "zcd-fm.bin", "zcd-reg", "zcd-pcm-snap", "zcd-fb-menu", "zcd-touch-choice",
    "zcd-input-watch", "zcd-mcu-svc", "zcd-mcu-parse", "zcd-uart-listen",
    "zcd-uart-map", "zcd-cam-preview",
}
TOKEN = re.compile(r"(?:^|[|&;]|\$\(|`|\bthen\b|\bdo\b|\belse\b)\s*([A-Za-z_][A-Za-z0-9_.+-]*)")


def commands(text):
    found = set()
    for raw in text.splitlines():
        line = raw.split("#", 1)[0]
        for match in TOKEN.finditer(line):
            found.add(match.group(1))
        if "command -v" in line:
            parts = line.split("command -v", 1)[1].split()
            if parts:
                found.add(parts[0].strip("\"'"))
    return found


def busybox_applets(busybox, qemu="", sysroot=""):
    if qemu:
        import shutil
        qemu = shutil.which(qemu) or qemu
        root = sysroot or str(Path(busybox).resolve().parents[1])
        cmd = [qemu, "-L", root, str(busybox), "--list"]
    else:
        cmd = [str(busybox), "--list"]
    try:
        out = subprocess_list(cmd)
    except (OSError, Exception):
        return None
    return set(out.split())


def subprocess_list(cmd):
    import subprocess
    return subprocess.check_output(cmd, text=True, stderr=subprocess.STDOUT)


def main():
    stage = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    busybox = Path(sys.argv[2]) if len(sys.argv) > 2 else None
    qemu = sys.argv[3] if len(sys.argv) > 3 else ""
    sysroot = sys.argv[4] if len(sys.argv) > 4 else ""
    missing = []
    used = set()
    applets_live = busybox_applets(busybox, qemu, sysroot) if busybox else None
    if busybox is not None and applets_live is None:
        print("BUSYBOX_LIST_FAILED")
        raise SystemExit(1)
    for script in SCRIPTS:
        if not script.is_file():
            continue
        used |= commands(script.read_text(errors="replace"))
    interesting = sorted(
        name for name in used
        if name not in BUILTINS and not name.startswith("ZCD") and name not in HELPERS
        and not name.startswith("_") and name not in {"if", "fi", "for", "while", "case",
                                                     "esac", "in", "done", "elif", "function"}
    )
    print("used_external", " ".join(interesting))
    for name in interesting:
        if name in APPLETS:
            if applets_live is not None and name not in applets_live and name not in {"busybox"}:
                missing.append(name)
            if stage is not None:
                hits = list(stage.rglob(name))
                if not hits:
                    missing.append(name)
            continue
        if name in {"python3", "python"}:
            missing.append(name)
            continue
        # Unknown names may be shell functions defined in the same script.
        defined = False
        for script in SCRIPTS:
            if script.is_file() and re.search(rf"^{re.escape(name)}\(\)", script.read_text(errors="replace"), re.M):
                defined = True
                break
        if not defined and name not in {"log", "screen", "stamp"}:
            # Keep a conservative list of common Unix tools that must be packaged.
            if name in {
                "tail", "head", "grep", "sed", "awk", "tr", "cut", "date", "sleep",
                "stat", "readlink", "cat", "dirname", "basename", "find", "xargs",
                "sort", "uniq", "cmp", "diff", "hexdump", "id", "ps", "killall",
            }:
                missing.append(name)
    if missing:
        print("MISSING", " ".join(sorted(set(missing))))
        raise SystemExit(1)
    print("PACKAGED_COMMANDS_OK")


if __name__ == "__main__":
    main()
