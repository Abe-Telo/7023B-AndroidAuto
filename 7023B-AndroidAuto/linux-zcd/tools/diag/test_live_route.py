"""Live AUDIO touch must not replace route identity or full-test order."""
from pathlib import Path
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
MENU = HERE / "zcd-menu.sh"


def live_fragment(menu):
    start = menu.index("set -- $_xy", menu.index("run_audio() {"))
    end = menu.index("\n\t\t\tfi\n\t\telse", start)
    return menu[start:end]


class Route(unittest.TestCase):
    def test_live_touch_does_not_replace_route(self):
        menu = MENU.read_text()
        script = """
log() { :; }
fake_fb() { echo "$button"; }
_fb=fake_fb
_func=/dev/null
LOGROOT=$PWD
LOG=/dev/null
ERRDST=/dev/null
_xy="1 2"
_hit=mod9
_audio_diag=PASS
for button in mute unmute empty stop; do
""" + live_fragment(menu) + """
done
echo "$_hit $_audio_diag"
"""
        with tempfile.TemporaryDirectory() as d:
            result = subprocess.check_output(["sh", "-c", script], cwd=d, text=True)
            self.assertEqual(result.strip(), "mod9 STOP")

    def test_run_one_keeps_route_file_after_live_mute(self):
        menu = MENU.read_text()
        script = """
log() { :; }
fake_fb() { echo mute; }
_fb=fake_fb
_func=/dev/null
LOGROOT=$PWD
LOG=/dev/null
ERRDST=/dev/null
_xy="1 2"
_hit=bal0
_audio_diag=PASS
echo notheard > "$LOGROOT/audio-route-bal0.heard"
""" + live_fragment(menu) + """
if [ "$(cat "$LOGROOT/audio-route-${_hit}.heard" 2>/dev/null)" = notheard ]; then
  echo ROUTE_FILE_OK
else
  echo ROUTE_FILE_LOST
fi
echo "route=$_hit"
"""
        with tempfile.TemporaryDirectory() as d:
            result = subprocess.check_output(["sh", "-c", script], cwd=d, text=True)
            self.assertIn("ROUTE_FILE_OK", result)
            self.assertIn("route=bal0", result)

    def test_full_diagnostic_loop_keeps_order_after_live_stop(self):
        menu = MENU.read_text()
        script = """
log() { :; }
fake_fb() { echo stop; }
_fb=fake_fb
_func=/dev/null
LOGROOT=$PWD
LOG=/dev/null
ERRDST=/dev/null
_xy="1 2"
_audio_diag=PASS
seen=
for _hit in dac mixer left; do
  _keep=$_hit
  while true; do
""" + live_fragment(menu) + """
    break
  done
  seen="$seen $_hit"
  _hit=$_keep
done
echo "order=$seen"
"""
        with tempfile.TemporaryDirectory() as d:
            result = subprocess.check_output(["sh", "-c", script], cwd=d, text=True)
            self.assertEqual(result.strip(), "order= dac mixer left")

    def test_hearing_and_save_use_route_environment(self):
        menu = MENU.read_text()
        self.assertIn('_audio_touch_hit=$("$_fb" --hit-volume-live', menu)
        self.assertIn('_controls_touch_hit=$("$_fb" --hit-volume-live', menu)
        run_audio = menu[menu.index("run_audio() {"):menu.index("run_one_audio_test() {")]
        self.assertNotIn('\n\t\t\t\t_hit=$("$_fb" --hit-volume-live', run_audio)
        self.assertNotRegex(menu, r'(?m)^[ \t]*_hit=\$\("\$_fb" --hit-volume-live')
        self.assertIn('_route=${ZCD_AUDIO_ROUTE:-dac}', run_audio)
        self.assertIn('audio-route-${_route}.heard', run_audio)
        self.assertIn('ask_heard "ROUTE $_route"', run_audio)
        one = menu[menu.index("run_one_audio_test() {"):menu.index("ask_route_start() {")]
        self.assertIn("_hit=$1", one)
        self.assertIn("ZCD_AUDIO_ROUTE=$_hit run_audio", one)
        self.assertIn("audio-route-${_hit}.heard", one)
        full = menu[menu.index("run_audio_routes() {"):menu.index("run_audio_routes() {") + 2500]
        self.assertIn("for _hit in dac mixer left right mod9 bal0 bal30 fad0 fad30", full)
        self.assertIn("REPEAT CURRENT TEST", menu)
        self.assertIn("save_audio_results", menu)


if __name__ == "__main__":
    unittest.main()
