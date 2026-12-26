#!/bin/bash
# Extract 0093 return logs from dumped p2/p3 copies. Does not write the card.
set -eu
P2=/src/output/card-read/p2-0093-return.ext4
P3=/src/output/card-read/p3-0093-return.ext4
OUT=/src/output/card-read/extract-0093-return
REPLAY2=/tmp/p2-0093-return-replay.ext4
REPLAY3=/tmp/p3-0093-return-replay.ext4
rm -rf "$OUT"
mkdir -p "$OUT" /mnt/p2ret /mnt/p3ret
cp "$P2" "$REPLAY2"
cp "$P3" "$REPLAY3"
e2fsck -f -y "$REPLAY2" || true
e2fsck -f -y "$REPLAY3" || true
mount -o loop,ro "$REPLAY2" /mnt/p2ret
mount -o loop,ro "$REPLAY3" /mnt/p3ret
echo "==== p2 boot files ===="
ls -l /mnt/p2ret/boot/zcd-0093.cpio.gz /mnt/p2ret/boot/zcd-0093.flag /mnt/p2ret/boot/zcd-0092.cpio.gz /mnt/p2ret/boot/zcd-0092.flag
sha256sum /mnt/p2ret/boot/zcd-0093.cpio.gz /mnt/p2ret/boot/zcd-0093.flag
cat /mnt/p2ret/boot/zcd-0093.flag
echo "==== p3 listing ===="
find /mnt/p3ret -maxdepth 2 | sort
for rev in ZCD7106-20261223-0089 ZCD7106-20261223-0090 ZCD7106-20261223-0091 ZCD7106-20261224-0092 ZCD7106-20261225-0093; do
	if [ -d /mnt/p3ret/$rev ]; then
		echo "$rev dir present"
		mkdir -p "$OUT/$rev"
		cp -a /mnt/p3ret/$rev/. "$OUT/$rev/"
	else
		echo "$rev dir absent"
	fi
done
if [ -f /mnt/p3ret/messages ]; then
	cp /mnt/p3ret/messages "$OUT/messages"
fi
umount /mnt/p2ret
umount /mnt/p3ret
echo EXTRACT_0093_RETURN_OK
