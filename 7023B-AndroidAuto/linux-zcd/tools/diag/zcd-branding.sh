#!/bin/sh
# Read optional branding. Does not change audio, GPIO, or factory SPI.
CONF=${ZCD_BRANDING:-/etc/zcd-branding.conf}
brand=generic
fallback=generic
if [ -f "$CONF" ]; then
	brand=$(awk -F= '/^brand=/{print $2}' "$CONF")
	fallback=$(awk -F= '/^fallback=/{print $2}' "$CONF")
fi
case "$brand" in
toyota|generic) ;;
*) brand=$fallback ;;
esac
echo "brand=$brand"
echo "fallback=$fallback"
