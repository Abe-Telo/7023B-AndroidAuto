# Puts the original 8 MiB backup on the SD card and a bootloader that
# reads that backup into DRAM. Does not write Disk 0 and does not write SPI.
$ErrorActionPreference = 'Stop'
$proj = 'C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto'
$log = Join-Path $proj 'sdcard\diag\orig-boot-install.txt'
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
$origPath = Join-Path $proj 'firmware\original\spi-original.bin'
$loadPath = Join-Path $proj 'sdcard\diag\sram-orig\load.bin'
$expected = '0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498'
$orig = [IO.File]::ReadAllBytes($origPath)
if ($orig.Length -ne 8388608) { throw 'original size' }
$sha = [Security.Cryptography.SHA256]::Create().ComputeHash($orig)
$shaHex = ([BitConverter]::ToString($sha)) -replace '-', ''
if ($shaHex -ne $expected) { throw 'original hash' }
if ([Text.Encoding]::ASCII.GetString($orig, 4, 8) -ne 'eGON.BT0') { throw 'boot0 magic' }
$loader = [IO.File]::ReadAllBytes($loadPath)
$magicAt = -1
$magic = [Text.Encoding]::ASCII.GetBytes('ORIGEXT1')
for ($i = 0; $i -le $loader.Length - 8; $i++) {
    $ok = $true
    for ($j = 0; $j -lt 8; $j++) { if ($loader[$i + $j] -ne $magic[$j]) { $ok = $false; break } }
    if ($ok) { $magicAt = $i; break }
}
if ($magicAt -lt 0) { throw 'extent marker missing' }
Log "LOADER $($loader.Length) marker $magicAt"

$d0 = Get-Disk -Number 0
$d1 = Get-Disk -Number 1
Log ("DISK1 {0} {1} {2}" -f $d1.FriendlyName, $d1.BusType, $d1.Size)
if ($d0.BusType -ne 'NVMe' -or $d0.Size -ne $nvmeSize -or -not $d0.IsBoot) { throw 'disk0' }
if ($d1.FriendlyName -ne 'Realtek PCIE Card Reader' -or $d1.Size -ne $diskSize -or $d1.IsBoot -or $d1.IsSystem) { throw 'disk1' }
$partD = Get-Partition -DriveLetter D
if ($partD.DiskNumber -ne 1) { throw 'D is not disk 1' }
if ($partD.Offset -ne 1048576) { throw 'D offset' }
$volLba = [uint32]($partD.Offset / 512)
$cluster = [int](Get-CimInstance Win32_Volume -Filter "DriveLetter='D:'").BlockSize
if ($cluster -lt 512 -or ($cluster % 512) -ne 0) { throw "cluster $cluster" }
$spc = [uint32]($cluster / 512)
Log "CLUSTER $cluster sectors $spc"

foreach ($letter in @('E', 'F', 'G', 'H')) {
    $upd = "${letter}:\C500_7\ePDKv100.img"
    if (Test-Path $upd) { Remove-Item -LiteralPath $upd -Force; Log "REMOVED $upd" }
}
$dir = 'D:\BOOTLOAD'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$dest = Join-Path $dir 'original.bin'
[IO.File]::WriteAllBytes($dest, $orig)
if ((Get-FileHash -Algorithm SHA256 $dest).Hash -ne $expected) { throw 'copy hash' }
Log 'COPIED original.bin'

$sig = @'
using System;
using System.Runtime.InteropServices;
public static class ExtentIo {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool DeviceIoControl(IntPtr h, uint code, byte[] inb, uint insize, byte[] outb, uint outsize, out uint ret, IntPtr ov);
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
}
'@
Add-Type -TypeDefinition $sig
$fh = [ExtentIo]::CreateFileW('\\?\D:\BOOTLOAD\original.bin', [uint32]2147483648, [uint32]7, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
if ($fh -eq [IntPtr]::new(-1)) { throw 'open file' }
$inb = New-Object byte[] 8
$outb = New-Object byte[] 512
$got = [uint32]0
$ok = [ExtentIo]::DeviceIoControl($fh, 0x90073, $inb, 8, $outb, $outb.Length, [ref]$got, [IntPtr]::Zero)
[ExtentIo]::CloseHandle($fh) | Out-Null
if (-not $ok) { throw ("extents " + [Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
$hex = ($outb[0..47] | ForEach-Object { $_.ToString('X2') }) -join ' '
Log "EXTENTRAW $hex"
$count = [BitConverter]::ToUInt32($outb, 0)
if ($count -lt 1 -or $count -gt 8) { throw "extent count $count" }
$prev = [int64]0
$pairs = @()
for ($e = 0; $e -lt $count; $e++) {
    $next = [BitConverter]::ToInt64($outb, 16 + ($e * 16))
    $lcn = [BitConverter]::ToInt64($outb, 24 + ($e * 16))
    if ($lcn -lt 0) { throw 'extent hole' }
    $nsec = [uint32](($next - $prev) * $spc)
    $abs = [uint32]($volLba + ($lcn * $spc))
    $pairs += ,@($abs, $nsec)
    Log ("EXTENT $e lba $abs count $nsec")
    $prev = $next
}
$prevSectors = [uint32]($prev * $spc)
if ($prevSectors -ne 16384) { throw "sector count $prevSectors" }

$imgLen = 0x4600
$img = New-Object byte[] $imgLen
[Buffer]::BlockCopy($orig, 0, $img, 0, 0x3600)
[Buffer]::BlockCopy($loader, 0, $img, 0x3600, $loader.Length)
[Buffer]::BlockCopy([BitConverter]::GetBytes([Convert]::ToUInt32('EB000562', 16)), 0, $img, 0x2070, 4)
$patch = $magicAt + 8
[Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]$count), 0, $img, 0x3600 + $patch, 4)
for ($e = 0; $e -lt $count; $e++) {
    [Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]$pairs[$e][0]), 0, $img, 0x3600 + $patch + 4 + ($e * 4), 4)
    [Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]$pairs[$e][1]), 0, $img, 0x3600 + $patch + 4 + 32 + ($e * 4), 4)
}
[Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]$imgLen), 0, $img, 16, 4)
[Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]0x5F0A6C39), 0, $img, 12, 4)
$sum = [uint64]0
for ($i = 0; $i -lt $imgLen; $i += 4) { $sum = ($sum + [uint64][BitConverter]::ToUInt32($img, $i)) % 4294967296 }
$sum32 = [Convert]::ToUInt32(([int64]$sum) -band 4294967295)
[Buffer]::BlockCopy([BitConverter]::GetBytes($sum32), 0, $img, 12, 4)
Log ("BOOT checksum " + $sum32.ToString('X8') + " length $imgLen")

$access = [uint32]2147483648 -bor [uint32]1073741824
function Open-Dev([string]$path) {
    $h = [ExtentIo]::CreateFileW($path, $access, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { throw "open $path" }
    return $h
}
function Read-At([IntPtr]$h, [int64]$off, [int]$n) {
    $pos = [int64]0
    if (-not [ExtentIo]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek $off" }
    $buf = New-Object byte[] $n
    $nread = [uint32]0
    if (-not [ExtentIo]::ReadFile($h, $buf, [uint32]$n, [ref]$nread, [IntPtr]::Zero) -or $nread -ne $n) { throw "read $off" }
    return $buf
}
function Write-At([IntPtr]$h, [int64]$off, [byte[]]$buf) {
    $pos = [int64]0
    if (-not [ExtentIo]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seekw $off" }
    $nw = [uint32]0
    if (-not [ExtentIo]::WriteFile($h, $buf, [uint32]$buf.Length, [ref]$nw, [IntPtr]::Zero) -or $nw -ne $buf.Length) { throw "write $off" }
}

$vols = @()
$disk = [IntPtr]::Zero
try {
    foreach ($letter in @('D', 'E', 'F', 'G', 'H')) {
        $vh = Open-Dev ("\\.\" + $letter + ":")
        $vols += $vh
        $ret = [uint32]0
        [ExtentIo]::DeviceIoControl($vh, 0x90018, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero) | Out-Null
        $gone = [ExtentIo]::DeviceIoControl($vh, 0x90020, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero)
        Log "DISMOUNT $letter $gone"
        if (-not $gone) { throw "dismount $letter" }
    }
    $disk = Open-Dev '\\.\PhysicalDrive1'
    $probe = Read-At $disk ([int64]$pairs[0][0] * 512) 512
    for ($i = 0; $i -lt 512; $i++) { if ($probe[$i] -ne $orig[$i]) { throw "backup lba mismatch $i" } }
    Log 'BACKUP sector matches the original image'
    $old = Read-At $disk $bootOff 512
    Log ("OLD " + [Text.Encoding]::ASCII.GetString($old, 4, 8))
    [IO.File]::WriteAllBytes((Join-Path $proj 'sdcard\diag\boot-slot-before-orig.bin'), (Read-At $disk $bootOff $imgLen))
    $mbr = Read-At $disk 0 512
    if ($mbr[510] -ne 0x55 -or $mbr[511] -ne 0xAA) { throw 'mbr' }
    Write-At $disk $bootOff $img
    if (-not [ExtentIo]::FlushFileBuffers($disk)) { throw 'flush' }
    $back = Read-At $disk $bootOff $imgLen
    for ($i = 0; $i -lt $imgLen; $i++) { if ($back[$i] -ne $img[$i]) { throw "boot readback $i" } }
    $mbr2 = Read-At $disk 0 512
    for ($i = 0; $i -lt 512; $i++) { if ($mbr2[$i] -ne $mbr[$i]) { throw 'mbr changed' } }
    Log 'BOOT readback ok'
    $ret = [uint32]0
    $ejected = [ExtentIo]::DeviceIoControl($disk, 0x2D4808, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero)
    Log "EJECT $ejected"
    Log 'DONE'
} finally {
    foreach ($h in $vols) { [ExtentIo]::CloseHandle($h) | Out-Null }
    if ($disk -ne [IntPtr]::Zero) { [ExtentIo]::CloseHandle($disk) | Out-Null }
}
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
}
exit 0
