# Writes the boot-and-flash recovery onto Disk 1.
# The program on the card copies the original 8 MiB image onto SPI NOR.
# It does not write Disk 0, does not select an MCU update, and does not
# place a firmware-update package on the card.
$ErrorActionPreference = 'Stop'
$proj = 'C:\Users\School\Documents\Android-auto\wt-spi-104c\7023B-AndroidAuto'
$log = Join-Path $proj 'sdcard\diag\spirec-install.txt'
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
$logOff = [int64](2000 * 512)
$origPath = 'C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\firmware\original\spi-original.bin'
$loadPath = Join-Path $proj 'sdcard\diag\sram-spirec\flash.bin'
$expected = '0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498'
$build = 'SPIREC-20261216A'

$orig = [IO.File]::ReadAllBytes($origPath)
if ($orig.Length -ne 8388608) { throw 'original size' }
$shaHex = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($orig))) -replace '-', ''
if ($shaHex -ne $expected) { throw "original hash $shaHex" }
if ([Text.Encoding]::ASCII.GetString($orig, 4, 8) -ne 'eGON.BT0') { throw 'boot0 magic' }
if ([BitConverter]::ToUInt32($orig, 16) -ne 0x3600) { throw 'boot0 length' }
Log "ORIGINAL $shaHex bytes $($orig.Length)"

$loader = [IO.File]::ReadAllBytes($loadPath)
if ($loader.Length -lt 64 -or $loader.Length -gt 0x3200) { throw "loader length $($loader.Length)" }
$magic = [Text.Encoding]::ASCII.GetBytes('ORIGEXT1')
$magicAt = -1
for ($i = 0; $i -le $loader.Length - 8; $i++) {
    $ok = $true
    for ($j = 0; $j -lt 8; $j++) { if ($loader[$i + $j] -ne $magic[$j]) { $ok = $false; break } }
    if ($ok) { $magicAt = $i; break }
}
if ($magicAt -lt 0 -or ($magicAt + 140) -gt $loader.Length) { throw 'extent marker missing' }
Log "LOADER $($loader.Length) marker $magicAt build $build"

$d0 = Get-Disk -Number 0
$d1 = Get-Disk -Number 1
Log ("DISK1 {0} {1} {2} boot={3} system={4}" -f $d1.FriendlyName, $d1.BusType, $d1.Size, $d1.IsBoot, $d1.IsSystem)
Log ("DISK0 {0} {1} {2} boot={3}" -f $d0.FriendlyName, $d0.BusType, $d0.Size, $d0.IsBoot)
if ($d0.BusType -ne 'NVMe' -or $d0.Size -ne $nvmeSize -or -not $d0.IsBoot) { throw 'disk0' }
if ($d1.FriendlyName -ne 'Realtek PCIE Card Reader' -or $d1.BusType -ne 'SCSI' -or $d1.Size -ne $diskSize -or $d1.IsBoot -or $d1.IsSystem) { throw 'disk1' }
$removable = @(Get-Disk | Where-Object { -not $_.IsBoot -and -not $_.IsSystem })
if ($removable.Count -ne 1 -or $removable[0].Number -ne 1) { throw 'removable set' }
$partD = Get-Partition -DriveLetter D
if ($partD.DiskNumber -ne 1) { throw 'D is not disk 1' }
if ($partD.Offset -ne 1048576) { throw 'D offset' }
$volLba = [uint32]($partD.Offset / 512)
$cluster = [int](Get-CimInstance Win32_Volume -Filter "DriveLetter='D:'").BlockSize
if ($cluster -lt 512 -or ($cluster % 512) -ne 0) { throw "cluster $cluster" }
$spc = [uint32]($cluster / 512)
Log "CLUSTER $cluster sectors $spc volumeLba $volLba"

foreach ($letter in @('E', 'F', 'G', 'H')) {
    $upd = "${letter}:\C500_7\ePDKv100.img"
    if (Test-Path -LiteralPath $upd) { throw "update package still present: $upd" }
}

$dir = 'D:\SPIREC'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$dest = Join-Path $dir 'original.bin'
$in = [IO.File]::Open($origPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
$out = [IO.File]::Create($dest)
try { $in.CopyTo($out); $out.Flush($true) } finally { $out.Close(); $in.Close() }
$copyHash = (Get-FileHash -Algorithm SHA256 -LiteralPath $dest).Hash
if ($copyHash -ne $expected) { throw "copy hash $copyHash" }
Log 'COPIED D:\SPIREC\original.bin'

$sig = @'
using System;
using System.Runtime.InteropServices;
public static class SpiRecIo {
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
$fh = [SpiRecIo]::CreateFileW('\\?\D:\SPIREC\original.bin', [uint32]2147483648, [uint32]7, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
if ($fh -eq [IntPtr]::new(-1)) { throw 'open copied file' }
$inb = New-Object byte[] 8
$outb = New-Object byte[] 1024
$got = [uint32]0
$ok = [SpiRecIo]::DeviceIoControl($fh, 0x90073, $inb, 8, $outb, $outb.Length, [ref]$got, [IntPtr]::Zero)
[SpiRecIo]::CloseHandle($fh) | Out-Null
if (-not $ok) { throw ("extents " + [Runtime.InteropServices.Marshal]::GetLastWin32Error()) }
$count = [BitConverter]::ToUInt32($outb, 0)
if ($count -lt 1 -or $count -gt 16) { throw "extent count $count" }
$prev = [int64]0
$pairs = @()
for ($e = 0; $e -lt $count; $e++) {
    $next = [BitConverter]::ToInt64($outb, 16 + ($e * 16))
    $lcn = [BitConverter]::ToInt64($outb, 24 + ($e * 16))
    if ($lcn -lt 0) { throw 'extent hole' }
    if ($next -le $prev) { throw 'extent order' }
    $nsec = [uint32](($next - $prev) * $spc)
    $abs = [uint32]($volLba + ($lcn * $spc))
    $pairs += ,@($abs, $nsec)
    Log ("EXTENT $e lba $abs count $nsec")
    $prev = $next
}
if ([uint32]($prev * $spc) -ne 16384) { throw "sector count $([uint32]($prev * $spc))" }

$imgLen = 0x3600 + $loader.Length
if (($imgLen % 512) -ne 0) { $imgLen = ($imgLen + 511) -band -bnot 511 }
if ($imgLen -gt 0x6800) { throw "image length $imgLen" }
$img = New-Object byte[] $imgLen
[Buffer]::BlockCopy($orig, 0, $img, 0, 0x3600)
[Buffer]::BlockCopy($loader, 0, $img, 0x3600, $loader.Length)
$pc = 0x2070 + 8
$target = 0x3600
$imm = [uint32](($target - $pc) / 4)
if ($imm -ne 0x562) { throw "branch imm $imm" }
# EB 00 05 62 is BL from 0x2070 to 0x3600. Stored little-endian.
$blBytes = [byte[]](0x62, 0x05, 0x00, 0xEB)
[Buffer]::BlockCopy($blBytes, 0, $img, 0x2070, 4)
if ([BitConverter]::ToUInt32($img, 0x2070) -ne 3942647138) { throw 'branch word' }
[Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]$count), 0, $img, 0x3600 + $magicAt + 8, 4)
for ($e = 0; $e -lt $count; $e++) {
    [Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]$pairs[$e][0]), 0, $img, 0x3600 + $magicAt + 12 + ($e * 4), 4)
    [Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]$pairs[$e][1]), 0, $img, 0x3600 + $magicAt + 12 + 64 + ($e * 4), 4)
}
[Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]$imgLen), 0, $img, 16, 4)
[Buffer]::BlockCopy([BitConverter]::GetBytes([uint32]0x5F0A6C39), 0, $img, 12, 4)
$sum = [uint64]0
$mod = [uint64]4294967296
for ($i = 0; $i -lt $imgLen; $i += 4) { $sum = ($sum + [uint64][BitConverter]::ToUInt32($img, $i)) % $mod }
$sum32 = [uint32]$sum
[Buffer]::BlockCopy([BitConverter]::GetBytes($sum32), 0, $img, 12, 4)
$check = [uint64]0
for ($i = 0; $i -lt $imgLen; $i += 4) {
    $word = [uint64][BitConverter]::ToUInt32($img, $i)
    if ($i -eq 12) { $word = 0x5F0A6C39 }
    $check = ($check + $word) % $mod
}
if ([uint32]$check -ne $sum32) { throw 'checksum identity' }
for ($i = 0; $i -lt 0x3600; $i++) {
    if ($i -ge 12 -and $i -lt 20) { continue }
    if ($i -ge 0x2070 -and $i -lt 0x2074) { continue }
    if ($img[$i] -ne $orig[$i]) { throw "boot0 byte $i" }
}
Log ("BOOT checksum {0:X8} length {1} sectors {2} through {3}" -f $sum32, $imgLen, 16, (16 + ($imgLen / 512) - 1))

$wait = New-Object byte[] 512
$waitText = [Text.Encoding]::ASCII.GetBytes("SPIREC1`0SPIREC-20261216A stage=0 WAITING")
[Buffer]::BlockCopy($waitText, 0, $wait, 0, $waitText.Length)

$access = [uint32]2147483648 -bor [uint32]1073741824
function Open-Dev([string]$path) {
    $h = [SpiRecIo]::CreateFileW($path, $access, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { throw "open $path $($([Runtime.InteropServices.Marshal]::GetLastWin32Error()))" }
    return $h
}
function Read-At([IntPtr]$h, [int64]$off, [int]$n) {
    $pos = [int64]0
    if (-not [SpiRecIo]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek $off" }
    $buf = New-Object byte[] $n
    $nread = [uint32]0
    if (-not [SpiRecIo]::ReadFile($h, $buf, [uint32]$n, [ref]$nread, [IntPtr]::Zero) -or $nread -ne $n) { throw "read $off" }
    return $buf
}
function Write-At([IntPtr]$h, [int64]$off, [byte[]]$buf) {
    $pos = [int64]0
    if (-not [SpiRecIo]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seekw $off" }
    $nw = [uint32]0
    if (-not [SpiRecIo]::WriteFile($h, $buf, [uint32]$buf.Length, [ref]$nw, [IntPtr]::Zero) -or $nw -ne $buf.Length) { throw "write $off" }
}

$vols = @()
$disk = [IntPtr]::Zero
try {
    foreach ($letter in @('D', 'E', 'F', 'G', 'H')) {
        $vh = Open-Dev ("\\.\" + $letter + ":")
        $vols += $vh
        $ret = [uint32]0
        [SpiRecIo]::DeviceIoControl($vh, 0x90018, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero) | Out-Null
        $gone = [SpiRecIo]::DeviceIoControl($vh, 0x90020, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero)
        Log "DISMOUNT $letter $gone"
        if (-not $gone) { throw "dismount $letter" }
    }
    $disk = Open-Dev '\\.\PhysicalDrive1'
    $ih = [Security.Cryptography.IncrementalHash]::CreateHash([Security.Cryptography.HashAlgorithmName]::SHA256)
    $left = 8388608
    foreach ($pair in $pairs) {
        $lba = [int64]$pair[0]
        $nsec = [int]$pair[1]
        $posSec = 0
        while ($posSec -lt $nsec) {
            $nsecNow = [Math]::Min(128, $nsec - $posSec)
            $bytes = Read-At $disk (($lba + $posSec) * 512) ($nsecNow * 512)
            $take = [Math]::Min($bytes.Length, $left)
            if ($take -le 0) { throw 'raw longer than image' }
            if ($take -ne $bytes.Length) {
                $slice = New-Object byte[] $take
                [Buffer]::BlockCopy($bytes, 0, $slice, 0, $take)
                $ih.AppendData($slice)
            } else {
                $ih.AppendData($bytes)
            }
            $left -= $take
            $posSec += $nsecNow
        }
    }
    if ($left -ne 0) { throw "raw short $left" }
    $rawHash = ([BitConverter]::ToString($ih.GetHashAndReset())) -replace '-', ''
    if ($rawHash -ne $expected) { throw "raw extent hash $rawHash" }
    Log 'EXTENTS match the original image'

    $old = Read-At $disk $bootOff $imgLen
    [IO.File]::WriteAllBytes((Join-Path $proj 'sdcard\diag\boot-slot-before-spirec.bin'), $old)
    Log ("OLD " + [Text.Encoding]::ASCII.GetString($old, 4, 8))
    $mbr = Read-At $disk 0 512
    if ($mbr[510] -ne 0x55 -or $mbr[511] -ne 0xAA) { throw 'mbr' }
    Write-At $disk $bootOff $img
    Write-At $disk $logOff $wait
    if (-not [SpiRecIo]::FlushFileBuffers($disk)) { throw 'flush' }
    $back = Read-At $disk $bootOff $imgLen
    for ($i = 0; $i -lt $imgLen; $i++) {
        if ($back[$i] -ne $img[$i]) {
            Write-At $disk $bootOff $old
            [SpiRecIo]::FlushFileBuffers($disk) | Out-Null
            throw "boot readback $i"
        }
    }
    $logBack = Read-At $disk $logOff 512
    for ($i = 0; $i -lt 512; $i++) { if ($logBack[$i] -ne $wait[$i]) { throw "log readback $i" } }
    $mbr2 = Read-At $disk 0 512
    for ($i = 0; $i -lt 512; $i++) { if ($mbr2[$i] -ne $mbr[$i]) { throw 'mbr changed' } }
    Log 'BOOT readback ok'
    Log 'LOG sector 2000 WAITING'
    $ret = [uint32]0
    $ejected = [SpiRecIo]::DeviceIoControl($disk, 0x2D4808, $null, 0, $null, 0, [ref]$ret, [IntPtr]::Zero)
    Log "EJECT $ejected"
    if (-not $ejected) { throw 'eject' }
    Log 'DONE'
} finally {
    foreach ($h in $vols) { if ($h -ne [IntPtr]::Zero) { [SpiRecIo]::CloseHandle($h) | Out-Null } }
    if ($disk -ne [IntPtr]::Zero) { [SpiRecIo]::CloseHandle($disk) | Out-Null }
}
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
}
exit 0
