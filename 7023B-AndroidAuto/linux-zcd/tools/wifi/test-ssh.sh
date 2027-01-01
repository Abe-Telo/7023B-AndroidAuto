#!/bin/bash
# Isolated Linux container only, --network none. RAM and target are local copies.
set -euo pipefail
[[ $(ls /sys/class/net) == lo && -f /.dockerenv && $# == 2 ]] || exit 2
d=$(mktemp -d)
cleanup() { if [[ -n ${pid:-} ]]; then kill "$pid" 2>/dev/null || true; wait "$pid" || true; fi; rm -rf "$d"; }
trap cleanup EXIT
root=$d/root
mkdir -p "$root"
gzip -dc "$1" | (cd "$root"; cpio -id --quiet)
cp -L "$2/usr/sbin/dropbear" "$2/usr/bin/dropbearkey" "$root/bin/"
cp -L "$2/lib/libcrypt.so.2" "$root/lib/"
mkdir -p "$root"/{etc/dropbear,home/diag/.ssh,var/run,dev}
touch "$root/dev/null"
printf 'root:x:0:0:root:/root:/bin/sh\ndiag:x:1001:1001:Diagnostics:/home/diag:/bin/sh\n' >"$root/etc/passwd"
printf 'root:x:0:\ndiag:x:1001:\n' >"$root/etc/group"
echo /bin/sh >"$root/etc/shells"
for k in client wrong; do ssh-keygen -q -N '' -t ed25519 -f "$d/$k"; done
cp "$d/client.pub" "$root/home/diag/.ssh/authorized_keys"
chmod 700 "$root/home/diag/.ssh"
chown -R 1001:1001 "$root/home/diag"
chroot "$root" /bin/dropbearkey -t ed25519 -f /etc/dropbear/host |
 awk '/^ssh-ed25519 /{print "[127.0.0.1]:2222",$1,$2}' >"$d/known"
chroot "$root" /bin/dropbear -F -E -s -w -j -k -G diag -r /etc/dropbear/host \
 -p 127.0.0.1:2222 -c '/bin/busybox id' 2>"$d/server" &
pid=$!
sleep 1
probe() {
 timeout 8 ssh -F /dev/null -T -o UserKnownHostsFile="$d/known" -o StrictHostKeyChecking=yes \
 -o IdentitiesOnly=yes -o BatchMode=yes -i "$d/$1" -p 2222 "$2@127.0.0.1" echo UNRESTRICTED
}
probe client diag | grep '^uid=1001(diag)'
for args in 'wrong diag' 'client root'; do
 if probe $args >"$d/log" 2>&1; then exit 1; fi
 grep -q 'Permission denied' "$d/log"
done
echo ARM_SSH_LOCAL_OK
