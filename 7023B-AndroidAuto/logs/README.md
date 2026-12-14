# Logs

`Watch-UsbDevices.ps1` writes timestamped JSON snapshots, a session log, and a shareable summary here.

The JSON includes USB instance IDs and can include device serial numbers from the computer. Those files stay on the machine that captured them and are gitignored.

Commit the redacted summary counts into `TEST_RESULTS.md` instead of copying a raw log into git.
