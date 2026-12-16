# Read-only zero-run map of Disk 1, LBAs 1400-2047.
$ErrorActionPreference = "Stop"
$out = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\drm31-gap.txt"
function Log($m) { Add-Content -Path $out -Value $m -Encoding utf8 }
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $self = $MyInvocation.MyCommand.Path
    $p = Start-Process -FilePath "powershell.exe" -Verb RunAs -Wait -PassThru -ArgumentList @("-NoProfile","-ExecutionPolicy","Bypass","-File",$self)
    if (-not $p -or $p.ExitCode -ne 0) { throw "elevated scan failed: $($p.ExitCode)" }
    Get-Content $out
    exit 0
}
"" | Set-Content $out -Encoding utf8
$h = [IntPtr]::Zero
try {
$diskSize = [int64]127865454592
$d1 = Get-Disk -Number 1
$d0 = Get-Disk -Number 0
if ($d1.FriendlyName -ne "Realtek PCIE Card Reader" -or $d1.Size -ne $diskSize -or $d1.IsBoot -or $d1.BusType -ne "SCSI") { throw "disk1" }
if ($d0.IsBoot -ne $true) { throw "disk0" }
$sig = @'
using System;
using System.Runtime.InteropServices;
public static class DiskScan31 {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool ReadFile(IntPtr h, byte[] buf, uint n, out uint read, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)] public static extern bool SetFilePointerEx(IntPtr h, long dist, out long pos, uint method);
}
'@
Add-Type -TypeDefinition $sig
$h = [DiskScan31]::CreateFileW("\\.\PhysicalDrive1", [uint32]2147483648, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
if ($h -eq [IntPtr]::new(-1)) { throw "open" }
$pos = [int64]0
$chunk = 64
$run = -1
for ($lba = 1400; $lba -lt 2048; $lba += $chunk) {
    $n = [Math]::Min($chunk, 2048 - $lba)
    if (-not [DiskScan31]::SetFilePointerEx($h, ([int64]$lba * 512), [ref]$pos, 0)) { throw "seek $lba" }
    $b = New-Object byte[] ($n * 512)
    $got = [uint32]0
    if (-not [DiskScan31]::ReadFile($h, $b, [uint32]$b.Length, [ref]$got, [IntPtr]::Zero) -or $got -ne $b.Length) { throw "read $lba" }
    for ($i = 0; $i -lt $n; $i++) {
        $z = $true
        $base = $i * 512
        for ($k = 0; $k -lt 512; $k++) { if ($b[$base + $k] -ne 0) { $z = $false; break } }
        if ($z) {
            if ($run -lt 0) { $run = $lba + $i }
        } else {
            if ($run -ge 0) { Log ("ZERO {0}-{1}" -f $run, ($lba + $i - 1)); $run = -1 }
        }
    }
}
if ($run -ge 0) { Log ("ZERO {0}-2047" -f $run) }
$boot = New-Object byte[] 512
if (-not [DiskScan31]::SetFilePointerEx($h, 8192, [ref]$pos, 0)) { throw "seek boot" }
$got = [uint32]0
if (-not [DiskScan31]::ReadFile($h, $boot, 512, [ref]$got, [IntPtr]::Zero)) { throw "read boot" }
Log ("BOOT {0:X8}" -f [BitConverter]::ToUInt32($boot, 12))
Log "DONE"
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
} finally {
    if ($h -and $h -ne [IntPtr]::Zero) { [DiskScan31]::CloseHandle($h) | Out-Null }
}
exit 0
