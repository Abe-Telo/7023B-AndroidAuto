#!/usr/bin/env python3
"""Pack early /etc art and splash after the parent directory entries."""
import re
import stat
import subprocess
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
BOOT = (HERE.parent / "build-0103-initramfs.sh").read_text(encoding="utf-8").replace("\r\n", "\n")
BUILD = (HERE.parent / "wifi" / "build-0109.sh").read_text(encoding="utf-8").replace("\r\n", "\n")


def names_in(blob):
    off = 0
    out = []
    while off + 110 <= len(blob):
        if blob[off:off + 6] != b"070701":
            break
        namesize = int(blob[off + 94:off + 102], 16)
        filesize = int(blob[off + 54:off + 62], 16)
        nlink = int(blob[off + 38:off + 46], 16)
        mode = int(blob[off + 14:off + 22], 16)
        name = blob[off + 110:off + 110 + namesize - 1].decode()
        data_off = (off + 110 + namesize + 3) & ~3
        data = blob[data_off:data_off + filesize]
        out.append((name, filesize, nlink, mode, data))
        off = (data_off + filesize + 3) & ~3
        if name == "TRAILER!!!":
            break
    return out


def pack_block(text):
    match = re.search(r"\{\n\techo \.\n[\s\S]*?\n\}", text)
    assert match, "builder pack listing missing"
    block = match.group(0)
    assert "echo ./etc" in block and "highlander-fallback.zrgb" in block, block
    return block


def kernel_unpack(entries, root):
    """Linux do_name opens regular files without creating missing parents."""
    errors = []
    for name, filesize, nlink, mode, data in entries:
        if name == "TRAILER!!!":
            break
        rel = name[2:] if name.startswith("./") else name
        if rel in ("", "."):
            continue
        path = root / rel
        kind = stat.S_IFMT(mode)
        if not path.parent.is_dir():
            errors.append("ENOENT " + name)
            continue
        if kind == stat.S_IFDIR:
            path.mkdir(exist_ok=True)
        elif kind == stat.S_IFREG:
            path.write_bytes(data)
        elif kind == stat.S_IFLNK:
            if path.exists() or path.is_symlink():
                path.unlink()
            path.symlink_to(data.decode())
    return errors


def pack_from_builder(block, tree):
    script = "set -euo pipefail\ncd \"$1\"\n" + block + " | cpio -o -H newc --quiet"
    return subprocess.check_output(["bash", "-c", script, "pack", str(tree)])


def assert_builder_order(names):
    names = [n[2:] if n.startswith("./") else n for n in names]
    assert names[0] == ".", names[:6]
    assert "etc" in names, names[:6]
    assert names.index("etc") < names.index("etc/highlander-fallback.zrgb"), names[:6]
    assert names.index("etc") < names.index("etc/toyota-fallback.zsp"), names[:6]
    assert names.index("etc/highlander-fallback.zrgb") < 8, names[:8]
    assert names.index("etc/toyota-fallback.zsp") < 8, names[:8]


def main():
    assert "ln \"$root/usr/share/zcd/highlander.zrgb\"" not in BUILD
    assert "cp \"$root/usr/share/zcd/highlander.zrgb\" \"$root/etc/highlander-fallback.zrgb\"" in BUILD
    assert "echo ." in BUILD and "echo ./etc" in BUILD
    assert "echo ./etc/highlander-fallback.zrgb" in BUILD
    assert "echo ." in BOOT and "[ -d etc ] && echo ./etc" in BOOT
    assert "echo ./etc/toyota-fallback.zsp" in BOOT
    art = b"ZRGB" + b"\x02\x00\x02\x00" + b"\x00" * 8 + b"\x11" * 12
    splash = b"ZSP1" + b"\x00" * 20
    with tempfile.TemporaryDirectory() as tmp:
        tree = Path(tmp) / "tree"
        (tree / "etc").mkdir(parents=True)
        (tree / "usr").mkdir()
        (tree / "etc/highlander-fallback.zrgb").write_bytes(art)
        (tree / "etc/toyota-fallback.zsp").write_bytes(splash)
        for label, block in (("0109", pack_block(BUILD)), ("0103", pack_block(BOOT))):
            blob = pack_from_builder(block, tree)
            entries = names_in(blob)
            names = [n for n, *_ in entries]
            assert_builder_order(names)
            root = Path(tmp) / ("root-" + label)
            root.mkdir()
            errors = kernel_unpack(entries, root)
            assert not errors, (label, errors)
            assert (root / "etc/highlander-fallback.zrgb").read_bytes() == art
            assert (root / "etc/toyota-fallback.zsp").read_bytes() == splash
            gnu = Path(tmp) / ("gnu-" + label)
            gnu.mkdir()
            archive = Path(tmp) / (label + ".cpio")
            archive.write_bytes(blob)
            subprocess.check_call(["cpio", "-id", "--quiet"], cwd=gnu, stdin=archive.open("rb"))
            assert (gnu / "etc/highlander-fallback.zrgb").read_bytes() == art
    print("ART_PACK_EARLY_OK")


if __name__ == "__main__":
    main()
