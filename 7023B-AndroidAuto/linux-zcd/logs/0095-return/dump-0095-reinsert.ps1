# Read-only dump of live p2 and p3 after the card was reinserted. Does not write the card.
$ErrorActionPreference = 'Stop'
$log = 'C:\Users\School\Documents\Android-auto\f1c200s-linux-zcd\output\dump-0095-reinsert.log'
function Log($m) { Add-Content -Path $log -Value $m -Encoding utf8 }

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -PassThru -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $MyInvocation.MyCommand.Path
    )
    if (-not $p) { throw 'elevation did not start' }
    if (Test-Path $log) { Get-Content $log }
    exit $p.ExitCode
}

'' | Set-Content $log -Encoding utf8
Log 'START'
try {
$d0 = Get-Disk -Number 0
$d1 = Get-Disk -Number 1
Log ("DISK0 {0} {1} {2} boot={3}" -f $d0.FriendlyName, $d0.BusType, $d0.Size, $d0.IsBoot)
Log ("DISK1 {0} {1} {2} boot={3} system={4}" -f $d1.FriendlyName, $d1.BusType, $d1.Size, $d1.IsBoot, $d1.IsSystem)
if ($d0.FriendlyName -ne 'SDDPTQD-1T00-1124-WD' -or $d0.BusType -ne 'NVMe' -or $d0.Size -ne 1024209543168 -or -not $d0.IsBoot) { throw 'disk0' }
if ($d1.FriendlyName -ne 'Realtek PCIE Card Reader' -or $d1.BusType -ne 'SCSI' -or $d1.Size -ne 127865454592 -or $d1.IsBoot -or $d1.IsSystem) { throw 'disk1' }

$sig = @'
using System;
using System.Runtime.InteropServices;
public static class SdDump95Re {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool ReadFile(IntPtr h, byte[] buf, uint n, out uint read, IntPtr ov);
}
'@
Add-Type -TypeDefinition $sig

function Dump-Part([string]$dev, [string]$out, [int64]$size) {
    if (Test-Path $out) { Remove-Item -LiteralPath $out -Force }
    $h = [SdDump95Re]::CreateFileW($dev, [uint32]2147483648, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { throw "open $dev" }
    try {
        $fs = [IO.File]::Create($out)
        try {
            $off = [int64]0
            $chunk = 1048576
            while ($off -lt $size) {
                $n = [int][Math]::Min($chunk, $size - $off)
                $buf = New-Object byte[] $n
                $got = [uint32]0
                if (-not [SdDump95Re]::ReadFile($h, $buf, [uint32]$n, [ref]$got, [IntPtr]::Zero) -or $got -ne $n) { throw "read $dev $off" }
                $fs.Write($buf, 0, $n)
                $off += $n
            }
        } finally { $fs.Close() }
    } finally {
        [SdDump95Re]::CloseHandle($h) | Out-Null
    }
    Log ("HASH " + (Get-FileHash -Algorithm SHA256 $out).Hash + " " + $out)
}

Dump-Part '\\.\Harddisk1Partition2' 'C:\Users\School\Documents\Android-auto\f1c200s-linux-zcd\output\card-read\p2-0095-reinsert.ext4' 536870912
Dump-Part '\\.\Harddisk1Partition3' 'C:\Users\School\Documents\Android-auto\f1c200s-linux-zcd\output\card-read\p3-0095-reinsert.ext4' 67108864
Log 'DONE'
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
}
exit 0
