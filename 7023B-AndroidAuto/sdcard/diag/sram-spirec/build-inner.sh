#!/bin/bash
# Rebuilds the SPI recovery loader and checks the hash code against the backup.
set -eu
cd /src/sdcard/diag/sram-spirec
apt-get update -qq
apt-get install -y -qq gcc-arm-linux-gnueabi gcc qemu-user python3 >/dev/null
gcc -Wall -Wextra -O2 -o /tmp/host-sha host-sha.c
/tmp/host-sha /src/backups/spi-original.bin
arm-linux-gnueabi-gcc -Wall -Wextra -O2 -o /tmp/host-sha-arm host-sha.c
qemu-arm -L /usr/arm-linux-gnueabi /tmp/host-sha-arm /src/backups/spi-original.bin
arm-linux-gnueabi-gcc -marm -mcpu=arm926ej-s -ffreestanding -fno-builtin \
  -fno-stack-protector -fno-pic -fno-pie -Os -Wall -Wextra -nostdlib -nostartfiles \
  -Wl,-T,/src/sdcard/diag/sram-spirec/link.ld -Wl,--no-undefined -Wl,--build-id=none -Wl,-no-pie \
  start.S flash.c -o flash.elf
arm-linux-gnueabi-objcopy -O binary flash.elf flash.bin
arm-linux-gnueabi-nm -n flash.elf > flash.nm
python3 - <<'PY'
import pathlib
nm = pathlib.Path("flash.nm").read_text().splitlines()
syms = {}
for line in nm:
    parts = line.split()
    if len(parts) >= 3:
        syms[parts[-1]] = int(parts[0], 16)
entry = syms.get("flash_entry")
end = syms.get("_end")
if entry != 0x3600:
    raise SystemExit("flash_entry %s" % entry)
if end is None or end > 0x6800:
    raise SystemExit("end %s" % end)
data = pathlib.Path("flash.bin").read_bytes()
if b"ORIGEXT1" not in data:
    raise SystemExit("extent marker missing")
if len(data) > 0x3200:
    raise SystemExit("loader too long %d" % len(data))
print("loader %d entry 0x3600 end 0x%x marker %d" % (len(data), end, data.index(b"ORIGEXT1")))
PY
