# Confirms DRM29 is still on Disk 1, then ejects the card.
$ErrorActionPreference = "Stop"
$out = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\drm29-eject.txt"
function Log($m) { Add-Content -Path $out -Value $m -Encoding utf8 }
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $self = $MyInvocation.MyCommand.Path
    $p = Start-Process -FilePath "powershell.exe" -Verb RunAs -Wait -PassThru -ArgumentList @(
        "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $self
    )
    if (-not $p -or $p.ExitCode -ne 0) { throw "elevated eject failed: $($p.ExitCode)" }
    Get-Content $out
    exit 0
}
"" | Set-Content $out -Encoding utf8
$sig = @'
using System;
using System.Runtime.InteropServices;
public static class DiskIoEject29 {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
  public static extern IntPtr CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr template);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool CloseHandle(IntPtr h);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool ReadFile(IntPtr h, byte[] buf, uint n, out uint read, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool SetFilePointerEx(IntPtr h, long dist, out long pos, uint method);
  [DllImport("kernel32.dll", SetLastError=true)]
  public static extern bool DeviceIoControl(IntPtr h, uint code, IntPtr inb, uint insize, IntPtr outb, uint outsize, out uint ret, IntPtr ov);
}
'@
Add-Type -TypeDefinition $sig
function Open-Dev([string]$path, [uint32]$access) {
    $h = [DiskIoEject29]::CreateFileW($path, $access, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
    if ($h -eq [IntPtr]::new(-1)) { throw "open $path $([Runtime.InteropServices.Marshal]::GetLastWin32Error())" }
    return $h
}
$read = [uint32]2147483648
$disk = Open-Dev "\\.\PhysicalDrive1" ($read -bor [uint32]1073741824)
try {
    $pos = [int64]0
    if (-not [DiskIoEject29]::SetFilePointerEx($disk, 8192, [ref]$pos, 0)) { throw "seek" }
    $b = New-Object byte[] 7680
    $got = [uint32]0
    if (-not [DiskIoEject29]::ReadFile($disk, $b, 7680, [ref]$got, [IntPtr]::Zero) -or $got -ne 7680) { throw "read boot" }
    $id = [regex]::Match([Text.Encoding]::ASCII.GetString($b), "DRM29-20261216A").Value
    $sum = '{0:X8}' -f [BitConverter]::ToUInt32($b, 12)
    Log "BOOT id=$id checksum=$sum"
    if ($id -ne "DRM29-20261216A" -or $sum -ne "96BACC01") { throw "boot is not DRM29" }
    if (-not [DiskIoEject29]::SetFilePointerEx($disk, ([int64]1903 * 512), [ref]$pos, 0)) { throw "seek stage" }
    $s = New-Object byte[] 512
    if (-not [DiskIoEject29]::ReadFile($disk, $s, 512, [ref]$got, [IntPtr]::Zero)) { throw "read stage" }
    $magic = '{0:X8}' -f [BitConverter]::ToUInt32($s, 0)
    $crc = '{0:X8}' -f [BitConverter]::ToUInt32($s, 8)
    Log "STAGE magic=$magic crc=$crc"
    if ($magic -ne "32534D44" -or $crc -ne "1F22F0D9") { throw "stage header changed" }
    $letters = @("D","E","F","G","H")
    $vols = @()
    foreach ($letter in $letters) {
        $vh = Open-Dev ("\\.\" + $letter + ":") ($read -bor [uint32]1073741824)
        $vols += $vh
        $ret = [uint32]0
        $gone = [DiskIoEject29]::DeviceIoControl($vh, 0x90020, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, [ref]$ret, [IntPtr]::Zero)
        Log "DISMOUNT $letter $gone"
    }
    $ret = [uint32]0
    $ejected = [DiskIoEject29]::DeviceIoControl($disk, 0x2D4808, [IntPtr]::Zero, 0, [IntPtr]::Zero, 0, [ref]$ret, [IntPtr]::Zero)
    Log "EJECT $ejected"
    foreach ($h in $vols) { [DiskIoEject29]::CloseHandle($h) | Out-Null }
    if (-not $ejected) { throw "eject failed" }
    Log "DONE"
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
} finally {
    if ($disk -ne [IntPtr]::Zero) { [DiskIoEject29]::CloseHandle($disk) | Out-Null }
}
exit 0
