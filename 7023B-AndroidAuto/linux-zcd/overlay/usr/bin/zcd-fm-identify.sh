#!/bin/sh
# FM identify reads for ZCD7106.
# Factory fm.drv uses TWI0 slave 0x10 and random 8-bit registers.
# i2cget writes the register number, then reads. That matches the factory
# read helper. This script does not write tuner configuration values.

echo "fm identify slave=0x10"
if [ "${ZCD_HOST_TEST:-0}" = 1 ]; then
	echo "fm identify host-test"
	exit 0
fi
if [ ! -e /dev/i2c-0 ]; then
	echo "i2c-0 missing"
	exit 1
fi
for _reg in 0x00 0x06 0x07 0x0a 0x14 0x1b; do
	echo "i2cget -y 0 0x10 $_reg"
	i2cget -y 0 0x10 "$_reg" || echo "i2cget $_reg failed"
done
echo "note: register values identify the tuner class. They are not a chip photo."
exit 0
