# Read-only dump of the returned 0093 card. Does not write the card.
$ErrorActionPreference = 'Stop'
$log = 'C:\Users\School\Documents\Android-auto\f1c200s-linux-zcd\output\dump-0093-return.log'
function Log($m) { Add-Content -Path $log -Value $m -Encoding utf8; Write-Output $m }
'' | Set-Content $log -Encoding utf8
Log 'START'
$d0 = Get-Disk -Number 0
$d1 = Get-Disk -Number 1
Log ("DISK0 {0} {1} {2} boot={3}" -f $d0.FriendlyName, $d0.BusType, $d0.Size, $d0.IsBoot)
Log ("DISK1 {0} {1} {2} boot={3} system={4}" -f $d1.FriendlyName, $d1.BusType, $d1.Size, $d1.IsBoot, $d1.IsSystem)
if ($d0.FriendlyName -ne 'SDDPTQD-1T00-1124-WD' -or $d0.BusType -ne 'NVMe' -or $d0.Size -ne 1024209543168 -or -not $d0.IsBoot) { throw 'disk0' }
if ($d1.FriendlyName -ne 'Realtek PCIE Card Reader' -or $d1.BusType -ne 'SCSI' -or $d1.Size -ne 127865454592 -or $d1.IsBoot -or $d1.IsSystem) { throw 'disk1' }

Get-Partition -DiskNumber 1 | ForEach-Object {
    Log ("PART {0} size={1} letter={2} offset={3}" -f $_.PartitionNumber, $_.Size, $_.DriveLetter, $_.Offset)
}

if (Test-Path 'D:\') {
    foreach ($name in @('f1c-boot.scr','zImage','suniv-f1c200s-lctech-pi-12mhz.dtb','suniv-f1c200s-lctech-pi-4mhz.dtb','suniv-f1c200s-lctech-pi-1mhz.dtb','suniv-f1c200s-lctech-pi-400k-rollback.dtb','suniv-f1c200s-lctech-pi.dtb')) {
        $p = Join-Path 'D:\' $name
        if (Test-Path $p) { Log ("DHASH {0} {1}" -f (Get-FileHash -Algorithm SHA256 $p).Hash, $name) }
    }
}

function Dump-Part([string]$dev, [string]$out, [int64]$size) {
    if (Test-Path $out) { Remove-Item -LiteralPath $out -Force }
    $in = [IO.File]::Open($dev, 'Open', 'Read', 'ReadWrite')
    try {
        $fs = [IO.File]::Create($out)
        try {
            $off = [int64]0
            $chunk = 1048576
            $buf = New-Object byte[] $chunk
            while ($off -lt $size) {
                $n = [int][Math]::Min($chunk, $size - $off)
                $got = $in.Read($buf, 0, $n)
                if ($got -ne $n) { throw "read $dev $off got $got" }
                $fs.Write($buf, 0, $n)
                $off += $n
            }
        } finally { $fs.Close() }
    } finally { $in.Close() }
    Log ("HASH " + (Get-FileHash -Algorithm SHA256 $out).Hash + " " + $out)
}

$p2 = Get-Partition -DiskNumber 1 -PartitionNumber 2
$p3 = Get-Partition -DiskNumber 1 -PartitionNumber 3
Dump-Part '\\.\Harddisk1Partition2' 'C:\Users\School\Documents\Android-auto\f1c200s-linux-zcd\output\card-read\p2-0093-return.ext4' $p2.Size
Dump-Part '\\.\Harddisk1Partition3' 'C:\Users\School\Documents\Android-auto\f1c200s-linux-zcd\output\card-read\p3-0093-return.ext4' $p3.Size
Log 'DONE'
