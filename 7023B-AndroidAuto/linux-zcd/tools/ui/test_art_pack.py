#!/usr/bin/env python3
"""Pack early /etc art and splash as real files. Truncated unpack must keep them."""
import os
import stat
import struct
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
BOOT = (HERE.parent / "build-0103-initramfs.sh").read_text(encoding="utf-8")
BUILD = (HERE.parent / "wifi" / "build-0109.sh").read_text(encoding="utf-8")


def newc_entry(name, data, mode, ino, nlink=1):
    namesize = len(name) + 1
    hdr = (
        b"070701"
        + f"{ino:08x}{mode:08x}{0:08x}{0:08x}{nlink:08x}{0:08x}".encode()
        + f"{len(data):08x}{0:08x}{0:08x}{0:08x}{0:08x}{namesize:08x}{0:08x}".encode()
    )
    blob = hdr + name.encode() + b"\0"
    blob += b"\0" * ((4 - (len(blob) % 4)) % 4)
    blob += data
    blob += b"\0" * ((4 - (len(blob) % 4)) % 4)
    return blob


def names_in(blob):
    off = 0
    out = []
    while off + 110 <= len(blob):
        if blob[off:off + 6] != b"070701":
            break
        namesize = int(blob[off + 94:off + 102], 16)
        filesize = int(blob[off + 54:off + 62], 16)
        nlink = int(blob[off + 38:off + 46], 16)
        name = blob[off + 110:off + 110 + namesize - 1].decode()
        out.append((name, filesize, nlink))
        off = (off + 110 + namesize + 3) & ~3
        off = (off + filesize + 3) & ~3
        if name == "TRAILER!!!":
            break
    return out


def main():
    assert "ln \"$root/usr/share/zcd/highlander.zrgb\"" not in BUILD
    assert "cp \"$root/usr/share/zcd/highlander.zrgb\" \"$root/etc/highlander-fallback.zrgb\"" in BUILD
    assert "echo ./etc/highlander-fallback.zrgb" in BUILD
    assert "echo ./etc/toyota-fallback.zsp" in BOOT
    art = b"ZRGB" + b"\x02\x00\x02\x00" + b"\x00" * 8 + b"\x11" * 12
    splash = b"ZSP1" + b"\x00" * 20
    blob = b"".join([
        newc_entry(".", b"", stat.S_IFDIR | 0o755, 1, 2),
        newc_entry("etc", b"", stat.S_IFDIR | 0o755, 2, 2),
        newc_entry("etc/highlander-fallback.zrgb", art, stat.S_IFREG | 0o644, 3),
        newc_entry("etc/toyota-fallback.zsp", splash, stat.S_IFREG | 0o644, 4),
        newc_entry("usr", b"", stat.S_IFDIR | 0o755, 5, 2),
        newc_entry("TRAILER!!!", b"", 0, 0),
    ])
    entries = names_in(blob)
    names = [n for n, _, _ in entries]
    assert names.index("etc/highlander-fallback.zrgb") < names.index("usr")
    assert entries[2][1] == len(art) and entries[2][2] == 1
    with tempfile.TemporaryDirectory() as tmp:
        archive = Path(tmp) / "early.cpio"
        archive.write_bytes(blob)
        cut = Path(tmp) / "cut.cpio"
        # Keep the /etc files and drop later names, matching a late unpack stop.
        usr_at = None
        off = 0
        while off + 110 <= len(blob):
            namesize = int(blob[off + 94:off + 102], 16)
            filesize = int(blob[off + 54:off + 62], 16)
            name = blob[off + 110:off + 110 + namesize - 1].decode()
            if name == "usr":
                usr_at = off
                break
            off = (off + 110 + namesize + 3) & ~3
            off = (off + filesize + 3) & ~3
        assert usr_at is not None
        cut.write_bytes(blob[:usr_at] + newc_entry("TRAILER!!!", b"", 0, 0))
        root = Path(tmp) / "root"
        root.mkdir()
        subprocess.check_call(["cpio", "-id", "--quiet"], cwd=root, stdin=cut.open("rb"))
        got = (root / "etc/highlander-fallback.zrgb").read_bytes()
        assert got == art, len(got)
        assert (root / "etc/toyota-fallback.zsp").read_bytes() == splash
        assert not (root / "usr").exists()
    print("ART_PACK_EARLY_OK")


if __name__ == "__main__":
    main()
