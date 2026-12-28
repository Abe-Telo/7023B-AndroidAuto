"""Check named Bluetooth UI paths against the owner's original SPI, offline."""
import sys
from hashlib import sha256
from pathlib import Path

from audit_uart_inventory import SPI, module, require, word


def check(spi):
    require(sha256(spi).hexdigest() == SPI, "wrong SPI")
    fs = spi[0x24400:]
    a, _ = module(fs, 0x438, b"app_root.axf", "8b6774dab9d556d66580d483aeeb7568a9c935ec87c2d275cec2b6bf5acfa34b")
    d, _ = module(fs, 0x1228, b"desktop.mod", "9f83faa2c0c6285670398fbc1518979a8b0062203e31a862b6518425aa6fa1ce")
    t = spi[0x277f54:0x277f54+1311536]
    lang = spi[0x221e14:0x221e14+352576]
    names = {int.from_bytes(t[i-2:i], "little"): t[i:i+52].split(b"\0")[0]
             for i in range(0x54, 0x54+707*64, 64)}
    labels = {word(lang, i) >> 16: lang[word(lang, i+4):][:64].split(b"\0")[0]
              for i in range(0x6094, 0x61a8, 12)}

    def branch(buf, pc, target, opcode=0xeb):
        require(word(buf, pc) == (opcode << 24 | ((target-pc-8)//4 & 0xffffff)), hex(pc))

    def wrapper(site, slot, pc, cmd):
        require(word(a, site) == 0xe5910000+slot and word(a, site+4) == 0xe12fff30, hex(site))
        toggle = cmd == 0x88
        require(word(d, slot) == 0xe1f00000+pc-(44 if toggle else 16), hex(slot))
        mov = 0xe3a00000 if toggle else 0x13a00000
        require(word(d, pc-4) == mov+0x1000 and word(d, pc) == mov+cmd, hex(pc))
        branch(d, pc+4, 0xd00c, 0xeb if toggle else 0x1a)

    for row in """
179ec 43 MUSIC_PREV 179fc 6c4 8bb8 8b
17afc 45 MUSIC_PLAY_PAUSE 17b20 6bc 8b54 88
17afc 45 MUSIC_PLAY_PAUSE 17b44 6c0 8b94 88
17a68 47 MUSIC_NEXT 17a78 6c8 8bd8 8a
17bb0 50 CALL_IN_ANSWER 17be0 684 8984 87
17c4c 52 CALL_IN_HANGUP 17c7c 68c 89c4 86
17c4c 52 CALL_IN_HANGUP 17cac 688 89a4 85
16180 30 CALL_HANGUP 161b0 688 89a4 85
1621c 32 CALL_SWITCH 1623c 69c 8a44 93
16108 28 CALL_ANSWER
17198 0 Get_book 171d4 6a4 8a84 90
17404 3 Get_record 174b0 6ac 8ac4 91
17404 3 Get_record 174d0 6b0 8ae4 91
17404 3 Get_record 174f0 6b4 8b04 91
""".strip().splitlines():
        p, index, name, *args = row.split()
        pc, idx = int(p, 16), int(index)
        art = idx >= 28
        require(word(a, pc) == 0xe3a01000+idx, p)
        branch(a, pc+8, 0x100f8 if art else 0x10174)
        table = word(a, 0x10e48 if art else 0x10e58)
        key = word(a, table+4*idx)
        actual = (names if art else labels).get(key)
        expected = "BT_"+name+"_BMP" if art else name.replace("_", " ")
        require(actual == expected.encode(), (row, key, actual))
        if args:
            wrapper(*(int(x, 16) for x in args))
        else:
            branch(a, 0x16118, 0x127c0)
            wrapper(0x127f4, 0x698, 0x89e4, 0x8f)
    for site in (0x1ad4c, 0x1ae80):
        wrapper(site, 0x6a8, 0x8aa4, 0x92)
    for site in (0x12804, 0x12828):
        require(word(a, site) == 0xe5901690 and word(a, site+8) == 0xe12fff31, "dial")
    require(word(d, 0x690) == 0xe1f089f4 and word(d, 0x8a04) == 0x13a0008d, "dial wrapper")
    branch(d, 0x8a08, 0xd00c, 0x1a)
    require(word(a, 0x12864) == 0xe5901694 and word(d, 0x694) == 0xe1f08a14, "keypad slot")
    require(word(d, 0x8a24) == 0x13a0008c, "keypad command")
    branch(d, 0x8a28, 0xd00c, 0x1a)
    require(word(a, 0x1646c) == 0xe3500007 and word(a, 0x16930) == 0x000c9f54, "keypad panel")
    for i, label in enumerate(("No Connection", "Sleep", "Connection", "Play", "Call In",
                               "Call Out", "Speaking", "NO.", "Mute", "Mute Off")):
        require(labels[word(a, word(a, 0x15828)+4*i)] == label.encode(), label)
    for i, label in enumerate(("Dialed", "Received", "Missed"), 6):
        key = word(a, word(a, 0x10e58)+4*i)
        require(labels[key] == label.encode(), labels[key])
    print("BT_UI_OK")


if __name__ == "__main__":
    check(Path(sys.argv[1]).read_bytes())
