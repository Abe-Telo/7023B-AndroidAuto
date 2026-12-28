"""Replay the observer's real sampling block without opening any devices."""
from pathlib import Path
import subprocess
import tempfile

source = Path(__file__).with_name("zcd-input-watch.c").read_text()
decl = source[source.index("int low ="):source.index("char names[16][64], prev")]
start = source.index("/* Keep sub-threshold")
block = source[start:source.index("if (pio)", start)]
lights = source[source.index("static int factory_lights"):source.index("/* 0103 background observer")]


def replay(flag):
    program = """
#include <stdio.h>
#include <string.h>
#include <unistd.h>
""" + lights + """
int main(void) {
 FILE *fp=stdout;
 int seq=0, lines=0, adc=39;
 const char *when="test";
""" + decl + f"""
 strcpy(panel_flag, "{flag}");
 for (long long t=0;t<14000;t+=20) {{
  int v=t==400?37:t==1500?40:t==2200?32:39;
  {{
""" + block + """
 }
 return 0;
}
"""
    with tempfile.TemporaryDirectory() as tmp:
        exe = Path(tmp) / "panel"
        subprocess.run(["cc", "-Wall", "-Werror", "-x", "c", "-", "-o", exe],
                       input=program, text=True, check=True)
        return subprocess.check_output([exe], text=True).splitlines()


rows = replay("")
assert "min=37 max=39" in rows[0] and "min=39 max=40" in rows[1], rows
assert [r.split()[1] for r in rows if r.startswith("EV ")] == ["1", "2"], rows
assert "min=39 max=39" in rows[-1], rows
# During a panel test every one-second window is recorded.
panel = [r for r in replay(__file__) if r.startswith("OBS adc_window")]
assert len(panel) == 13 and all("samples=51 " in r for r in panel), panel
print("PASS small variations, two threshold crossings, quiet heartbeat, panel windows")
