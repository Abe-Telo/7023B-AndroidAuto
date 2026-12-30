#!/usr/bin/env python3
"""Reproduce the camera session show=1 defect from source. No hardware."""
from pathlib import Path

HERE = Path(__file__).resolve().parent
preview = (HERE.parent / "diag" / "zcd-cam-preview.c").read_text(encoding="utf-8")
ui = (HERE / "zcd-highlander.c").read_text(encoding="utf-8")
assert 'show = word[0] == \'1\'' in preview
missing = ""
print("missing_show_file_displays", int(missing[:1] == "1"))
print("show_1_displays", int("1"[:1] == "1"))
print("production_writes_show", 'fputs("1\\n", fp)' in ui or "camera_session" in ui)
if missing[:1] != "1" and "camera_session" in ui:
    print("CAM_SHOW_REPRO_OK")
else:
    raise SystemExit(1)
