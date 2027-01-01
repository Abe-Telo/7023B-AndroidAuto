"""Isolated chroot only. Replace radio-facing operations with fixtures."""
import subprocess as sp, tempfile, time, pathlib, sys, os
P=pathlib.Path
assert P("/.dockerenv").exists() and os.listdir("/sys/class/net")==["lo"]
pkg=P(sys.argv[1]).resolve()
with tempfile.TemporaryDirectory() as d:
 r=P(d)
 for arch,cmd in [('zcd-0103.cpio.gz','gzip -dc | cpio -id --quiet'),('zcd-wifi-0108.tar.gz','tar xzf -')]:
  with (pkg/arch).open('rb') as f: sp.run(cmd,cwd=r,stdin=f,shell=True,check=True)
 (r/'dev/null').touch()
 worker=os.environ.get('ZCD_WIFI_WORKER')
 script=pathlib.Path(worker).read_text() if worker else (r/'usr/diag/wifi-worker.sh').read_text()
 # Substitute only boundary functions. No physical interfaces or connections.
 hook=r'''
persist(){ mkdir -p "$P"; }
device(){ [ -e /tmp/attached ]; }
matched(){ device; }
modules(){ return 0; }
stage(){ return 0; }
address(){ echo 192.0.2.9; }
cli(){
 case "$1" in
 scan_results) printf '00\t2400\t-40\t[WPA2-PSK-CCMP]\tExample Lab\n';;
 status) grep -q 'network={' "$R/config" && echo wpa_state=COMPLETED;;
 esac
}
B=/tmp/bb
'''
 (r/'tmp/bb').write_text('#!/bin/sh\ncase "$1" in ip) exit 0;; udhcpc) exec sleep 100;; *) exec /bin/busybox "$@";; esac\n')
 (r/'tmp/bb').chmod(0o755)
 (r/'tmp/worker').write_text(script.replace('echo $$ >',hook+'\necho $$ >'))
 (r/'usr/sbin/wpa_supplicant').write_text('#!/bin/sh\nexec sleep 100\n')
 N=r/'tmp/zcd-net'
 profile=r/'var/log/.highlander-network/network'
 def waitfor(pred):
  for i in range(160):
   if pred():return
   time.sleep(.1)
  raise RuntimeError((N/'status').read_text())
 def status(x):
  waitfor(lambda: (N/'status').exists() and (N/'status').read_text().startswith(x))
 def send(x):
  (N/'new').write_text(x+'\n')
  (N/'new').replace(N/'request')
 def run():return sp.Popen(['chroot',d,'/bin/sh','/tmp/worker','run'])
 p=run()
 try:
  status('Wi-Fi off')
  send('scan');status('Insert')
  (r/'tmp/attached').touch()
  waitfor(lambda:(N/'list').exists() and 'Example Lab' in (N/'list').read_text())
  send('join\nExample Lab\nExample123!')
  status('Connected - auto')
  assert profile.exists() and 'Example123!' not in profile.read_text()
  p.terminate();p.wait(6)
  assert not (N/'config').exists()
  p=run()
  status('Connected - auto')
  (r/'tmp/attached').unlink();status('Insert')
  (r/'tmp/attached').touch();status('Connected - auto')
  send('off');status('Wi-Fi off')
  assert profile.exists() and not (profile.parent/'auto').exists()
  send('forget');status('Network forgotten');assert not profile.exists()
  print('SUPERVISOR_SCAN_JOIN_RESTART_REPLUG_OFF_FORGET_OK')
 finally:
  p.terminate();p.wait(6)
