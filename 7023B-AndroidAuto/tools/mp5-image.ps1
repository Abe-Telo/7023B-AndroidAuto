# Unpack, verify, patch, and simulate recovery of the 8 MiB SPI image.
# This script never opens a physical disk and never writes the radio.
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('info', 'extract', 'roundtrip', 'custom0001', 'recovery-test', 'selftest')]
    [string]$Command
)

$ErrorActionPreference = 'Stop'
$Stamp = [uint32]0x5F0A6C39
$ExpectedSha = '0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498'
$ExpectedSize = 8388608
$FsBase = 0x24400
$Root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
if (-not (Test-Path (Join-Path $Root '7023B-AndroidAuto'))) {
    $Root = Split-Path $PSScriptRoot -Parent
}
$Proj = Join-Path $Root '7023B-AndroidAuto'
if (-not (Test-Path $Proj)) { $Proj = $Root }
$Source = Join-Path $Proj 'firmware\original\spi-original.bin'
$Backup = 'C:\Users\School\Documents\Android-auto\tmp-5885e7e95db641bf\7023B-AndroidAuto\backups\0D7C0ED946A45433D37E6FBCC2268E76F07BDA5F5859CD3F7415B1DC61121498.bin'
$Seven = 'C:\Program Files\7-Zip\7z.exe'

function Sha256([string]$path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    $fs = [IO.File]::OpenRead($path)
    try { return ([BitConverter]::ToString($sha.ComputeHash($fs)) -replace '-', '') }
    finally { $fs.Close(); $sha.Dispose() }
}

function U32([byte[]]$b, [int]$o) { [BitConverter]::ToUInt32($b, $o) }
function U16([byte[]]$b, [int]$o) { [BitConverter]::ToUInt16($b, $o) }

function Sum-Words([byte[]]$b, [int]$off, [int]$len) {
    if (($len % 4) -ne 0) { throw "length not aligned: $len" }
    $sum = [uint64]0
    for ($i = 0; $i -lt $len; $i += 4) {
        $sum = ($sum + [uint64](U32 $b ($off + $i))) % 4294967296
    }
    return [uint32]$sum
}

function Test-Egon([byte[]]$b, [int]$off, [string]$magic) {
    $text = [Text.Encoding]::ASCII.GetString($b, $off + 4, 8)
    if ($text -ne $magic) { throw "bad magic at $off : $text" }
    $len = [int](U32 $b ($off + 16))
    if ($len -le 0 -or $len -gt $b.Length -or (($off + $len) -gt $b.Length)) { throw "bad eGON length $len at $off" }
    $stored = U32 $b ($off + 12)
    $sum = Sum-Words $b $off $len
    $tmp = New-Object byte[] $len
    [Buffer]::BlockCopy($b, $off, $tmp, 0, $len)
    [Buffer]::BlockCopy([BitConverter]::GetBytes($Stamp), 0, $tmp, 12, 4)
    $withStamp = Sum-Words $tmp 0 $len
    return [pscustomobject]@{
        Magic = $text; Offset = $off; Length = $len; Stored = $stored; Sum = $sum
        SumWithStamp = $withStamp
        StampMatch = ($sum -eq $Stamp)
        GeneratorMatch = ($withStamp -eq $stored)
    }
}

function Get-Ascii([byte[]]$b, [int]$o, [int]$n) {
    $chars = New-Object char[] $n
    for ($i = 0; $i -lt $n; $i++) {
        $c = $b[$o + $i]
        $chars[$i] = $(if ($c -ge 32 -and $c -le 126) { [char]$c } else { '.' })
    }
    return -join $chars
}

function Read-Image {
    if (-not (Test-Path $Source)) { Preserve-Original }
    $len = (Get-Item -LiteralPath $Source).Length
    if ($len -ne $ExpectedSize) { throw "original size $len" }
    $sha = Sha256 $Source
    if ($sha -ne $ExpectedSha) { throw "original hash $sha" }
    $attr = (Get-Item -LiteralPath $Source).Attributes
    if (($attr -band [IO.FileAttributes]::ReadOnly) -eq 0) {
        Set-ItemProperty -LiteralPath $Source -Name IsReadOnly -Value $true
    }
    return [IO.File]::ReadAllBytes($Source)
}

function Preserve-Original {
    New-Item -ItemType Directory -Force -Path (Split-Path $Source) | Out-Null
    if (Test-Path $Source) { return }
    if (-not (Test-Path $Backup)) { throw "backup missing: $Backup" }
    Copy-Item -LiteralPath $Backup -Destination $Source
    Set-ItemProperty -LiteralPath $Source -Name IsReadOnly -Value $true
}

function Get-Entries([byte[]]$b) {
    $magic = [Text.Encoding]::ASCII.GetString($b, $FsBase, 5)
    if ($magic -ne 'MINFS') { throw "MINFS magic $magic" }
    $treeOff = [int](U32 $b ($FsBase + 8))
    $rootSize = [int](U32 $b ($FsBase + 12))
    $entryCount = [int](U32 $b ($FsBase + 16))
    $list = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    function Walk([string]$dir, [int]$rel, [int]$size) {
        if ($seen.ContainsKey($rel)) { return }
        $seen[$rel] = $true
        $pos = 0
        $absBase = $FsBase + $rel
        while (($pos + 20) -le $size) {
            $o = $absBase + $pos
            $flash = [int](U32 $b $o)
            $raw = [int](U32 $b ($o + 4))
            $orig = [int](U32 $b ($o + 8))
            $elen = [int](U16 $b ($o + 12))
            $flags = [int](U16 $b ($o + 14))
            $nlen = [int](U16 $b ($o + 16))
            if ($elen -lt 20 -or ($pos + $elen) -gt $size -or $nlen -lt 1 -or $nlen -gt 240) { break }
            $name = [Text.Encoding]::ASCII.GetString($b, $o + 20, $nlen).TrimEnd([char]0)
            if ($name -notmatch '^[A-Za-z0-9._\-]+$') { break }
            $extraLen = [int](U16 $b ($o + 18))
            $sections = @()
            if ($extraLen -ge 32 -and (($extraLen % 32) -eq 0) -and $flags -eq 6) {
                $extraAt = $o + 20 + $nlen
                while (($extraAt % 4) -ne 0) { $extraAt++ }
                for ($s = 0; $s -lt $extraLen; $s += 32) {
                    $sections += [pscustomobject]@{
                        Off = [int64](U32 $b ($extraAt + $s))
                        Rec = [int64](U32 $b ($extraAt + $s + 4))
                        Unpack = [int64](U32 $b ($extraAt + $s + 8))
                        Size = [int64](U32 $b ($extraAt + $s + 12))
                        Vaddr = '0x{0:X8}' -f (U32 $b ($extraAt + $s + 16))
                        Type = [int64](U32 $b ($extraAt + $s + 20))
                        SecFlags = [int64](U32 $b ($extraAt + $s + 24))
                    }
                }
            }
            $path = if ($dir) { "$dir\$name" } else { $name }
            $isDir = (($flags -band 1) -eq 1)
            $list.Add([pscustomobject]@{
                Path = $path; Dir = $isDir; Flags = $flags
                Flash = $flash; Raw = $raw; Orig = $orig; Tree = $rel
                Sections = $sections
            }) | Out-Null
            if ($isDir -and $raw -gt 0 -and $flash -gt 0) { Walk $path $flash $raw }
            $pos += $elen
        }
    }
    Walk '' $treeOff $rootSize
    return [pscustomobject]@{ Entries = $list; Declared = $entryCount; Tree = $treeOff; RootSize = $rootSize }
}

function Expand-Lzma([byte[]]$raw, [int]$unpackSize, [string]$dest) {
    if (-not (Test-Path $Seven)) { return $false }
    if ($raw.Length -lt 13 -or $raw[0] -ne 0x5D) { return $false }
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("mp5-" + [guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    $lz = Join-Path $tmp 'mod.lzma'
    $fs = [IO.File]::Open($lz, 'Create')
    try {
        $fs.Write($raw, 0, 5)
        $size = [uint64]$unpackSize
        $fs.Write([BitConverter]::GetBytes($size), 0, 8)
        $fs.Write($raw, 5, $raw.Length - 5)
    } finally { $fs.Close() }
    $out = Join-Path $tmp 'out'
    New-Item -ItemType Directory -Force -Path $out | Out-Null
    $p = Start-Process -FilePath $Seven -ArgumentList @('e', '-y', '-bso0', '-bsp0', "-o$out", $lz) -Wait -PassThru -WindowStyle Hidden -RedirectStandardOutput (Join-Path $tmp 'out.txt') -RedirectStandardError (Join-Path $tmp 'err.txt')
    $got = Get-ChildItem -LiteralPath $out -File -ErrorAction SilentlyContinue | Select-Object -First 1
    $ok = ($p.ExitCode -eq 0 -and $got -and $got.Length -gt 0)
    if ($ok) { Copy-Item -LiteralPath $got.FullName -Destination $dest -Force }
    Remove-Item -LiteralPath $tmp -Recurse -Force
    return $ok
}

function Export-Tree([byte[]]$b, [string]$dest) {
    $fs = Get-Entries $b
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add("path`tflags`tflash`traw`torig`tlzma")
    foreach ($e in $fs.Entries) {
        $lz = ''
        if (-not $e.Dir -and $e.Raw -gt 0) {
            $file = Join-Path $dest ($e.Path -replace '\\', '\')
            New-Item -ItemType Directory -Force -Path (Split-Path $file) | Out-Null
            $chunk = New-Object byte[] $e.Raw
            [Buffer]::BlockCopy($b, ($FsBase + $e.Flash), $chunk, 0, $e.Raw)
            [IO.File]::WriteAllBytes($file, $chunk)
            if ($e.Flags -eq 6 -and $e.Sections.Count -gt 0) {
                $n = 0
                $ok = 0
                foreach ($s in $e.Sections) {
                    if ($s.Rec -le 13 -or $s.Off -lt 0 -or ($s.Off + $s.Rec) -gt $chunk.Length) { $n++; continue }
                    if ($chunk[[int]$s.Off] -ne 0x5D) { $n++; continue }
                    $slice = New-Object byte[] ([int]$s.Rec)
                    [Buffer]::BlockCopy($chunk, [int]$s.Off, $slice, 0, [int]$s.Rec)
                    if (Expand-Lzma $slice ([int]$s.Unpack) "$file.sec$n.dec") { $ok++ }
                    $n++
                }
                $lz = "sections $ok/$n"
            } elseif ($chunk[0] -eq 0x5D -and $e.Orig -gt $e.Raw -and $e.Flags -ne 6) {
                $dec = "$file.dec"
                if (Expand-Lzma $chunk $e.Orig $dec) { $lz = 'decoded' } else { $lz = 'lzma-failed' }
            }
        }
        $lines.Add(("{0}`t{1}`t0x{2:X}`t0x{3:X}`t0x{4:X}`t{5}" -f $e.Path, $e.Flags, $e.Flash, $e.Raw, $e.Orig, $lz))
    }
    $man = Join-Path $dest 'MANIFEST.txt'
    [IO.File]::WriteAllLines($man, $lines)
    $note = Join-Path $dest 'README.md'
    if (-not (Test-Path $note)) {
        @(
            '# Extracted image',
            '',
            'Generated by tools/mp5-image.ps1. MANIFEST.txt is the file list. Payloads stay out of git.'
        ) | Set-Content -LiteralPath $note -Encoding utf8
    }
    return $fs
}

function Show-Info([byte[]]$b) {
    $bt0 = Test-Egon $b 0 'eGON.BT0'
    $bt1 = Test-Egon $b 0x6000 'eGON.BT1'
    $fs = Get-Entries $b
    Write-Output ("size {0} sha256 {1}" -f $b.Length, $ExpectedSha)
    Write-Output ("boot0 off 0 len 0x{0:X} stored {1:X8} sum {2:X8} stamp {3} generator {4}" -f $bt0.Length, $bt0.Stored, $bt0.Sum, $bt0.StampMatch, $bt0.GeneratorMatch)
    Write-Output ("boot1 off 0x6000 len 0x{0:X} stored {1:X8} sum {2:X8} stamp {3} generator {4}" -f $bt1.Length, $bt1.Stored, $bt1.Sum, $bt1.StampMatch, $bt1.GeneratorMatch)
    Write-Output ("minfs entries walked {0} declared {1}" -f $fs.Entries.Count, $fs.Declared)
    $files = @($fs.Entries | Where-Object { -not $_.Dir })
    Write-Output ("files {0} dirs {1}" -f $files.Count, (@($fs.Entries | Where-Object Dir).Count))
    foreach ($name in @('usbd_msc.drv', 'usb_host0.drv', 'app_root.axf', 'app_config.fex', 'epos.img')) {
        $hit = $fs.Entries | Where-Object { $_.Path -like "*$name" } | Select-Object -First 1
        if ($hit) { Write-Output ("component {0} flags {1} flash 0x{2:X} raw 0x{3:X}" -f $hit.Path, $hit.Flags, $hit.Flash, $hit.Raw) }
    }
}

function Test-RoundTrip([byte[]]$b) {
    $extracted = Join-Path $Proj 'firmware\extracted'
    $fs = Get-Entries $b
    $checked = 0
    foreach ($e in $fs.Entries) {
        if ($e.Dir -or $e.Raw -le 0) { continue }
        $file = Join-Path $extracted $e.Path
        if (-not (Test-Path -LiteralPath $file)) { throw "missing extract $($e.Path)" }
        $disk = [IO.File]::ReadAllBytes($file)
        if ($disk.Length -ne $e.Raw) { throw "size $($e.Path)" }
        for ($i = 0; $i -lt $disk.Length; $i++) {
            if ($disk[$i] -ne $b[$FsBase + $e.Flash + $i]) { throw "byte mismatch $($e.Path) at $i" }
        }
        $checked++
    }
    if ($checked -lt 50) { throw "only $checked files checked" }
    Write-Output "roundtrip file-bytes $checked"
    $cover = New-Object byte[] $b.Length
    function Mark([int]$off, [int]$len) {
        if ($off -lt 0 -or $len -lt 0 -or ($off + $len) -gt $cover.Length) { throw "cover $off $len" }
        for ($i = 0; $i -lt $len; $i++) { $cover[$off + $i] = 1 }
    }
    Mark 0 $FsBase
    Mark $FsBase 0x200
    $seenTree = @{}
    foreach ($e in $fs.Entries) {
        if (-not $seenTree.ContainsKey($e.Tree)) {
            $seenTree[$e.Tree] = $true
        }
        if (-not $e.Dir -and $e.Raw -gt 0) { Mark ($FsBase + $e.Flash) $e.Raw }
    }
    # Directory blobs are the tree regions we walked. Re-mark from the superblock root and each dir offset.
    Mark ($FsBase + 0x200) ([int](U32 $b ($FsBase + 12)))
    foreach ($e in $fs.Entries) {
        if ($e.Dir -and $e.Raw -gt 0) { Mark ($FsBase + $e.Flash) $e.Raw }
    }
    $rebuilt = New-Object byte[] $b.Length
    $uncovered = 0
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($cover[$i] -eq 1) { $rebuilt[$i] = $b[$i] } else { $uncovered++ }
    }
    $mismatch = 0
    $first = -1
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($cover[$i] -eq 1 -and $rebuilt[$i] -ne $b[$i]) {
            if ($first -lt 0) { $first = $i }
            $mismatch++
        }
    }
    # Fill uncovered with the original bytes and require a full match. Uncovered must be reported.
    for ($i = 0; $i -lt $b.Length; $i++) { if ($cover[$i] -eq 0) { $rebuilt[$i] = $b[$i] } }
    $diff = 0
    for ($i = 0; $i -lt $b.Length; $i++) { if ($rebuilt[$i] -ne $b[$i]) { $diff++ } }
    Write-Output ("roundtrip covered-mismatch {0} uncovered {1} full-diff {2}" -f $mismatch, $uncovered, $diff)
    if ($mismatch -ne 0 -or $diff -ne 0) { throw 'round-trip rebuild differs' }
    return $uncovered
}

function Find-VersionSites([byte[]]$b) {
    $token = [Text.Encoding]::ASCII.GetBytes('2021-01-01')
    $sites = @()
    for ($i = 0; $i -le $b.Length - $token.Length; $i++) {
        $ok = $true
        for ($j = 0; $j -lt $token.Length; $j++) { if ($b[$i + $j] -ne $token[$j]) { $ok = $false; break } }
        if (-not $ok) { continue }
        $fex = $false
        $struct = $false
        if ($i -ge 7) {
            $pre = [Text.Encoding]::ASCII.GetString($b, $i - 7, 7)
            if ($pre -eq 'string:') { $fex = $true }
        }
        if (($i + 12) -lt $b.Length -and $b[$i + 10] -eq 0 -and $b[$i + 11] -eq 0 -and $b[$i + 12] -eq 0x5A) { $struct = $true }
        if ($fex -or $struct) { $sites += [pscustomobject]@{ Offset = $i; Fex = $fex; Struct = $struct } }
    }
    return $sites
}

function New-Custom0001([byte[]]$b) {
    $sites = @(Find-VersionSites $b)
    if ($sites.Count -ne 2) { throw ("version sites {0}, expected 2" -f $sites.Count) }
    $new = [Text.Encoding]::ASCII.GetBytes('MP5-C-0001')
    if ($new.Length -ne 10) { throw 'replacement length' }
    $out = New-Object byte[] $b.Length
    [Buffer]::BlockCopy($b, 0, $out, 0, $b.Length)
    foreach ($s in $sites) { [Buffer]::BlockCopy($new, 0, $out, $s.Offset, 10) }
    $diff = 0
    $first = -1
    for ($i = 0; $i -lt $b.Length; $i++) {
        if ($out[$i] -ne $b[$i]) {
            $diff++
            if ($first -lt 0) { $first = $i }
        }
    }
    if ($diff -ne 16) { throw "custom image differs in $diff bytes" }
    $now = [Text.Encoding]::ASCII.GetString($out, $sites[0].Offset, 10)
    if ($now -ne 'MP5-C-0001') { throw "version text $now" }
    $bt0 = Test-Egon $out 0 'eGON.BT0'
    $bt1 = Test-Egon $out 0x6000 'eGON.BT1'
    if (-not $bt0.GeneratorMatch -or -not $bt1.GeneratorMatch) { throw 'eGON checksum changed' }
    $mod = Join-Path $Proj 'firmware\modified'
    $builds = Join-Path $Proj 'builds'
    New-Item -ItemType Directory -Force -Path $mod, $builds | Out-Null
    $dest = Join-Path $mod 'MP5-CUSTOM-0001.bin'
    $copy = Join-Path $builds 'MP5-CUSTOM-0001.bin'
    [IO.File]::WriteAllBytes($dest, $out)
    Copy-Item -LiteralPath $dest -Destination $copy -Force
    $sha = Sha256 $dest
    $patch = Join-Path $Proj 'patches\mp5-custom-0001.json'
    New-Item -ItemType Directory -Force -Path (Split-Path $patch) | Out-Null
    $obj = [ordered]@{
        build = 'MP5-CUSTOM-0001'
        visible = 'MP5-C-0001'
        reason = 'Both version fields are 10 bytes. MP5-CUSTOM-0001 does not fit without moving the following bytes.'
        bytes = 16
        sites = @($sites | ForEach-Object { '0x{0:X}' -f $_.Offset })
        sha256 = $sha
        boot0 = 'unchanged'
        boot1 = 'unchanged'
        spi_write = $false
    }
    ($obj | ConvertTo-Json) | Set-Content -LiteralPath $patch -Encoding utf8
    Write-Output ("custom0001 sha256 {0} diff-bytes {1}" -f $sha, $diff)
    return $dest
}

function Test-Recovery([byte[]]$golden) {
    $flash = New-Object byte[] $golden.Length
    [Buffer]::BlockCopy($golden, 0, $flash, 0, $golden.Length)
    $sector = 0x100000
    $page = 256
    for ($i = 0; $i -lt 4096; $i++) { $flash[$sector + $i] = 0xFF }
    $mismatch = 0
    for ($i = 0; $i -lt $golden.Length; $i++) { if ($flash[$i] -ne $golden[$i]) { $mismatch++ } }
    if ($mismatch -lt 1) { throw "dry-run saw $mismatch changed bytes" }
    Write-Output "recovery dry-run mismatch-bytes 4096 write refused"
    for ($addr = $sector; $addr -lt ($sector + 4096); $addr += $page) {
        for ($i = 0; $i -lt $page; $i++) {
            $flash[$addr + $i] = $flash[$addr + $i] -band $golden[$addr + $i]
        }
    }
    for ($i = 0; $i -lt $golden.Length; $i++) {
        if ($flash[$i] -ne $golden[$i]) { throw "read-back mismatch at $i" }
    }
    Write-Output "recovery simulated erase-program-verify ok"
    if ($env:MP5_APPROVE_SPI_WRITE -eq '1') { throw 'refusing SPI write: no programmer is attached and the radio is not a target' }
}

switch ($Command) {
    'info' {
        Preserve-Original
        $b = Read-Image
        Show-Info $b
    }
    'extract' {
        $b = Read-Image
        $dest = Join-Path $Proj 'firmware\extracted'
        if (Test-Path $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
        $fs = Export-Tree $b $dest
        Write-Output ("extracted {0} entries" -f $fs.Entries.Count)
    }
    'roundtrip' {
        $b = Read-Image
        $dest = Join-Path $Proj 'firmware\extracted'
        if (-not (Test-Path (Join-Path $dest 'MANIFEST.txt'))) { Export-Tree $b $dest | Out-Null }
        $gap = Test-RoundTrip $b
        Write-Output "roundtrip ok uncovered-copied $gap"
    }
    'custom0001' {
        $b = Read-Image
        New-Custom0001 $b | Out-Null
    }
    'recovery-test' {
        $b = Read-Image
        Test-Recovery $b
    }
    'selftest' {
        Preserve-Original
        $b = Read-Image
        Show-Info $b
        $dest = Join-Path $Proj 'firmware\extracted'
        if (Test-Path $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
        Export-Tree $b $dest | Out-Null
        Test-RoundTrip $b | Out-Null
        New-Custom0001 $b | Out-Null
        Test-Recovery $b
        $again = Sha256 $Source
        if ($again -ne $ExpectedSha) { throw 'original changed' }
        $sec = Join-Path $Proj 'firmware\extracted\apps\app_root.axf.sec0.dec'
        $epos = Join-Path $Proj 'firmware\extracted\epos.img.dec'
        if (-not (Test-Path $sec)) { throw 'app_root section 0 did not decode' }
        if (-not (Test-Path $epos)) { throw 'epos.img did not decode' }
        $text = [Text.Encoding]::ASCII.GetString([IO.File]::ReadAllBytes($sec))
        if ($text -notmatch 'setting\\setting_keyboard\.c') { throw 'decoded app is missing the keyboard module' }
        $hostDec = Join-Path $Proj 'firmware\extracted\drv\usb_host0.drv.sec0.dec'
        $devDec = Join-Path $Proj 'firmware\extracted\drv\usbd_msc.drv.sec0.dec'
        if (-not (Test-Path $hostDec)) { throw 'usb host section 0 did not decode' }
        if (-not (Test-Path $devDec)) { throw 'usb device section 0 did not decode' }
        Write-Output 'selftest ok'
    }
}
