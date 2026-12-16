# Puts MP5-CUSTOM-0001 on the FAT volumes and removes the SD boot program
# so the radio boots the restored SPI image and can open FW Update.
# Does not write Disk 0. Does not write the SPI chip. Does not add an MCU image.
$ErrorActionPreference = 'Stop'
$proj = 'C:\Users\School\Documents\Android-auto\wt-spi-104c\7023B-AndroidAuto'
$log = Join-Path $proj 'sdcard\diag\mp5-update-install.txt'
function Log($m) { Add-Content -Path $log -Value $m -Encoding utf8 }

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $p = Start-Process -FilePath 'powershell.exe' -Verb RunAs -Wait -PassThru -ArgumentList @(
        '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $MyInvocation.MyCommand.Path
    )
    if (-not $p -or $p.ExitCode -ne 0) { throw "elevated install failed: $($p.ExitCode)" }
    Get-Content $log
    exit 0
}

'' | Set-Content $log -Encoding utf8
Log 'START'
try {
$diskSize = [int64]127865454592
$nvmeSize = [int64]1024209543168
$bootOff = [int64]8192
$bootLen = 21504
$pkgPath = 'C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\builds\ePDKv100.img'
$pkgHash = 'D35E50060CC7A6521205424C5221A41ADCA67DEA0D69C4348B6B1763F1DE1BD2'
$payloadHash = '7C1FA936B8EC7142ECA313DFA58F4B6CBE274386A9F929654C54490F679FCADA'

$pkg = [IO.File]::ReadAllBytes($pkgPath)
if ($pkg.Length -ne 8390656) { throw 'package size' }
if ([Text.Encoding]::ASCII.GetString($pkg, 0, 8) -ne 'IMAGEWTY') { throw 'package magic' }
$got = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($pkg))) -replace '-', ''
if ($got -ne $pkgHash) { throw "package hash $got" }
$payload = New-Object byte[] 8388608
[Buffer]::BlockCopy($pkg, 2048, $payload, 0, 8388608)
$ph = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($payload))) -replace '-', ''
if ($ph -ne $payloadHash) { throw "payload hash $ph" }
Log "PACKAGE $pkgHash bytes $($pkg.Length)"
Log "PAYLOAD $payloadHash MP5-CUSTOM-0001"

$d0 = Get-Disk -Number 0
$d1 = Get-Disk -Number 1
Log ("DISK1 {0} {1} {2} boot={3}" -f $d1.FriendlyName, $d1.BusType, $d1.Size, $d1.IsBoot)
if ($d0.BusType -ne 'NVMe' -or $d0.Size -ne $nvmeSize -or -not $d0.IsBoot) { throw 'disk0' }
if ($d1.FriendlyName -ne 'Realtek PCIE Card Reader' -or $d1.Size -ne $diskSize -or $d1.IsBoot -or $d1.IsSystem) { throw 'disk1' }
$removable = @(Get-Disk | Where-Object { -not $_.IsBoot -and -not $_.IsSystem })
if ($removable.Count -ne 1 -or $removable[0].Number -ne 1) { throw 'removable set' }

foreach ($letter in @('E', 'F', 'G', 'H')) {
    $dir = "${letter}:\C500_7"
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $dest = Join-Path $dir 'ePDKv100.img'
    [IO.File]::WriteAllBytes($dest, $pkg)
    $copy = (Get-FileHash -Algorithm SHA256 -LiteralPath $dest).Hash
    if ($copy -ne $pkgHash) { throw "copy $letter $copy" }
    Log "COPIED $dest"
}

$sig = @'
using System;
using System.Runtime.InteropServices;
public static class Mp5Io {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool ReadFile(IntPtr h, byte[] buf, uint n, out uint read, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool WriteFile(IntPtr h, byte[] buf, uint n, out uint written, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool SetFilePointerEx(IntPtr h, long dist, out long pos, uint method);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool FlushFileBuffers(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool DeviceIoControl(IntPtr h, uint code, byte[] inb, uint insize, byte[] outb, uint outsize, out uint ret, IntPtr ov);
}
'@
Add-Type -TypeDefinition $sig
$access = [uint32]2147483648 -bor [uint32]1073741824
function Open-Dev([string]$path) {
    $h = [Mp5Io]::CreateFileW($path, $access, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { throw "open $path" }
    return $h
}
function Read-At([IntPtr]$h, [int64]$off, [int]$n) {
    $pos = [int64]0
    if (-not [Mp5Io]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek $off" }
    $buf = New-Object byte[] $n
    $nread = [uint32]0
    if (-not [Mp5Io]::ReadFile($h, $buf, [uint32]$n, [ref]$nread, [IntPtr]::Zero) -or $nread -ne $n) { throw "read $off" }
    return $buf
}
function Write-At([IntPtr]$h, [int64]$off, [byte[]]$buf) {
    $pos = [int64]0
    if (-not [Mp5Io]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seekw $off" }
    $nw = [uint32]0
    if (-not [Mp5Io]::WriteFile($h, $buf, [uint32]$buf.Length, [ref]$nw, [IntPtr]::Zero) -or $nw -ne $buf.Length) { throw "write $off" }
}

$vols = @()
$disk = [IntPtr]::Zero
try {
    foreach ($letter in @('D', 'E', 'F', 'G', 'H')) {
        $vh = Open-Dev ("\\.\" + $letter + ":")
        $vols += $vh
        $ret = [uint32]0
        [Mp5Io]::DeviceIoControl($vh, 0x90018, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero) | Out-Null
        $gone = [Mp5Io]::DeviceIoControl($vh, 0x90020, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero)
        Log "DISMOUNT $letter $gone"
        if (-not $gone) { throw "dismount $letter" }
    }
    $disk = Open-Dev '\\.\PhysicalDrive1'
    $logSec = Read-At $disk ([int64](2000 * 512)) 512
    $logText = [Text.Encoding]::ASCII.GetString($logSec) -replace '[^\x20-\x7e]', '.'
    Log ("LOG2000 " + $logText)
    $mbr = Read-At $disk 0 512
    if ($mbr[510] -ne 0x55 -or $mbr[511] -ne 0xAA) { throw 'mbr' }
    $old = Read-At $disk $bootOff 512
    Log ("OLD boot " + [Text.Encoding]::ASCII.GetString($old, 4, 8))
    $blank = New-Object byte[] $bootLen
    Write-At $disk $bootOff $blank
    if (-not [Mp5Io]::FlushFileBuffers($disk)) { throw 'flush' }
    $back = Read-At $disk $bootOff $bootLen
    for ($i = 0; $i -lt $bootLen; $i++) { if ($back[$i] -ne 0) { throw "boot clear $i" } }
    $mbr2 = Read-At $disk 0 512
    for ($i = 0; $i -lt 512; $i++) { if ($mbr2[$i] -ne $mbr[$i]) { throw 'mbr changed' } }
    Log 'BOOT slot cleared sectors 16 through 57'
    $ret = [uint32]0
    $ejected = [Mp5Io]::DeviceIoControl($disk, 0x2D4808, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero)
    Log "EJECT $ejected"
    if (-not $ejected) { throw 'eject' }
    Log 'DONE'
} finally {
    foreach ($h in $vols) { if ($h -ne [IntPtr]::Zero) { [Mp5Io]::CloseHandle($h) | Out-Null } }
    if ($disk -ne [IntPtr]::Zero) { [Mp5Io]::CloseHandle($disk) | Out-Null }
}
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
}
exit 0
