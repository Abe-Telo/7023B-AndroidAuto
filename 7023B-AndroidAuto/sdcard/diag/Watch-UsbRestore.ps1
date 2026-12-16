# Waits for this radio in Allwinner FEL mode on micro USB, then writes the
# original 8 MB SPI image back and checks the readback. Does not touch the MCU.
$ErrorActionPreference = 'Stop'
$proj = 'C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto'
$log = Join-Path $proj 'sdcard\diag\usb-restore.txt'
$xfel = Join-Path $proj 'tools\xfel\xfel-windows-v1.4.0\xfel.exe'
$zadig = Join-Path $proj 'tools\xfel\xfel-windows-v1.4.0\Drivers\zadig-2.9.exe'
$image = Join-Path $proj 'firmware\original\spi-original.bin'
$readback = Join-Path $proj 'sdcard\diag\usb-readback.bin'
$expected = '0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498'
$work = Split-Path $xfel -Parent

function Log($m) {
    $line = (Get-Date -Format 'HH:mm:ss') + ' ' + $m
    Add-Content -Path $log -Value $line -Encoding utf8
}
function Run-Xfel([string[]]$xfArgs) {
    $out = & $xfel @xfArgs 2>&1 | Out-String
    Log ("XFEL " + ($xfArgs -join ' '))
    foreach ($line in ($out -split "`r?`n")) { if ($line.Trim()) { Log $line.Trim() } }
    return $out
}

'' | Set-Content $log -Encoding utf8
Log 'WAITING for micro USB FEL 1F3A:EFE8'
if (-not (Test-Path $xfel)) { Log 'ABORT xfel missing'; exit 1 }
$hash = (Get-FileHash -Algorithm SHA256 $image).Hash
Log "IMAGE $hash"
if ($hash -ne $expected) { Log 'ABORT image hash'; exit 1 }
if ((Get-Item $image).Length -ne 8388608) { Log 'ABORT image size'; exit 1 }

$deadline = (Get-Date).AddHours(8)
$zadigLaunched = $false
Set-Location $work
while ((Get-Date) -lt $deadline) {
    $dev = Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue |
        Where-Object { $_.InstanceId -match 'VID_1F3A&PID_EFE8' } |
        Select-Object -First 1
    if (-not $dev) { Start-Sleep -Seconds 2; continue }
    Log ("SEEN " + $dev.Status + ' ' + $dev.FriendlyName + ' ' + $dev.InstanceId)
    $ver = Run-Xfel @('version')
    if ($ver -notmatch '1663|F1C100|F1C200') {
        if (-not $zadigLaunched -and (Test-Path $zadig)) {
            Log 'LAUNCH zadig so WinUSB can be installed for 1F3A:EFE8'
            try {
                Start-Process -FilePath $zadig -Verb RunAs
                $zadigLaunched = $true
            } catch {
                Log ("ZADIG " + $_.Exception.Message)
                $zadigLaunched = $true
            }
        }
        Start-Sleep -Seconds 5
        continue
    }
    $info = Run-Xfel @('spinor')
    if ($info -notmatch '1[cC]\s*70\s*17|1[cC]7017') {
        Log 'ABORT flash id is not 1C7017'
        exit 1
    }
    $ok = $false
    foreach ($try in 1, 2) {
        Log "WRITE try $try"
        Run-Xfel @('spinor', 'write', '0', $image) | Out-Null
        if (Test-Path $readback) { Remove-Item $readback -Force }
        Log 'READBACK'
        Run-Xfel @('spinor', 'read', '0', '8388608', $readback) | Out-Null
        if (-not (Test-Path $readback)) { Log 'READBACK missing'; continue }
        $back = (Get-FileHash -Algorithm SHA256 $readback).Hash
        Log "READBACK $back"
        if ($back -eq $expected) { $ok = $true; break }
    }
    if (-not $ok) { Log 'ABORT readback mismatch'; exit 1 }
    Run-Xfel @('reset') | Out-Null
    Log 'DONE original image verified on the chip'
    exit 0
}
Log 'TIMEOUT no verified write'
exit 1
