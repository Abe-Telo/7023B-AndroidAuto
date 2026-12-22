#!/bin/sh
# 0083 analog observe for ZCD7106.
# Dumps codec analog registers. Does not play the 0082 tones, does not
# raise volume, and does not send AuxDevice, tuner, MCU, or codec writes.

REV=${ZCD_AUDIO_REV:-ZCD7106-20261222-0083}
LOGROOT=${ZCD_LOGROOT:-/var/log/$REV}
HOST=${ZCD_HOST_TEST:-0}

mkdir -p "$LOGROOT"
CMDLOG=$LOGROOT/audio-commands.log
: > "$CMDLOG"

log() {
	echo "$*" | tee -a "$CMDLOG"
}

log "audio analog observe start $REV"
log "0082 cabin sound FAIL. Do not replay those tones. Do not raise volume."

if [ "$HOST" = 1 ]; then
	log "host-test analog observe"
	log "DAC_DPC=host-test"
	log "OM_DACA=host-test"
	log "ADC_MIXER=host-test"
	log "factory method=1 analog uses HPCOM floating and mixer DAC+FM bits"
	log "0082 Linux used HPCOM direct, mixer off, HPVOL 20"
	log "audio analog observe complete"
	exit 0
fi

tinymix -D 0 contents >> "$CMDLOG" 2>/dev/null || log "tinymix failed"
log "DAC_DPC=$(devmem 0x01C23C00 32)"
log "OM_DACA=$(devmem 0x01C23C20 32)"
log "ADC_MIXER=$(devmem 0x01C23C24 32)"
log "factory method=1 analog uses HPCOM floating and mixer DAC+FM bits"
log "0082 Linux used HPCOM direct, mixer off, HPVOL 20, OM_DACA=0xCCE08014"
log "note: register values are codec configuration, not cabin sound"
log "audio analog observe complete"
exit 0
