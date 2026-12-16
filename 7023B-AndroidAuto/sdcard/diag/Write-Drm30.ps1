# Installs DRM30 on Disk 1. Writes the second stage into empty sectors
# 1920-1927, then the boot image at byte offset 8192. Does not format,
# does not touch the partition table, and does not write a preserved record.
$ErrorActionPreference = "Stop"
$out = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\drm30-install.txt"
function Log($m) { Add-Content -Path $out -Value $m -Encoding utf8 }

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $self = $MyInvocation.MyCommand.Path
    $p = Start-Process -FilePath "powershell.exe" -Verb RunAs -Wait -PassThru -ArgumentList @(
        "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $self
    )
    if (-not $p -or $p.ExitCode -ne 0) { throw "elevated write failed: $($p.ExitCode)" }
    Get-Content $out
    exit 0
}

"" | Set-Content $out -Encoding utf8
Log "START"
try {
$root = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\sram-drm30"
$keep29 = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\sram-drm29\card-drm29-sectors-1912-1919.bin"
$imgPath = Join-Path $root "sram-drm30.img"
$packPath = Join-Path $root "stage2.pack"
$diskSize = [int64]127865454592
$nvmeSize = [int64]1024209543168
$bootOff = [int64]8192
$stageOff = [int64]1920 * 512

$img = [IO.File]::ReadAllBytes($imgPath)
$pack = [IO.File]::ReadAllBytes($packPath)
if ($img.Length -ne 7680) { Log "ABORT image size"; exit 2 }
if ($pack.Length -ne 4096) { Log "ABORT pack size"; exit 2 }
if ([Text.Encoding]::ASCII.GetString($img, 4, 8) -ne "eGON.BT0") { Log "ABORT magic"; exit 2 }
if ([BitConverter]::ToUInt32($img, 16) -ne 7680) { Log "ABORT length field"; exit 2 }
if ([Text.Encoding]::ASCII.GetString($img) -notmatch "DRM30-20261216A") { Log "ABORT build id"; exit 2 }
$copy = $img.Clone()
[BitConverter]::GetBytes([uint32]0x5F0A6C39).CopyTo($copy, 12)
$calc = [uint64]0
for ($i = 0; $i -lt $copy.Length; $i += 4) { $calc = ($calc + [uint64][BitConverter]::ToUInt32($copy, $i)) -band 4294967295 }
$stored = [BitConverter]::ToUInt32($img, 12)
if ([uint32]$calc -ne $stored -or ('{0:X8}' -f $stored) -ne '09C1445F') { Log "ABORT checksum"; exit 2 }
if ([BitConverter]::ToUInt32($pack, 0) -ne 0x32534D44) { Log "ABORT pack magic"; exit 2 }
if ([BitConverter]::ToUInt32($pack, 4) -ne 3582) { Log "ABORT pack length"; exit 2 }
if (('{0:X8}' -f [BitConverter]::ToUInt32($pack, 8)) -ne '43688A00') { Log "ABORT pack crc"; exit 2 }
if (('{0:X8}' -f [BitConverter]::ToUInt32($pack, 12)) -ne '80000000') { Log "ABORT pack entry"; exit 2 }
$sha = [Security.Cryptography.SHA256]::Create().ComputeHash($img)
$shaHex = ([BitConverter]::ToString($sha) -replace "-","")
if ($shaHex -ne "7AC2264F7EAACB88CC41D3E455D86A61D41B125947510EC1DE3E563E4A3D7011") { Log "ABORT sha"; exit 2 }
Log "IMAGE DRM30-20261216A checksum=09C1445F length=7680 sha256=$shaHex"
Log "PACK bytes=3582 crc=43688A00 entry=80000000 sectors=1920-1927"

$d1 = Get-Disk -Number 1
$d0 = Get-Disk -Number 0
Log ("DISK1 name={0} bus={1} size={2} boot={3} system={4}" -f $d1.FriendlyName, $d1.BusType, $d1.Size, $d1.IsBoot, $d1.IsSystem)
Log ("DISK0 name={0} bus={1} size={2} boot={3}" -f $d0.FriendlyName, $d0.BusType, $d0.Size, $d0.IsBoot)
if ($d0.BusType -ne "NVMe" -or $d0.Size -ne $nvmeSize -or -not $d0.IsBoot) { Log "ABORT disk0"; exit 10 }
if ($d1.FriendlyName -ne "Realtek PCIE Card Reader" -or $d1.Size -ne $diskSize -or $d1.IsBoot -or $d1.IsSystem -or $d1.BusType -ne "SCSI") { Log "ABORT disk1"; exit 11 }
$removable = @(Get-Disk | Where-Object { -not $_.IsBoot -and -not $_.IsSystem })
if ($removable.Count -ne 1 -or $removable[0].Number -ne 1) { Log "ABORT removable set"; exit 12 }

$sig = @'
using System;
using System.Runtime.InteropServices;
public static class DiskIoDrm29 {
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
    $h = [DiskIoDrm29]::CreateFileW($path, $access, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { throw "CreateFile $path failed: $([Runtime.InteropServices.Marshal]::GetLastWin32Error())" }
    return $h
}
function Read-At([IntPtr]$h, [int64]$off, [int]$n) {
    if (($off % 512) -ne 0 -or ($n % 512) -ne 0) { throw "unaligned $off $n" }
    $pos = [int64]0
    if (-not [DiskIoDrm29]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek $off" }
    $b = New-Object byte[] $n
    $got = [uint32]0
    if (-not [DiskIoDrm29]::ReadFile($h, $b, [uint32]$n, [ref]$got, [IntPtr]::Zero) -or $got -ne $n) {
        throw "read $off failed $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
    }
    return $b
}
function Write-At([IntPtr]$h, [int64]$off, [byte[]]$b) {
    if (($off % 512) -ne 0 -or ($b.Length % 512) -ne 0) { throw "unaligned write $off $($b.Length)" }
    $pos = [int64]0
    if (-not [DiskIoDrm29]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek write $off" }
    $wrote = [uint32]0
    if (-not [DiskIoDrm29]::WriteFile($h, $b, [uint32]$b.Length, [ref]$wrote, [IntPtr]::Zero) -or $wrote -ne $b.Length) {
        throw "write $off failed $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
    }
}
function Same([byte[]]$a, [byte[]]$b) {
    if ($a.Length -ne $b.Length) { return $false }
    for ($i = 0; $i -lt $a.Length; $i++) { if ($a[$i] -ne $b[$i]) { return $false } }
    return $true
}
function All-Zero([byte[]]$b) {
    foreach ($x in $b) { if ($x -ne 0) { return $false } }
    return $true
}

$letters = @(Get-Partition -DiskNumber 1 -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter } | ForEach-Object { [string]$_.DriveLetter })
Log ("VOLUMES " + ($letters -join ","))
$vols = @()
$disk = [IntPtr]::Zero
try {
    foreach ($letter in $letters) {
        $vh = Open-Dev ("\\.\" + $letter + ":")
        $vols += $vh
        $ret = [uint32]0
        $locked = [DiskIoDrm29]::DeviceIoControl($vh, 0x90018, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, [ref]$ret, [IntPtr]::Zero)
        $gone = [DiskIoDrm29]::DeviceIoControl($vh, 0x90020, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, [ref]$ret, [IntPtr]::Zero)
        Log "VOLUME $letter lock=$locked dismount=$gone"
        if (-not $gone) { throw "could not dismount $letter" }
    }
    $disk = Open-Dev "\\.\PhysicalDrive1"
    $lenBuf = [Runtime.InteropServices.Marshal]::AllocHGlobal(8)
    try {
        $ret = [uint32]0
        if (-not [DiskIoDrm29]::DeviceIoControl($disk, 0x7405C, [IntPtr]::Zero, 0, $lenBuf, 8, [ref]$ret, [IntPtr]::Zero)) {
            throw "disk length ioctl failed"
        }
        $gotLen = [Runtime.InteropServices.Marshal]::ReadInt64($lenBuf)
    } finally { [Runtime.InteropServices.Marshal]::FreeHGlobal($lenBuf) }
    Log "DISKLEN $gotLen"
    if ($gotLen -ne $diskSize) { throw "disk length mismatch" }

    $mbr = Read-At $disk 0 512
    if ($mbr[510] -ne 0x55 -or $mbr[511] -ne 0xAA) { throw "mbr signature" }
    if ($mbr[446 + 4] -ne 0x0C -or [BitConverter]::ToUInt32($mbr, 454) -ne 16779264) { throw "slot0 changed" }
    if ($mbr[446 + 16 + 4] -ne 0x07 -or [BitConverter]::ToUInt32($mbr, 470) -ne 2048) { throw "slot1 changed" }
    $old = Read-At $disk $bootOff 7680
    if ([Text.Encoding]::ASCII.GetString($old, 4, 8) -ne "eGON.BT0") { throw "card eGON missing" }
    if (('{0:X8}' -f [BitConverter]::ToUInt32($old, 12)) -ne '96BACC01' -or [BitConverter]::ToUInt32($old, 16) -ne 7680) { throw "card is not DRM29" }
    if ([Text.Encoding]::ASCII.GetString($old) -notmatch "DRM29-20261216A") { throw "card build id is not DRM29" }
    Log "CARD currently DRM29-20261216A checksum 96BACC01"
    $pad = Read-At $disk 24576 512
    foreach ($x in $pad) { if ($x -ne 255) { throw "pad sector 48 is not empty" } }
    $ub = Read-At $disk 40960 512
    if ([BitConverter]::ToUInt32($ub, 0) -ne 0x56190527) { throw "u-boot magic missing" }
    $gap = Read-At $disk (1600 * 512) 1024
    $hole = Read-At $disk (1920 * 512) (16 * 512)
    if (-not (All-Zero $hole)) { throw "sectors 1920-1935 are not empty" }
    $keepLog = Read-At $disk (1912 * 512) (8 * 512)
    $saved = [IO.File]::ReadAllBytes($keep29)
    if (-not (Same $keepLog $saved)) { throw "sectors 1912-1919 differ from the saved copy" }
    $keepStage = Read-At $disk (1711 * 512) (9 * 512)
    $keepRec = Read-At $disk (1781 * 512) (18 * 512)
    $keepDrm29 = Read-At $disk (1903 * 512) (9 * 512)
    $keep1936 = Read-At $disk (1936 * 512) 512
    $spiA = Read-At $disk ([int64]16819666 * 512) 512
    $spiB = Read-At $disk ([int64]16820640 * 512) 512
    $tail = Read-At $disk ($bootOff + 7680) (24576 - 8192 - 7680)
    [IO.File]::WriteAllBytes((Join-Path $root "card-drm29-before-drm30.bin"), $old)
    Log "SAVED previous boot image"

    Write-At $disk $stageOff $pack
    if (-not [DiskIoDrm29]::FlushFileBuffers($disk)) { throw "flush stage failed" }
    $stageBack = Read-At $disk $stageOff $pack.Length
    if (-not (Same $stageBack $pack)) { throw "stage readback mismatch" }
    Log "STAGE readback matches sectors 1920-1927"

    Write-At $disk $bootOff $img
    if (-not [DiskIoDrm29]::FlushFileBuffers($disk)) { throw "flush image failed" }
    $imgBack = Read-At $disk $bootOff $img.Length
    if (-not (Same $imgBack $img)) { throw "image readback mismatch" }
    Log "BOOT readback matches offset 8192"

    if (-not (Same (Read-At $disk 0 512) $mbr)) { throw "mbr changed" }
    if (-not (Same (Read-At $disk 24576 512) $pad)) { throw "pad changed" }
    if (-not (Same (Read-At $disk 40960 512) $ub)) { throw "u-boot changed" }
    if (-not (Same (Read-At $disk (1600 * 512) 1024) $gap)) { throw "gap 1600 changed" }
    if (-not (Same (Read-At $disk (1711 * 512) (9 * 512)) $keepStage)) { throw "old stage 1711 changed" }
    if (-not (Same (Read-At $disk (1781 * 512) (18 * 512)) $keepRec)) { throw "records 1781-1798 changed" }
    if (-not (Same (Read-At $disk (1903 * 512) (9 * 512)) $keepDrm29)) { throw "DRM29 stage 1903 changed" }
    if (-not (Same (Read-At $disk (1912 * 512) (8 * 512)) $keepLog)) { throw "DRM29 log 1912-1919 changed" }
    if (-not (All-Zero (Read-At $disk (1928 * 512) (8 * 512)))) { throw "sectors 1928-1935 were written" }
    if (-not (Same (Read-At $disk (1936 * 512) 512) $keep1936)) { throw "sector 1936 changed" }
    if (-not (Same (Read-At $disk ([int64]16819666 * 512) 512) $spiA)) { throw "spi-a header changed" }
    if (-not (Same (Read-At $disk ([int64]16820640 * 512) 512) $spiB)) { throw "spi-b header changed" }
    if (-not (Same (Read-At $disk ($bootOff + 7680) $tail.Length) $tail)) { throw "bytes after the image changed" }
    $backSum = [BitConverter]::ToUInt32((Read-At $disk $bootOff 512), 12)
    $backId = [regex]::Match([Text.Encoding]::ASCII.GetString((Read-At $disk $bootOff 7680)), "DRM30-20261216A").Value
    Log "VERIFY preserves held. boot checksum=$('{0:X8}' -f $backSum) id=$backId"

    $ret = [uint32]0
    $ejected = [DiskIoDrm29]::DeviceIoControl($disk, 0x2D4808, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, [ref]$ret, [IntPtr]::Zero)
    Log "EJECT $ejected"
    if (-not $ejected) { throw "eject failed" }
    Log "DONE"
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
} finally {
    foreach ($h in $vols) { [DiskIoDrm29]::CloseHandle($h) | Out-Null }
    if ($disk -ne [IntPtr]::Zero) { [DiskIoDrm29]::CloseHandle($disk) | Out-Null }
}
} catch {
    Log ("SETUP " + $_.Exception.Message)
    exit 1
}
exit 0
