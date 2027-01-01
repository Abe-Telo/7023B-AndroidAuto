#!/bin/sh
# Run in an isolated container with ARM binfmt.
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cc -Wall -Werror -O2 -DZCD_AA_FIXTURE test-session.c -o "$tmp/host"
"$tmp/host"
ccarm=${ARM_CC:-/work/f1c200s-linux-zcd/output/host/bin/arm-buildroot-linux-gnueabi-gcc}
if [ ! -x "$ccarm" ]; then
	ccarm=/host/bin/arm-buildroot-linux-gnueabi-gcc
fi
"$ccarm" -O2 -Wall -Werror -static test-session.c -o "$tmp/arm"
chroot "$tmp" /arm
"$ccarm" -O2 -Wall -Werror -static -DZCD_AA_FIXTURE test-session.c -o "$tmp/fixtures"
chroot "$tmp" /fixtures
