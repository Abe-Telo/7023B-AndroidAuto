# Puts this radio's own boot0 at card offset 8192, and the MP5 update
# package on every FAT volume. Does not write Disk 0 and does not write SPI.
$ErrorActionPreference = 'Stop'
$log = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\boot-update-install.txt"
function Log($m) { Add-Content -Path $log -Value $m -Encoding utf8 }

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $p = Start-Process -FilePath "powershell.exe" -Verb RunAs -Wait -PassThru -ArgumentList @(
        "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $MyInvocation.MyCommand.Path
    )
    if (-not $p -or $p.ExitCode -ne 0) { throw "elevated write failed: $($p.ExitCode)" }
    Get-Content $log
    exit 0
}

"" | Set-Content $log -Encoding utf8
Log "START"
try {
$proj = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto"
$imgPath = Join-Path $proj "builds\ePDKv100.img"
$orig = Join-Path $proj "firmware\original\spi-original.bin"
$diskSize = [int64]127865454592
$nvmeSize = [int64]1024209543168
$bootOff = [int64]8192
$slotLen = 16384

$origBytes = [IO.File]::ReadAllBytes($orig)
if ($origBytes.Length -ne 8388608) { throw "original size" }
if ([Text.Encoding]::ASCII.GetString($origBytes, 4, 8) -ne "eGON.BT0") { throw "boot0 magic" }
if ([BitConverter]::ToUInt32($origBytes, 16) -ne 0x3600) { throw "boot0 length" }
$boot = New-Object byte[] $slotLen
[Buffer]::BlockCopy($origBytes, 0, $boot, 0, 0x3600)

$pkg = [IO.File]::ReadAllBytes($imgPath)
if ($pkg.Length -ne (2048 + 8388608)) { throw "package size" }
if ([Text.Encoding]::ASCII.GetString($pkg, 0, 8) -ne "IMAGEWTY") { throw "package magic" }

$d1 = Get-Disk -Number 1
$d0 = Get-Disk -Number 0
Log ("DISK1 {0} {1} {2}" -f $d1.FriendlyName, $d1.BusType, $d1.Size)
Log ("DISK0 {0} {1} {2} boot={3}" -f $d0.FriendlyName, $d0.BusType, $d0.Size, $d0.IsBoot)
if ($d0.BusType -ne "NVMe" -or $d0.Size -ne $nvmeSize -or -not $d0.IsBoot) { throw "disk0" }
if ($d1.FriendlyName -ne "Realtek PCIE Card Reader" -or $d1.Size -ne $diskSize -or $d1.IsBoot -or $d1.IsSystem) { throw "disk1" }
$removable = @(Get-Disk | Where-Object { -not $_.IsBoot -and -not $_.IsSystem })
if ($removable.Count -ne 1 -or $removable[0].Number -ne 1) { throw "removable set" }

foreach ($letter in @('E','F','G','H')) {
    $dir = "${letter}:\C500_7"
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -LiteralPath $imgPath -Destination (Join-Path $dir "ePDKv100.img") -Force
    $got = (Get-Item (Join-Path $dir "ePDKv100.img")).Length
    if ($got -ne $pkg.Length) { throw "copy $letter" }
    Log "COPIED $letter bytes $got"
}

$sig = @'
using System;
using System.Runtime.InteropServices;
public static class DiskIoBoot {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool WriteFile(IntPtr h, byte[] buf, uint n, out uint written, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool ReadFile(IntPtr h, byte[] buf, uint n, out uint read, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool SetFilePointerEx(IntPtr h, long dist, out long pos, uint method);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool FlushFileBuffers(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool DeviceIoControl(IntPtr h, uint code, IntPtr inb, uint insize, IntPtr outb, uint outsize, out uint ret, IntPtr ov);
}
'@
Add-Type -TypeDefinition $sig
$access = [uint32]2147483648 -bor [uint32]1073741824
function Open-Dev([string]$path) {
    $h = [DiskIoBoot]::CreateFileW($path, $access, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { throw "open $path $($([Runtime.InteropServices.Marshal]::GetLastWin32Error()))" }
    return $h
}
function Read-At([IntPtr]$h, [int64]$off, [int]$n) {
    $pos = [int64]0
    if (-not [DiskIoBoot]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek $off" }
    $buf = New-Object byte[] $n
    $got = [uint32]0
    if (-not [DiskIoBoot]::ReadFile($h, $buf, [uint32]$n, [ref]$got, [IntPtr]::Zero) -or $got -ne $n) { throw "read $off" }
    return $buf
}
function Write-At([IntPtr]$h, [int64]$off, [byte[]]$buf) {
    $pos = [int64]0
    if (-not [DiskIoBoot]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seekw $off" }
    $wrote = [uint32]0
    if (-not [DiskIoBoot]::WriteFile($h, $buf, [uint32]$buf.Length, [ref]$wrote, [IntPtr]::Zero) -or $wrote -ne $buf.Length) { throw "write $off" }
}

$vols = @()
$disk = [IntPtr]::Zero
try {
    foreach ($letter in @('D','E','F','G','H')) {
        $vh = Open-Dev ("\\.\" + $letter + ":")
        $vols += $vh
        $ret = [uint32]0
        [DiskIoBoot]::DeviceIoControl($vh, 0x90018, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, [ref]$ret, [IntPtr]::Zero) | Out-Null
        $gone = [DiskIoBoot]::DeviceIoControl($vh, 0x90020, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, [ref]$ret, [IntPtr]::Zero)
        Log "DISMOUNT $letter $gone"
        if (-not $gone) { throw "dismount $letter" }
    }
    $disk = Open-Dev "\\.\PhysicalDrive1"
    $old = Read-At $disk $bootOff 512
    $oldMagic = [Text.Encoding]::ASCII.GetString($old, 4, 8)
    Log ("OLD magic " + $oldMagic + " sum " + ([BitConverter]::ToUInt32($old, 12)).ToString("X8"))
    [IO.File]::WriteAllBytes((Join-Path $proj "sdcard\diag\boot-slot-before.bin"), (Read-At $disk $bootOff $slotLen))
    $mbr = Read-At $disk 0 512
    if ($mbr[510] -ne 0x55 -or $mbr[511] -ne 0xAA) { throw "mbr" }
    Write-At $disk $bootOff $boot
    if (-not [DiskIoBoot]::FlushFileBuffers($disk)) { throw "flush" }
    $back = Read-At $disk $bootOff $slotLen
    for ($i = 0; $i -lt $slotLen; $i++) { if ($back[$i] -ne $boot[$i]) { throw "readback $i" } }
    $mbr2 = Read-At $disk 0 512
    for ($i = 0; $i -lt 512; $i++) { if ($mbr2[$i] -ne $mbr[$i]) { throw "mbr changed" } }
    Log "BOOT0 readback ok length 16384"
    $ret = [uint32]0
    $ejected = [DiskIoBoot]::DeviceIoControl($disk, 0x2D4808, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, [ref]$ret, [IntPtr]::Zero)
    Log "EJECT $ejected"
    Log "DONE"
} finally {
    foreach ($h in $vols) { [DiskIoBoot]::CloseHandle($h) | Out-Null }
    if ($disk -ne [IntPtr]::Zero) { [DiskIoBoot]::CloseHandle($disk) | Out-Null }
}
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
}
exit 0
