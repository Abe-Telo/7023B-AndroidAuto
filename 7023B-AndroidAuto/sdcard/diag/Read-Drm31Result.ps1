# Read-only decode of the DRM31 log on Disk 1.
$ErrorActionPreference = "Stop"
$out = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\drm31-result.txt"
$raw = "C:\Users\School\Documents\Android-auto\wt-drm29-da59\7023B-AndroidAuto\sdcard\diag\sram-drm31\card-drm31-sectors-1580-1586.bin"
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
$h = [IntPtr]::Zero
try {
$diskSize = [int64]127865454592
$d1 = Get-Disk -Number 1
$d0 = Get-Disk -Number 0
Log ("DISK1 name={0} bus={1} size={2} boot={3}" -f $d1.FriendlyName, $d1.BusType, $d1.Size, $d1.IsBoot)
if ($d1.FriendlyName -ne "Realtek PCIE Card Reader" -or $d1.Size -ne $diskSize -or $d1.IsBoot -or $d1.BusType -ne "SCSI") { throw "disk1" }
if ($d0.IsBoot -ne $true) { throw "disk0" }
$sig = @'
using System;
using System.Runtime.InteropServices;
public static class DiskReadDrm31 {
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
$h = [DiskReadDrm31]::CreateFileW("\\.\PhysicalDrive1", [uint32]2147483648, [uint32]3, [IntPtr]::Zero, [uint32]3, [uint32]0, [IntPtr]::Zero)
if ($h -eq [IntPtr]::new(-1)) { throw "open $([Runtime.InteropServices.Marshal]::GetLastWin32Error())" }
function Read-At([int64]$off, [int]$n) {
    $pos = [int64]0
    if (-not [DiskReadDrm31]::SetFilePointerEx($h, $off, [ref]$pos, 0)) { throw "seek" }
    $b = New-Object byte[] $n
    $got = [uint32]0
    if (-not [DiskReadDrm31]::ReadFile($h, $b, [uint32]$n, [ref]$got, [IntPtr]::Zero) -or $got -ne $n) { throw "read" }
    return $b
}
function U32([byte[]]$b, [int]$o) { return [BitConverter]::ToUInt32($b, $o) }
function Hex([uint32]$v) { return "{0:X8}" -f $v }
function Ascii([byte[]]$b, [int]$o, [int]$n) {
    $s = [Text.Encoding]::ASCII.GetString($b, $o, $n)
    return ($s -replace "[^\x20-\x7e]", "").Trim()
}
$boot = Read-At 8192 7680
$idm = [regex]::Match([Text.Encoding]::ASCII.GetString($boot), "DRM[0-9]{2}-[0-9A-Z]+")
$sha = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($boot)) -replace "-","")
Log ("BOOT id={0} checksum={1} length={2} sha256={3}" -f $idm.Value, (Hex (U32 $boot 12)), (U32 $boot 16), $sha)
$stage = Read-At (1570 * 512) 512
Log ("STAGE magic={0} len={1} crc={2} entry={3}" -f (Hex (U32 $stage 0)), (U32 $stage 4), (Hex (U32 $stage 8)), (Hex (U32 $stage 12)))
$gap = Read-At (1579 * 512) 512
$gnz = 0; foreach ($x in $gap) { if ($x -ne 0) { $gnz++ } }
Log "LBA 1579 nz=$gnz"

$blob = New-Object byte[] (7 * 512)
$idx = 0
foreach ($lba in 1580..1586) {
    $sec = Read-At ($lba * 512) 512
    [Array]::Copy($sec, 0, $blob, $idx, 512)
    $idx += 512
    $nz = 0
    foreach ($x in $sec) { if ($x -ne 0) { $nz++ } }
    if ($nz -eq 0) { Log "LBA $lba ZERO"; continue }
    $tag = Ascii $sec 0 8
    $bid = Ascii $sec 8 16
    $note = Ascii $sec 80 24
    Log ("LBA {0} nz={1} tag={2} id={3} note={4}" -f $lba, $nz, $tag, $bid, $note)
    Log ("  w24={0} lba={1} stage={2} flag={3}" -f (Hex (U32 $sec 24)), (U32 $sec 28), (U32 $sec 32), (U32 $sec 36))
    Log ("  a={0} b={1} c={2} d={3}" -f (Hex (U32 $sec 40)), (Hex (U32 $sec 44)), (Hex (U32 $sec 48)), (Hex (U32 $sec 52)))
    Log ("  pol={0} stride={1} fmt={2} mode={3} load={4} tcon={5} ns={6} flip={7}" -f (Hex (U32 $sec 160)), (Hex (U32 $sec 164)), (Hex (U32 $sec 168)), (Hex (U32 $sec 172)), (Hex (U32 $sec 176)), (Hex (U32 $sec 180)), (U32 $sec 184), (U32 $sec 236))
    $samples = @()
    for ($i = 0; $i -lt 6; $i++) {
        $fc = U32 $sec (192 + $i * 8)
        $line = ($fc -shr 16) -band 0x3FF
        $uf = ($fc -band 0x80000000) -ne 0
        $samples += ("{0}/{1} line={2} uf={3}" -f (Hex (U32 $sec (188 + $i * 8))), (Hex $fc), $line, $uf)
    }
    Log ("  samples " + ($samples -join " "))
    $gate = U32 $sec 252
    $bit26 = ($gate -band 0x4000000) -ne 0
    Log ("  cpu={0} low={1} high={2} ccm100={3} bit26={4}" -f (Hex (U32 $sec 240)), (Hex (U32 $sec 244)), (Hex (U32 $sec 248)), (Hex $gate), $bit26)
    Log ("  tcon88={0} tcon48={1} tcon50={2} tcon54={3}" -f (Hex (U32 $sec 268)), (Hex (U32 $sec 272)), (Hex (U32 $sec 276)), (Hex (U32 $sec 280)))
    $sctlr = U32 $sec 288
    Log ("  flush_lines={0} sctlr={1} M={2} C={3} I={4}" -f (U32 $sec 284), (Hex $sctlr), (($sctlr -band 1) -ne 0), (($sctlr -band 4) -ne 0), (($sctlr -band 0x1000) -ne 0))
    if ($lba -eq 1584) {
        Log ("  pio_n={0} adc_n={1} last_adc={2} rounds={3} fc0={4} fc_end={5}" -f (U32 $sec 40), (U32 $sec 44), (U32 $sec 48), (U32 $sec 216), (Hex (U32 $sec 204)), (Hex (U32 $sec 212)))
        Log ("  ports {0} {1} {2} {3} {4} pe90={5}" -f (Hex (U32 $sec 160)), (Hex (U32 $sec 164)), (Hex (U32 $sec 168)), (Hex (U32 $sec 172)), (Hex (U32 $sec 176)), (Hex (U32 $sec 180)))
        $slot = 256
        $n = 0
        while ($slot + 12 -le 500 -and $n -lt 24) {
            $t = U32 $sec $slot
            $k = U32 $sec ($slot + 4)
            $v = U32 $sec ($slot + 8)
            if ($t -eq 0 -and $k -eq 0 -and $v -eq 0) { break }
            Log ("  stamp t={0} kind={1} value={2}" -f (Hex $t), (Hex $k), (Hex $v))
            $slot += 12
            $n++
        }
    }
}
[IO.File]::WriteAllBytes($raw, $blob)
Log "SAVED $raw"
foreach ($lba in 1929,1930,1931,1912,1781) {
    $sec = Read-At ($lba * 512) 512
    Log ("KEEP {0} id={1} note={2}" -f $lba, (Ascii $sec 8 16), (Ascii $sec 80 16))
}
Log "READ DONE"
} catch {
    Log ("ABORT " + $_.Exception.Message)
    exit 1
} finally {
    if ($h -and $h -ne [IntPtr]::Zero) { [DiskReadDrm31]::CloseHandle($h) | Out-Null }
}
exit 0
