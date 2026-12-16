#!/bin/bash
set -eu
cd /src
apt-get update -qq
apt-get install -y -qq gcc-arm-linux-gnueabi >/dev/null
arm-linux-gnueabi-gcc -marm -mcpu=arm926ej-s -ffreestanding -fno-builtin \
  -fno-stack-protector -fno-pic -fno-pie -Os -Wall -Wextra -nostdlib -nostartfiles \
  -Wl,-T,/src/link.ld -Wl,--no-undefined -Wl,--build-id=none -Wl,-no-pie \
  start.S load.c -o load.elf
arm-linux-gnueabi-objcopy -O binary load.elf load.bin
arm-linux-gnueabi-nm -n load.elf > load.nm
ls -l load.bin
head -n 5 load.nm
