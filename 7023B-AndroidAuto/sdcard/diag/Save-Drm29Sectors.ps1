# Read-only. Saves raw DRM29 log sectors and finds the next empty run.
$ErrorActionPreference = "Stop"
$out = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\drm30-gap.txt"
$dir = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\sram-drm29"
function Log($m) { Add-Content -Path $out -Value $m -Encoding utf8 }
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $self = $MyInvocation.MyCommand.Path
    $p = Start-Process -FilePath "powershell.exe" -Verb RunAs -Wait -PassThru -ArgumentList @("-NoProfile","-ExecutionPolicy","Bypass","-File",$self)
    if (-not $p -or $p.ExitCode -ne 0) { throw "elevated read failed: $($p.ExitCode)" }
    Get-Content $out
    exit 0
}
"" | Set-Content $out -Encoding utf8
try {
$d1 = Get-Disk -Number 1
if ($d1.FriendlyName -ne "Realtek PCIE Card Reader" -or $d1.Size -ne 127865454592 -or $d1.IsBoot) { throw "disk1" }
$sig = @'
using System;
using System.Runtime.InteropServices;
public static class DiskSave29 {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool ReadFile(IntPtr h, byte[] buf, uint n, out uint read, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool SetFilePointerEx(IntPtr h, long dist, out long pos, uint method);
}
'@
Add-Type -TypeDefinition $sig
$h = [DiskSave29]::CreateFileW("\\.\PhysicalDrive1", [uint32]2147483648, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
if ($h -eq [IntPtr]::new(-1)) { throw "open" }
function Read-At([int64]$off, [int]$n) {
    $pos = [int64]0
    if (-not [DiskSave29]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek" }
    $b = New-Object byte[] $n
    $got = [uint32]0
    if (-not [DiskSave29]::ReadFile($h, $b, [uint32]$n, [ref]$got, [IntPtr]::Zero) -or $got -ne $n) { throw "read" }
    return $b
}
$raw = Read-At (1912 * 512) (8 * 512)
[IO.File]::WriteAllBytes((Join-Path $dir "card-drm29-sectors-1912-1919.bin"), $raw)
Log "SAVED 1912-1919 $($raw.Length) bytes"
$boot = Read-At 8192 512
Log ("BOOT sum={0:X8}" -f [BitConverter]::ToUInt32($boot, 12))
function Zero-Run([int]$from, [int]$count) {
    $buf = Read-At ([int64]$from * 512) ($count * 512)
    $start = -1
    for ($i = 0; $i -lt $count; $i++) {
        $z = $true
        $o = $i * 512
        for ($k = 0; $k -lt 512; $k++) { if ($buf[$o + $k] -ne 0) { $z = $false; break } }
        if ($z) { if ($start -lt 0) { $start = $from + $i } }
        elseif ($start -ge 0) { Log ("ZERO {0}-{1}" -f $start, ($from + $i - 1)); $start = -1 }
    }
    if ($start -ge 0) { Log ("ZERO {0}-{1}" -f $start, ($from + $count - 1)) }
}
Zero-Run 1920 40
Zero-Run 1830 20
Log "DONE"
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
} finally {
    if ($h -and $h -ne [IntPtr]::Zero) { [DiskSave29]::CloseHandle($h) | Out-Null }
}
exit 0
