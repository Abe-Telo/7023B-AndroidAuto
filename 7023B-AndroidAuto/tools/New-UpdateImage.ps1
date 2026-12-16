# Build the MP5 update package the radio's update.mod accepts.
# Item maintype 12345678, subtype FULLIMG_00000000, payload is one SPI image.
# Does not open a disk.
param(
    [string]$Payload = ""
)
$ErrorActionPreference = 'Stop'
$Proj = Split-Path $PSScriptRoot -Parent
if (-not $Payload) { $Payload = Join-Path $Proj 'firmware\modified\MP5-CUSTOM-0001.bin' }
$raw = [IO.File]::ReadAllBytes($Payload)
if ($raw.Length -ne 8388608) { throw "payload size $($raw.Length)" }
if ([Text.Encoding]::ASCII.GetString($raw, 4, 8) -ne 'eGON.BT0') { throw 'payload is not this radio boot0' }

$hdr = New-Object byte[] 1024
$fh = New-Object byte[] 1024
function PutU32([byte[]]$buf, [int]$off, [uint32]$v) {
    [Buffer]::BlockCopy([BitConverter]::GetBytes($v), 0, $buf, $off, 4)
}
[Buffer]::BlockCopy([Text.Encoding]::ASCII.GetBytes('IMAGEWTY'), 0, $hdr, 0, 8)
PutU32 $hdr 0x08 0x300
PutU32 $hdr 0x0C 0x60
PutU32 $hdr 0x14 0x100234
PutU32 $hdr 0x1C 1024
PutU32 $hdr 0x38 1024
PutU32 $hdr 0x3C 1
PutU32 $hdr 0x40 1024

[Buffer]::BlockCopy([Text.Encoding]::ASCII.GetBytes('12345678'), 0, $fh, 8, 8)
[Buffer]::BlockCopy([Text.Encoding]::ASCII.GetBytes('FULLIMG_00000000'), 0, $fh, 16, 16)
[Buffer]::BlockCopy([Text.Encoding]::ASCII.GetBytes('FULLIMG_00000000'), 0, $fh, 36, 16)
PutU32 $fh 0 16
PutU32 $fh 4 1024
PutU32 $fh 292 8388608
PutU32 $fh 300 8388608
PutU32 $fh 308 2048

$out = New-Object byte[] (2048 + $raw.Length)
[Buffer]::BlockCopy($hdr, 0, $out, 0, 1024)
[Buffer]::BlockCopy($fh, 0, $out, 1024, 1024)
[Buffer]::BlockCopy($raw, 0, $out, 2048, $raw.Length)
PutU32 $out 0x18 ([uint32]$out.Length)

$dest = Join-Path $Proj 'builds\ePDKv100.img'
[IO.File]::WriteAllBytes($dest, $out)
$sha = [Security.Cryptography.SHA256]::Create().ComputeHash($out)
Write-Output ("ePDKv100.img bytes {0} sha256 {1}" -f $out.Length, (([BitConverter]::ToString($sha)) -replace '-',''))
Write-Output $dest
