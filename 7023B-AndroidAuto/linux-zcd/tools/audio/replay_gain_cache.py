"""Run pinned factory ARM gain fragments on simulated memory in an offline ARM Linux runner."""
from pathlib import Path
from tempfile import TemporaryDirectory
import argparse
import subprocess
import re

from audit_normal_gain import factory, default_mapping
from audit_factory_audio import verified, codec_db, check
from audit_factory_startup import expand
from audit_codec_start import inspect

# Preserve PC-relative branches. Omitted code is zero filled. No factory system
# calls, device pointers, driver allocation or hardware access in the harness.
ASM = r"""
.arm
.section .text.gain,"ax"
.macro block first,last
.org \first
.incbin "audio.bin",\first,\last-\first
.endm
block 0x59c,0x774
block 0x814,0x828
block 0x840,0x898
block 0x8b8,0x8d8
block 0x8e4,0x924
.org 0x98c
.word limits,0,cache_ptr
block 0x11c4,0x1254
block 0x1288,0x132c
.org 0x1978
.word iface_ptr
.org 0x1c34
mov r0,#0
bx lr
.org 0x1c60
bx lr
.org 0x2cf0
.global seed
seed:
push {r4,lr}
nop
block 0x2cf8,0x2d0c
pop {r4,pc}
.org 0x38d8
.global override
override:
push {r4,r5,r9,lr}
mov r5,r0
ldr r9,[pc,#48]
block 0x38e4,0x3908
pop {r4,r5,r9,pc}
.org 0x3918
.word cache_ptr
.org 0x4324
.global play
play:
push {r4,r10,r11,lr}
ldr r10, [pc,#24]
mov r0,#1
bl start
block 0x4334,0x4344
pop {r4,r10,r11,pc}
.word cache_ptr
.org 0x693c
.global init_tail
init_tail:
push {r3,r4,r5,lr}
ldr r5,=codec
ldr r4,[r5,#4]
add r4,r4,#32
str r0,[sp]
block 0x6950,0x6a10
.ltorg
.org 0x6b14
.word misc,0,codec
.org 0x6c0c
.global setup
setup:
block 0x6c0c,0x6c20
block 0x6cf8,0x6dc4
.org 0x6f18
start:
block 0x6f18,0x6f30
block 0x6f54,0x7008
block 0x795c,0x797c
block 0x7a28,0x7a3c
block 0x7a60,0x7a84
block 0x7af0,0x7bb8
.org 0x8c60
bx lr
.org 0xb6e8
bx lr
.org 0xd284
bx lr
.data
.balign 4
limits: .word 0,0,30,59
misc: .space 16
codec: .word 0,regs,0
.global regs,cache,set_gain
regs: .space 256
cache_ptr: .word cache
cache: .space 204
iface_ptr: .word iface
iface: .word 0x100
.space 92
.word setter,getter
.section .text.gain
.set setter,seed-0x2cf0+0x814
.set getter,seed-0x2cf0+0x8c8
.set set_gain,seed-0x2cf0+0x11c4
.section .note.GNU-stack,"",%progbits
"""

C = r"""
#include <assert.h>
#include <stdio.h>
extern unsigned regs[],cache[];
extern int init_tail(unsigned),setup(int),seed(void),play(void),set_gain(int,int),override(int);
int main(int argc,char **argv) {
    unsigned method=argc>1;
    cache[5]=15;
    regs[0]=0x2b000;
    regs[8]=0xe00000;
    assert(init_tail(method)==0 && (regs[8]&63)==59);
    assert(setup(1)==0 && (regs[8]&63)==59 && !(regs[0]&0x3f000));
    seed();
    assert(cache[5]==30);
    regs[8]=(regs[8]&~63u)|20;
    assert(play()==0 && (regs[8]&63)==59);
    assert(regs[8]==(method ? 0xcc06863b : 0xcce6863b));
    printf("method=%u seed=%u play=%08x DPC=%08x\n",method,cache[5],regs[8],regs[0]);
    assert(override(20)==20 && cache[5]==20);
    regs[8]|=63;
    assert(play()==0 && (regs[8]&63)==39);
    assert(override(57)==57 && cache[5]==57);
    assert(play()==0 && (regs[8]&63)==59);
    for(int i=0;i<=60;i++) {
        assert(set_gain(1,i)==0);
        unsigned hp=regs[8]&63;
        seed();
        printf("%d %u %u\n",i,hp,cache[5]);
    }
}
"""


def replay(spi, root, cc, runner):
    factory(spi, root)
    a = expand(spi[148480+3751684:][:0x6963], 0xff7c,
               "ff0d51a5b9891eda0d31a908f86c4c947d432f130ea4543be6db620a75602550")
    inspect(a)
    with TemporaryDirectory() as d:
        p = Path(d)
        (p/"audio.bin").write_bytes(a)
        (p/"gain.S").write_text(ASM)
        (p/"main.c").write_text(C)
        subprocess.run([cc, "-static", "-marm", "gain.S", "main.c", "-o", "probe"],
                       cwd=d, check=True, timeout=60)
        for args in ([],["method1"]):
            lines = subprocess.check_output([*runner, "./probe", *args], cwd=d, text=True, timeout=6).splitlines()
            print(lines[0])
            check(len(lines)==62, "incomplete replay")
            for i, line in enumerate(lines[1:]):
                check(list(map(int,line.split())) == [i,default_mapping(i),min(i,30)], line)


def compare(log):
    runs = log.split(b"REGISTER readback OM_DACA=")[1:]
    check(len(runs)==8, "0105R2 readback count")
    rows = []
    for run in runs:
        check(int(run.split()[0],16)==0xcc068614, "initial method 1")
        active = re.findall(rb"REGISTER first-running DAC_DPC=(0x\w+) OM_DACA=(0x\w+) pcm_playback=ACTIVE",run)
        row = re.findall(rb"MIXER VERIFIED test=(\w+) DAC_DPC=(0x\w+) OM_DACA=(0x\w+)",run)
        check(len(row)==1 and active==[row[0][1:]], "active sample mismatch")
        rows.extend(row)
    check(len({r[0] for r in rows})==8, "0105R2 coverage")
    direct = 0
    for name, dpc, om in rows:
        dpc, om = int(dpc,16), int(om,16)
        check((dpc >> 12 & 63, om & 63)==(43,20), "unexpected gain")
        check(om & 0xe00000 == 0xe00000, "HPCOM supplies")
        if name==b"a_mixer":
            check(om & 0xff1f9f00 == 0xff028200, "mixer")
        else:
            direct += 1
            check(round(sum(codec_db(dpc,om)),2)==-92.88, "direct gain")
    check(direct==7, "direct count")
    print("0105R2 7 direct, 1 mixer. Nominal direct gain difference %.2f dB" %
          (sum(codec_db(0x80000000,0xcc00803b))-sum(codec_db(dpc,0xcc008014))))


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    for name in ("spi","extracted","log"):
        parser.add_argument(name,type=Path)
    parser.add_argument("--cc",required=True)
    parser.add_argument("--runner",nargs="*",default=[])
    args=parser.parse_args()
    replay(verified(args.spi,"0d7c0ed946a45433d37e6fbcc2268e76f07bda5f5859cd3f7415b1dc61121498"),
           args.extracted,args.cc,args.runner)
    compare(verified(args.log,"cd6d9e7623f645c390a024e996544c63abc9b6fa7411227fb090dc9856ae0109"))
    print("GAIN_CACHE_REPLAY_OK")
