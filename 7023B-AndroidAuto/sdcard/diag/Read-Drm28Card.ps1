# Read-only. Confirms Disk 1 is the DRM28 card and maps empty sectors.
$ErrorActionPreference = "Stop"
$out = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\drm28-card-read.txt"
function Log($m) { Add-Content -Path $out -Value $m -Encoding utf8 }

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $self = $MyInvocation.MyCommand.Path
    $p = Start-Process -FilePath "powershell.exe" -Verb RunAs -Wait -PassThru -ArgumentList @(
        "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $self
    )
    if (-not $p -or $p.ExitCode -ne 0) { throw "elevated read failed: $($p.ExitCode)" }
    Get-Content $out
    exit 0
}

"" | Set-Content $out -Encoding utf8
$diskSize = [int64]127865454592
$nvmeSize = [int64]1024209543168
$d1 = Get-Disk -Number 1
$d0 = Get-Disk -Number 0
Log ("DISK1 name={0} bus={1} size={2} boot={3} system={4}" -f $d1.FriendlyName, $d1.BusType, $d1.Size, $d1.IsBoot, $d1.IsSystem)
Log ("DISK0 name={0} bus={1} size={2} boot={3}" -f $d0.FriendlyName, $d0.BusType, $d0.Size, $d0.IsBoot)
if ($d0.BusType -ne "NVMe" -or $d0.Size -ne $nvmeSize -or -not $d0.IsBoot) { Log "ABORT disk0"; exit 10 }
if ($d1.FriendlyName -ne "Realtek PCIE Card Reader" -or $d1.Size -ne $diskSize -or $d1.IsBoot -or $d1.IsSystem -or $d1.BusType -ne "SCSI") { Log "ABORT disk1"; exit 11 }

$sig = @'
using System;
using System.Runtime.InteropServices;
public static class DiskReadDrm28 {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool ReadFile(IntPtr h, byte[] buf, uint n, out uint read, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool SetFilePointerEx(IntPtr h, long dist, out long pos, uint method);
}
'@
Add-Type -TypeDefinition $sig
$h = [DiskReadDrm28]::CreateFileW("\\.\PhysicalDrive1", [uint32]2147483648, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
if ($h -eq [IntPtr]::new(-1)) { Log "ABORT open $($([Runtime.InteropServices.Marshal]::GetLastWin32Error()))"; exit 13 }

function Read-At([int64]$off, [int]$n) {
    $pos = [int64]0
    if (-not [DiskReadDrm28]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek $off" }
    $b = New-Object byte[] $n
    $got = [uint32]0
    if (-not [DiskReadDrm28]::ReadFile($h, $b, [uint32]$n, [ref]$got, [IntPtr]::Zero) -or $got -ne $n) {
        throw "read $off $([Runtime.InteropServices.Marshal]::GetLastWin32Error())"
    }
    return $b
}

try {
    $boot = Read-At 8192 16384
    $magic = [Text.Encoding]::ASCII.GetString($boot, 4, 8)
    $sum = [BitConverter]::ToUInt32($boot, 12)
    $len = [BitConverter]::ToUInt32($boot, 16)
    $ascii = [Text.Encoding]::ASCII.GetString($boot)
    $id = [regex]::Match($ascii, "DRM[0-9]{2}-[0-9A-Z]+").Value
    $sha = [Security.Cryptography.SHA256]::Create().ComputeHash($boot[0..($len - 1)])
    $shaHex = ([BitConverter]::ToString($sha) -replace "-","")
    Log "BOOT magic=$magic id=$id checksum=$('{0:X8}' -f $sum) length=$len sha256=$shaHex"
    $mbr = Read-At 0 512
    Log ("MBR55 {0:X2}{1:X2} slot0={2} slot1={3}" -f $mbr[510], $mbr[511], [BitConverter]::ToUInt32($mbr, 454), [BitConverter]::ToUInt32($mbr, 470))
    $ub = Read-At 40960 512
    Log ("UBOOT {0:X8}" -f [BitConverter]::ToUInt32($ub, 0))
    $pad = Read-At 24576 512
    $padff = 0
    foreach ($x in $pad) { if ($x -eq 255) { $padff++ } }
    Log "PAD48 ff=$padff"

    function Show-Sec([int]$lba) {
        $sec = Read-At ([int64]$lba * 512) 512
        $nz = 0
        $all0 = $true
        $allff = $true
        foreach ($x in $sec) {
            if ($x -ne 0) { $all0 = $false; $nz++ }
            if ($x -ne 255) { $allff = $false }
        }
        if ($all0) { Log "LBA $lba ZERO"; return }
        if ($allff) { Log "LBA $lba FF"; return }
        $tag = [Text.Encoding]::ASCII.GetString($sec, 0, 8) -replace "[^\x20-\x7e]", "."
        $bid = ([Text.Encoding]::ASCII.GetString($sec, 8, 16) -replace "[^\x20-\x7e]", "").Trim()
        $note = ([Text.Encoding]::ASCII.GetString($sec, 80, 24) -replace "[^\x20-\x7e]", "").Trim()
        $a = [BitConverter]::ToUInt32($sec, 40)
        $b = [BitConverter]::ToUInt32($sec, 44)
        $c = [BitConverter]::ToUInt32($sec, 48)
        $d = [BitConverter]::ToUInt32($sec, 52)
        $w160 = [BitConverter]::ToUInt32($sec, 160)
        $w164 = [BitConverter]::ToUInt32($sec, 164)
        $w168 = [BitConverter]::ToUInt32($sec, 168)
        $w172 = [BitConverter]::ToUInt32($sec, 172)
        $w176 = [BitConverter]::ToUInt32($sec, 176)
        $w180 = [BitConverter]::ToUInt32($sec, 180)
        Log ("LBA {0} nz={1} tag={2} id={3} note={4} a={5:X8} b={6:X8} c={7:X8} d={8:X8} w160={9:X8} w164={10:X8} w168={11:X8} w172={12:X8} w176={13:X8} w180={14:X8}" -f $lba, $nz, $tag, $bid, $note, $a, $b, $c, $d, $w160, $w164, $w168, $w172, $w176, $w180)
    }
    foreach ($lba in 1711..1719) { Show-Sec $lba }
    foreach ($lba in 1781..1799) { Show-Sec $lba }

    # First sectors of both SPI copies. Read only, do not dump the chips.
    $spiA = Read-At ([int64]16819666 * 512) 512
    $spiB = Read-At ([int64]16820640 * 512) 512
    Log ("SPIA16 " + (([BitConverter]::ToString($spiA[0..15]))))
    Log ("SPIB16 " + (([BitConverter]::ToString($spiB[0..15]))))

    # Map zero runs from sector 90 through 2200, 64 sectors at a time.
    $zeroStart = -1
    for ($base = 90; $base -lt 2200; $base += 64) {
        $chunk = Read-At ([int64]$base * 512) (64 * 512)
        for ($i = 0; $i -lt 64; $i++) {
            $s = $base + $i
            if ($s -ge 2200) { break }
            $all0 = $true
            $o = $i * 512
            for ($k = 0; $k -lt 512; $k++) {
                if ($chunk[$o + $k] -ne 0) { $all0 = $false; break }
            }
            if ($all0) {
                if ($zeroStart -lt 0) { $zeroStart = $s }
            } elseif ($zeroStart -ge 0) {
                Log ("ZERO {0}-{1}" -f $zeroStart, ($s - 1))
                $zeroStart = -1
            }
        }
    }
    if ($zeroStart -ge 0) { Log ("ZERO {0}-2199" -f $zeroStart) }
    Log "READ DONE"
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
} finally {
    [DiskReadDrm28]::CloseHandle($h) | Out-Null
}
exit 0
