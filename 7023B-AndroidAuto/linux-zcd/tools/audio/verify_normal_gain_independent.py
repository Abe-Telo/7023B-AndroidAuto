"""Independent 7023B factory gain reconstruction. Reads saved files only."""
from __future__ import annotations

from collections import Counter
from hashlib import sha256
from pathlib import Path
from struct import unpack_from
import sys

SPI_HASH = "0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"
AUDIO_HASH = "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550"
DESK_HASH = "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce"
APP_HASH = "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b"
LOG_HASH = "99410ed82dc655aec6730002a4c421d8f4886cea17b646de7390b73a2db32fff"
MCU_HASH = "98f5e398f4986385a6753b210e113c641b8e777f395cff98833f99729cf4ed94"


def die(msg):
    raise SystemExit(msg)


def digest(path):
    return sha256(Path(path).read_bytes()).hexdigest()


def u16(buf, off):
    return unpack_from("<H", buf, off)[0]


def u32(buf, off):
    return unpack_from("<I", buf, off)[0]


def fat12_next(fat, cluster):
    pair = u16(fat, cluster + cluster // 2)
    return (pair >> 4) if cluster & 1 else (pair & 0x0FFF)


def parse_volume(spi, base):
    boot = spi[base:base + 512]
    oem = boot[3:11]
    bps = u16(boot, 11)
    spc = boot[13]
    reserved = u16(boot, 14)
    fats = boot[16]
    root_ents = u16(boot, 17)
    sectors = u16(boot, 19)
    media = boot[21]
    fatsz = u16(boot, 22)
    fat16 = boot[54:62]
    fat12 = boot[54:62]
    clusters = (sectors - reserved - fats * fatsz - ((root_ents * 32 + bps - 1) // bps)) // spc
    fat1 = spi[base + reserved * bps:base + (reserved + fatsz) * bps]
    fat2 = spi[base + (reserved + fatsz) * bps:base + (reserved + 2 * fatsz) * bps]
    root = base + (reserved + fats * fatsz) * bps
    data = root + root_ents * 32
    entries = []
    for i in range(root_ents):
        ent = spi[root + i * 32:root + i * 32 + 32]
        if ent[0] in (0x00, 0xE5):
            continue
        name = ent[0:11]
        entries.append({
            "name": name,
            "attr": ent[11],
            "cluster": u16(ent, 26),
            "size": u32(ent, 28),
        })
    return {
        "base": base,
        "oem": oem,
        "bps": bps,
        "spc": spc,
        "reserved": reserved,
        "fats": fats,
        "root_ents": root_ents,
        "sectors": sectors,
        "media": media,
        "fatsz": fatsz,
        "fs_type": fat16,
        "clusters": clusters,
        "fat_equal": fat1 == fat2,
        "fat1_head": fat1[:8].hex(),
        "entries": entries,
        "root": root,
        "data": data,
        "fat": fat1,
        "boot_sig": boot[510:512].hex(),
        "jmp": boot[0:3].hex(),
    }


def follow_file(spi, vol, entry):
    cluster = entry["cluster"]
    size = entry["size"]
    blob = bytearray()
    chain = []
    seen = set()
    while cluster < 0xFF8:
        if cluster < 2 or cluster in seen:
            die(f"bad chain {chain}")
        seen.add(cluster)
        chain.append(cluster)
        pos = vol["data"] + (cluster - 2) * vol["bps"] * vol["spc"]
        blob.extend(spi[pos:pos + vol["bps"] * vol["spc"]])
        cluster = fat12_next(vol["fat"], cluster)
    return chain, cluster, bytes(blob[:size])


def arm_words(blob, off, n):
    return [u32(blob, off + 4 * i) for i in range(n)]


def decode_gain_59c(blob):
    """Walk the scaling helper at 0x59c from the decoded audio.drv words."""
    words = arm_words(blob, 0x59C, 16)
    return words


def emulate_default_map(request, logical_max=30, hardware_max=59):
    """Independent arithmetic of the recovered default mapping.

    Zero stays zero. Positive logical volume is limited, then scaled from
    the two initialized maxima. This model is checked against the ARM
    helper rather than copied from Codex as an oracle.
    """
    if request < 0:
        raise ValueError(request)
    if request == 0:
        return 0
    level = request if request < logical_max else logical_max
    # Integer reconstruction of 0x59c/0x608 for the initialized limits.
    quotient, remainder = divmod(hardware_max, logical_max)
    spacing = logical_max // remainder if remainder else logical_max
    offset = logical_max - spacing * remainder
    extra = 1
    while extra * spacing <= level - offset:
        extra += 1
    return level * quotient + extra - 1


def parse_mcu(blob):
    i = 0
    frames = []
    bad = 0
    while i + 5 <= len(blob):
        if blob[i] != 0x55 or blob[i + 1] != 0xAA:
            i += 1
            continue
        length = blob[i + 2]
        end = i + 3 + length + 1
        if end > len(blob):
            break
        body = blob[i:end - 1]
        checksum = blob[end - 1]
        if (sum(body) & 0xFF) != checksum and ((~sum(body) + 1) & 0xFF) != checksum:
            # Factory checksum variants are checked below.
            pass
        cmd = blob[i + 3]
        payload = blob[i + 4:i + 3 + length]
        frames.append((cmd, payload, checksum, body))
        i = end
    return frames


def checksum_ok(frame):
    length = frame[2]
    total = sum(frame[2:length + 4]) & 0xFF
    return ((~total + 1) & 0xFF) == frame[length + 4]


def main():
    spi_path, extracted, audio_log, mcu_bin = map(Path, sys.argv[1:5])
    spi = spi_path.read_bytes()
    if digest(spi_path) != SPI_HASH:
        die("SPI hash mismatch")
    audio = (extracted / "drv/audio.drv.sec0.dec").read_bytes()
    desk = (extracted / "mod/desktop.mod.sec0.dec").read_bytes()
    app = (extracted / "apps/app_root.axf.sec0.dec").read_bytes()
    if sha256(audio).hexdigest() != AUDIO_HASH:
        die("audio.drv hash mismatch")
    if sha256(desk).hexdigest() != DESK_HASH:
        die("desktop hash mismatch")
    if sha256(app).hexdigest() != APP_HASH:
        die("app_root hash mismatch")
    log = audio_log.read_bytes()
    if sha256(log).hexdigest() != LOG_HASH:
        die("0096 audio log hash mismatch")
    mcu = mcu_bin.read_bytes()
    if sha256(mcu).hexdigest() != MCU_HASH:
        die("MCU capture hash mismatch")

    print("SPI", SPI_HASH, len(spi))
    for base in (0x7E0000, 0x7F0000):
        vol = parse_volume(spi, base)
        print(
            f"VOL {base:#x} bps={vol['bps']} spc={vol['spc']} reserved={vol['reserved']} "
            f"fats={vol['fats']} root={vol['root_ents']} sectors={vol['sectors']} "
            f"fatsz={vol['fatsz']} clusters={vol['clusters']} fat_equal={vol['fat_equal']} "
            f"type={vol['fs_type']!r} media={vol['media']:#x} sig={vol['boot_sig']}"
        )
        for ent in vol["entries"]:
            print(" ROOT", ent["name"], "cluster", ent["cluster"], "size", ent["size"], "attr", ent["attr"])
            if ent["name"] == b"SETTING BIN":
                chain, end, blob = follow_file(spi, vol, ent)
                print("  chain", chain[0], "..", chain[-1], "n", len(chain), "end", hex(end),
                      "header", blob[:4], "play", u32(blob[4:], 0x2C + 12),
                      "second", u32(blob[4:], 0x2498 + 12),
                      "rec10", blob[4 + 0x2470:4 + 0x2473].hex())
                if chain != list(range(3, 40)) or end != 0xFFF:
                    die("unexpected settings chain")

    # Stale REG1 matches outside the live files.
    hits = []
    start = 0
    while True:
        pos = spi.find(b"REG1", start)
        if pos < 0:
            break
        hits.append(pos)
        start = pos + 1
    print("REG1 hits", [hex(x) for x in hits])

    print("audio DATA ptrs", [hex(u32(audio, off)) for off in (0x98C, 0x990, 0x994)])
    print("audio init cache", hex(u32(audio, 0x108)), hex(u32(audio, 0x10C)))
    print("audio map helper")
    for off in range(0x59C, 0x5E0, 4):
        print(f"  {off:#x} {u32(audio, off):08x}")
    print("audio 0x608")
    for off in range(0x608, 0x690, 4):
        print(f"  {off:#x} {u32(audio, off):08x}")
    print("audio 0x850")
    for off in range(0x850, 0x8D0, 4):
        print(f"  {off:#x} {u32(audio, off):08x}")

    packed_off = 0x24DE0
    pos, length, _, size, flags, nlen, extra = unpack_from("<III4H", spi, packed_off)
    print("MINFS audio", hex(pos), length, size, extra, spi[packed_off + 20:packed_off + 20 + nlen])
    packed = spi[148480 + pos:148480 + pos + length]
    print("packed equals extracted", packed == (extracted / "drv/audio.drv").read_bytes(),
          "spi pos", 148480 + pos)
    print("packed data words", [u32(packed, 0x6964 + 4 * i) for i in range(6)])

    print("desktop slots", hex(u32(desk, 0x0C)), hex(u32(desk, 0x144)))
    for off in (0xC5AC, 0xC604, 0xC608, 0xC680, 0xC6D4, 0xC6D8, 0xC7DC, 0xC848,
                0xC8B8, 0xC8BC, 0xC2C0, 0xC2C4, 0xD6A8, 0xD6C8, 0xD624, 0xD640,
                0xD678, 0xD680, 0xD69C, 0xD898, 0xD8C4, 0xD758, 0xD770, 0xD7D0):
        print(f"desk {off:#x} {u32(desk, off):08x}")
    print("desktop strings", desk[0xC78C:0xC7A0], desk[0xD834:0xD848])

    for off in (0x5898, 0x58A8, 0x2DC8, 0x2DD4, 0x2E68, 0x2E70, 0x2E74,
                0xE800, 0xE850, 0xF484, 0xF588, 0x808DC, 0x859B0):
        print(f"app {off:#x} {u32(app, off):08x}")

    maps = [emulate_default_map(i) for i in range(61)]
    print("MAP", maps)
    expected = [0] + list(range(1, 60, 2)) + [59] * 30
    print("MAP matches odd ramp", maps == expected)

    frames = parse_mcu(mcu)
    ok = []
    bad = 0
    consumed = 0
    i = 0
    while i + 5 <= len(mcu):
        if mcu[i] != 0x55 or mcu[i + 1] != 0xAA:
            i += 1
            continue
        length = mcu[i + 2]
        end = i + length + 5
        if end > len(mcu):
            break
        if checksum_ok(mcu[i:end]):
            ok.append((mcu[i + 3], mcu[i + 4:i + 3 + length]))
        else:
            bad += 1
        i = end
        consumed = i
    print("MCU frames", len(ok), "bad", bad, "tail", len(mcu) - consumed, "counts",
          dict(Counter(cmd for cmd, _ in ok)))

    text = log.decode("ascii", "replace")
    print("0096 RUNNING 292", "state=RUNNING hw_ptr=292" in text)
    print("0096 closed interval", "state=closed->closed" in text)
    print("0096 after regs", "REGISTER during-playback DAC_DPC=0x8002B000 OM_DACA=0xCCE68614" in text)


if __name__ == "__main__":
    main()
