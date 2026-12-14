#Requires -Version 5.1
<#
.SYNOPSIS
    Read-only USB inventory and arrival/removal monitor.

.DESCRIPTION
    Captures USB-related PnP devices, watches for arrival and removal, and
    writes timestamped logs. It does not install drivers, remove devices,
    format disks, or write firmware.

    The 7023B front USB-A port is a USB host and it sources 5 V. Leave it
    disconnected from this computer. This script only observes devices that
    are already attached to the PC.

.PARAMETER Mode
    baseline  Write one snapshot and exit.
    watch     Snapshot, then poll until DurationSeconds elapses or Ctrl+C.
    disks     List disks and volumes. Does not write any disk.

.PARAMETER DurationSeconds
    Watch length. 0 watches until Ctrl+C.

.PARAMETER LogDirectory
    Directory for JSON, JSONL, and the shareable summary. Defaults to
    7023B-AndroidAuto\logs next to this script.
#>
[CmdletBinding()]
param(
    [ValidateSet('baseline', 'watch', 'disks')]
    [string]$Mode = 'baseline',

    [int]$DurationSeconds = 0,

    [string]$LogDirectory = ''
)

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

$FelVid = '1F3A'
$FelPid = 'EFE8'

function Write-Banner {
    Write-Host ''
    Write-Host '7023B USB diagnostic (read-only)' -ForegroundColor Cyan
    Write-Host 'Leave the radio front USB-A port disconnected from this PC.' -ForegroundColor Yellow
    Write-Host 'That port is a USB host and it sources 5 V. No A-to-A cable is approved.' -ForegroundColor Yellow
    Write-Host "Mode: $Mode"
    Write-Host ''
}

function Get-IsElevated {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function ConvertTo-JsonText {
    param($Data)
    try {
        Add-Type -AssemblyName System.Web.Extensions -ErrorAction Stop
        $serializer = New-Object System.Web.Script.Serialization.JavaScriptSerializer
        $serializer.MaxJsonLength = 67108864
        $serializer.RecursionLimit = 16
        return $serializer.Serialize($Data)
    } catch {
        return ($Data | ConvertTo-Json -Depth 8)
    }
}

function Format-DataValue {
    param($Data)
    if ($null -eq $Data) {
        return ''
    }
    if ($Data -is [System.Array]) {
        $parts = @()
        foreach ($item in $Data) {
            $parts += "$item"
        }
        return ($parts -join ' | ')
    }
    return "$Data"
}

function Get-MapValue {
    param(
        $Map,
        [string]$Suffix
    )
    if ($null -eq $Map) {
        return ''
    }
    foreach ($key in @($Map.Keys)) {
        $name = "$key"
        if ($name -eq $Suffix -or $name.EndsWith($Suffix)) {
            return [string]$Map[$key]
        }
    }
    return ''
}

function Get-VidPid {
    param([string]$Text)
    $result = @{ Vid = ''; Pid = '' }
    if ([string]::IsNullOrEmpty($Text)) {
        return $result
    }
    $match = [regex]::Match($Text, 'VID_([0-9A-Fa-f]{4}).*PID_([0-9A-Fa-f]{4})', 'IgnoreCase')
    if ($match.Success) {
        $result.Vid = $match.Groups[1].Value.ToUpperInvariant()
        $result.Pid = $match.Groups[2].Value.ToUpperInvariant()
    }
    return $result
}

function Get-NoteValue {
    param(
        $Object,
        [string]$Name
    )
    if ($null -eq $Object) {
        return $null
    }
    $property = $Object.PSObject.Properties[$Name]
    if ($null -eq $property) {
        return $null
    }
    return $property.Value
}

function Get-PropertyMap {
    param([string[]]$InstanceIds)
    $map = @{}
    if ($null -eq $InstanceIds -or $InstanceIds.Count -eq 0) {
        return $map
    }
    $keys = @(
        'DEVPKEY_Device_HardwareIds',
        'DEVPKEY_Device_CompatibleIds',
        'DEVPKEY_Device_BusReportedDeviceDesc',
        'DEVPKEY_Device_Manufacturer',
        'DEVPKEY_Device_DriverVersion',
        'DEVPKEY_Device_Service',
        'DEVPKEY_Device_ProblemCode',
        'DEVPKEY_Device_DevNodeStatus'
    )
    $batchSize = 40
    for ($offset = 0; $offset -lt $InstanceIds.Count; $offset += $batchSize) {
        $count = [Math]::Min($batchSize, $InstanceIds.Count - $offset)
        $batch = $InstanceIds[$offset..($offset + $count - 1)]
        try {
            $props = @(Get-PnpDeviceProperty -InstanceId $batch -KeyName $keys -ErrorAction SilentlyContinue)
        } catch {
            continue
        }
        foreach ($prop in $props) {
            $id = [string](Get-NoteValue -Object $prop -Name 'InstanceId')
            $keyName = [string](Get-NoteValue -Object $prop -Name 'KeyName')
            if ([string]::IsNullOrEmpty($id) -or [string]::IsNullOrEmpty($keyName)) {
                continue
            }
            if (-not $map.ContainsKey($id)) {
                $map[$id] = @{}
            }
            # Some PnP properties have no Data member. Strict mode must not treat that as fatal.
            $map[$id][$keyName] = Format-DataValue (Get-NoteValue -Object $prop -Name 'Data')
        }
    }
    return $map
}

function Get-UsbInventory {
    $wantedClass = @(
        'USB', 'USBDevice', 'Ports', 'HIDClass', 'Bluetooth', 'DiskDrive',
        'WPD', 'AndroidUsbDeviceClass', 'Modem', 'CDROM', 'Camera', 'MEDIA',
        'Unknown'
    )
    $devices = @(Get-PnpDevice -PresentOnly -ErrorAction SilentlyContinue | Where-Object {
        $id = [string]$_.InstanceId
        $className = [string]$_.Class
        ($id -match '^(USB|USBSTOR|HID|FTDIBUS|BTHENUM)\\') -or ($wantedClass -contains $className)
    })

    $ids = @()
    foreach ($device in $devices) {
        $ids += [string]$device.InstanceId
    }
    $propMap = Get-PropertyMap -InstanceIds $ids

    $records = @()
    foreach ($device in $devices) {
        $instanceId = [string]$device.InstanceId
        $props = $null
        if ($propMap.ContainsKey($instanceId)) {
            $props = $propMap[$instanceId]
        }
        $hardwareIds = Get-MapValue -Map $props -Suffix 'DEVPKEY_Device_HardwareIds'
        $compatibleIds = Get-MapValue -Map $props -Suffix 'DEVPKEY_Device_CompatibleIds'
        $busDesc = Get-MapValue -Map $props -Suffix 'DEVPKEY_Device_BusReportedDeviceDesc'
        $manufacturer = Get-MapValue -Map $props -Suffix 'DEVPKEY_Device_Manufacturer'
        if ([string]::IsNullOrEmpty($manufacturer)) {
            $manufacturer = [string](Get-NoteValue -Object $device -Name 'Manufacturer')
        }
        $driverVersion = Get-MapValue -Map $props -Suffix 'DEVPKEY_Device_DriverVersion'
        $service = Get-MapValue -Map $props -Suffix 'DEVPKEY_Device_Service'
        if ([string]::IsNullOrEmpty($service)) {
            $service = [string](Get-NoteValue -Object $device -Name 'Service')
        }
        $problemCode = Get-MapValue -Map $props -Suffix 'DEVPKEY_Device_ProblemCode'
        $devNodeStatus = Get-MapValue -Map $props -Suffix 'DEVPKEY_Device_DevNodeStatus'
        $idBlob = "$instanceId $hardwareIds $compatibleIds"
        $vidPid = Get-VidPid -Text $idBlob
        $problem = [string](Get-NoteValue -Object $device -Name 'Problem')
        $status = [string]$device.Status
        $className = [string]$device.Class
        $friendly = [string]$device.FriendlyName

        $isFel = ($vidPid.Vid -eq $FelVid -and $vidPid.Pid -eq $FelPid)
        $serialServices = @(
            'usbser', 'ftdibus', 'FTSER2K', 'CH341SER_A64', 'silabser',
            'wchusb', 'WCHUSBSER', 'mxuwdrv'
        )
        $isSerial = ($className -eq 'Ports') -or ($serialServices -contains $service) -or ($compatibleIds -match 'USB\\Class_02')
        $isUnknown = (
            $status -eq 'Error' -or
            $status -eq 'Degraded' -or
            $status -eq 'Unknown' -or
            $className -eq 'Unknown' -or
            $friendly -match 'Unknown' -or
            (($problem -ne '') -and ($problem -ne 'CM_PROB_NONE'))
        )

        $records += @{
            Status = $status
            Class = $className
            FriendlyName = $friendly
            InstanceId = $instanceId
            Manufacturer = $manufacturer
            Description = $busDesc
            HardwareIds = $hardwareIds
            CompatibleIds = $compatibleIds
            Vid = $vidPid.Vid
            Pid = $vidPid.Pid
            Service = $service
            DriverVersion = $driverVersion
            Problem = $problem
            ProblemCode = $problemCode
            DevNodeStatus = $devNodeStatus
            IsAllwinnerFel = $isFel
            IsSerial = [bool]$isSerial
            IsUnknown = [bool]$isUnknown
        }
    }
    return $records
}

function Get-SerialPorts {
    $rows = @()
    try {
        $ports = @(Get-CimInstance -ClassName Win32_SerialPort -ErrorAction SilentlyContinue)
        foreach ($port in $ports) {
            $rows += @{
                DeviceId = [string]$port.DeviceID
                Name = [string]$port.Name
                PnpDeviceId = [string]$port.PNPDeviceID
                Status = [string]$port.Status
            }
        }
    } catch {
        Write-Host "Win32_SerialPort query failed: $($_.Exception.Message)"
    }
    try {
        $pnpPorts = @(Get-PnpDevice -Class Ports -PresentOnly -ErrorAction SilentlyContinue)
        foreach ($port in $pnpPorts) {
            $rows += @{
                DeviceId = [string]$port.InstanceId
                Name = [string]$port.FriendlyName
                PnpDeviceId = [string]$port.InstanceId
                Status = [string]$port.Status
            }
        }
    } catch {
        Write-Host "Ports class query failed: $($_.Exception.Message)"
    }
    return $rows
}

function Get-ToolReport {
    $usbView = ''
    $roots = @(
        ${env:ProgramFiles(x86)} + '\Windows Kits\10\Tools',
        $env:ProgramFiles + '\Windows Kits\10\Tools'
    )
    foreach ($root in $roots) {
        if ([string]::IsNullOrEmpty($root) -or -not (Test-Path -LiteralPath $root)) {
            continue
        }
        $found = @(Get-ChildItem -LiteralPath $root -Filter usbview.exe -Recurse -Depth 4 -ErrorAction SilentlyContinue)
        if ($found.Count -gt 0) {
            $usbView = $found[0].FullName
            break
        }
    }
    $pnputil = Get-Command pnputil -ErrorAction SilentlyContinue
    $getPnp = Get-Command Get-PnpDevice -ErrorAction SilentlyContinue
    return @{
        PowerShell = $PSVersionTable.PSVersion.ToString()
        PowerShellEdition = [string]$PSVersionTable.PSEdition
        GetPnpDevice = [bool]$getPnp
        Pnputil = [bool]$pnputil
        PnputilPath = $(if ($pnputil) { $pnputil.Source } else { '' })
        UsbView = $usbView
        UsbViewPresent = -not [string]::IsNullOrEmpty($usbView)
    }
}

function Export-PnputilListing {
    param([string]$Path)
    $pnputil = Get-Command pnputil -ErrorAction SilentlyContinue
    if (-not $pnputil) {
        Set-Content -LiteralPath $Path -Value 'pnputil is not available on this computer.' -Encoding UTF8
        return
    }
    $output = & pnputil /enum-devices /connected /class USB 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($output)) {
        $output = "pnputil /enum-devices /connected /class USB exited $LASTEXITCODE`r`n" + $output
        $fallback = & pnputil /enum-devices /connected 2>&1 | Out-String
        $output = $output + "`r`n--- fallback: all connected devices ---`r`n" + $fallback
    }
    Set-Content -LiteralPath $Path -Value $output -Encoding UTF8
}

function Get-DiskReport {
    $disks = @()
    try {
        $rows = @(Get-Disk -ErrorAction SilentlyContinue)
        foreach ($disk in $rows) {
            $disks += @{
                Number = [string]$disk.Number
                FriendlyName = [string]$disk.FriendlyName
                SerialNumber = ([string]$disk.SerialNumber).Trim()
                SizeBytes = [string]$disk.Size
                BusType = [string]$disk.BusType
                PartitionStyle = [string]$disk.PartitionStyle
                OperationalStatus = [string]$disk.OperationalStatus
                HealthStatus = [string]$disk.HealthStatus
            }
        }
    } catch {
        Write-Host "Get-Disk failed: $($_.Exception.Message)"
    }

    $drives = @()
    try {
        $rows = @(Get-CimInstance -ClassName Win32_DiskDrive -ErrorAction SilentlyContinue)
        foreach ($drive in $rows) {
            $drives += @{
                Index = [string]$drive.Index
                Model = [string]$drive.Model
                FirmwareRevision = [string]$drive.FirmwareRevision
                SerialNumber = ([string]$drive.SerialNumber).Trim()
                InterfaceType = [string]$drive.InterfaceType
                MediaType = [string]$drive.MediaType
                SizeBytes = [string]$drive.Size
                PnpDeviceId = [string]$drive.PNPDeviceID
                DeviceId = [string]$drive.DeviceID
            }
        }
    } catch {
        Write-Host "Win32_DiskDrive query failed: $($_.Exception.Message)"
    }

    $volumes = @()
    try {
        $rows = @(Get-CimInstance -ClassName Win32_LogicalDisk -ErrorAction SilentlyContinue)
        foreach ($volume in $rows) {
            $volumes += @{
                DeviceId = [string]$volume.DeviceID
                VolumeName = [string]$volume.VolumeName
                FileSystem = [string]$volume.FileSystem
                DriveType = [string]$volume.DriveType
                SizeBytes = [string]$volume.Size
                FreeBytes = [string]$volume.FreeSpace
            }
        }
    } catch {
        Write-Host "Win32_LogicalDisk query failed: $($_.Exception.Message)"
    }

    return @{
        Note = 'Read-only disk inventory. No disk was written, formatted, or ejected.'
        Disks = $disks
        PhysicalDrives = $drives
        Volumes = $volumes
    }
}

function New-SessionHeader {
    param($Tools)
    $now = Get-Date
    return @{
        CapturedAtLocal = $now.ToString('yyyy-MM-dd HH:mm:ss')
        CapturedAtUtc = $now.ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss')
        TimeZone = [string][TimeZoneInfo]::Local.Id
        HostName = [string]$env:COMPUTERNAME
        User = [string]("$env:USERDOMAIN\$env:USERNAME")
        Elevated = Get-IsElevated
        Os = [string][Environment]::OSVersion.VersionString
        Tools = $Tools
        RadioConnected = $false
        Safety = 'Radio USB was not connected. Front USB-A is a host port that sources 5 V.'
    }
}

function Write-ShareableSummary {
    param(
        [string]$Path,
        $Header,
        $Records,
        [string]$Label
    )
    $fel = @($Records | Where-Object { $_.IsAllwinnerFel })
    $unknown = @($Records | Where-Object { $_.IsUnknown })
    $serial = @($Records | Where-Object { $_.IsSerial })
    $lines = @()
    $lines += "label=$Label"
    $lines += "host=$($Header.HostName)"
    $lines += "local=$($Header.CapturedAtLocal)"
    $lines += "utc=$($Header.CapturedAtUtc)"
    $lines += "timezone=$($Header.TimeZone)"
    $lines += "elevated=$($Header.Elevated)"
    $lines += "powershell=$($Header.Tools.PowerShell)"
    $lines += "get-pnpdevice=$($Header.Tools.GetPnpDevice)"
    $lines += "pnputil=$($Header.Tools.Pnputil)"
    $lines += "usbview=$($Header.Tools.UsbViewPresent)"
    $lines += "device_count=$($Records.Count)"
    $lines += "fel_count=$($fel.Count)"
    $lines += "unknown_count=$($unknown.Count)"
    $lines += "serial_count=$($serial.Count)"
    $lines += 'ids=vid_pid_and_name_only'
    foreach ($record in $Records) {
        if ([string]::IsNullOrEmpty($record.Vid)) {
            continue
        }
        $flag = ''
        if ($record.IsAllwinnerFel) { $flag = ' FEL' }
        if ($record.IsUnknown) { $flag = "$flag UNKNOWN" }
        if ($record.IsSerial) { $flag = "$flag SERIAL" }
        $lines += ("{0}:{1}  {2}  {3}{4}" -f $record.Vid, $record.Pid, $record.Status, $record.FriendlyName, $flag)
    }
    Set-Content -LiteralPath $Path -Value ($lines -join "`r`n") -Encoding UTF8
}

function Write-DeviceTable {
    param($Records)
    $fel = @($Records | Where-Object { $_.IsAllwinnerFel })
    $unknown = @($Records | Where-Object { $_.IsUnknown })
    $serial = @($Records | Where-Object { $_.IsSerial })
    Write-Host ("Devices: {0}    FEL: {1}    Unknown: {2}    Serial: {3}" -f $Records.Count, $fel.Count, $unknown.Count, $serial.Count)
    foreach ($record in $fel) {
        Write-Host ("FEL DEVICE  {0}:{1}  {2}" -f $record.Vid, $record.Pid, $record.FriendlyName) -ForegroundColor Green
    }
    foreach ($record in $unknown) {
        Write-Host ("UNKNOWN     {0}:{1}  {2}  {3}" -f $record.Vid, $record.Pid, $record.Status, $record.FriendlyName) -ForegroundColor Red
    }
    foreach ($record in $serial) {
        Write-Host ("SERIAL      {0}:{1}  {2}" -f $record.Vid, $record.Pid, $record.FriendlyName) -ForegroundColor Magenta
    }
}

function Export-Snapshot {
    param(
        [string]$Directory,
        [string]$Stamp,
        [string]$Label,
        $Header,
        $Records,
        $SerialPorts
    )
    $payload = @{
        Label = $Label
        Header = $Header
        Devices = @($Records)
        SerialPorts = @($SerialPorts)
    }
    $jsonName = "snapshot-$Label-$Stamp.json"
    $jsonPath = Join-Path $Directory $jsonName
    $text = ConvertTo-JsonText $payload
    Set-Content -LiteralPath $jsonPath -Value $text -Encoding UTF8
    $summaryPath = Join-Path $Directory "summary-$Label-$Stamp.txt"
    Write-ShareableSummary -Path $summaryPath -Header $Header -Records $Records -Label $Label
    return $jsonPath
}

function Compare-Inventory {
    param($Previous, $Current)
    $oldIds = @{}
    foreach ($record in $Previous) {
        $oldIds[$record.InstanceId] = $record
    }
    $newIds = @{}
    foreach ($record in $Current) {
        $newIds[$record.InstanceId] = $record
    }
    $arrived = @()
    $removed = @()
    foreach ($id in $newIds.Keys) {
        if (-not $oldIds.ContainsKey($id)) {
            $arrived += $newIds[$id]
        }
    }
    foreach ($id in $oldIds.Keys) {
        if (-not $newIds.ContainsKey($id)) {
            $removed += $oldIds[$id]
        }
    }
    return @{ Arrived = @($arrived); Removed = @($removed) }
}

function Write-EventLine {
    param(
        [string]$Path,
        [string]$Kind,
        $Record,
        [string]$EventType
    )
    $row = @{
        AtUtc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss')
        Kind = $Kind
        WmiEventType = $EventType
        Vid = $Record.Vid
        Pid = $Record.Pid
        Status = $Record.Status
        Class = $Record.Class
        FriendlyName = $Record.FriendlyName
        InstanceId = $Record.InstanceId
        Manufacturer = $Record.Manufacturer
        HardwareIds = $Record.HardwareIds
        CompatibleIds = $Record.CompatibleIds
        Service = $Record.Service
        IsAllwinnerFel = $Record.IsAllwinnerFel
        IsUnknown = $Record.IsUnknown
        IsSerial = $Record.IsSerial
    }
    Add-Content -LiteralPath $Path -Value (ConvertTo-JsonText $row) -Encoding UTF8
    $color = 'Gray'
    if ($Record.IsAllwinnerFel) { $color = 'Green' }
    elseif ($Record.IsUnknown) { $color = 'Red' }
    Write-Host ("{0}  {1}:{2}  {3}" -f $Kind, $Record.Vid, $Record.Pid, $Record.FriendlyName) -ForegroundColor $color
}

Write-Banner

if (-not (Get-Command Get-PnpDevice -ErrorAction SilentlyContinue)) {
    throw 'Get-PnpDevice is not available. Run this script in Windows PowerShell 5.1 or PowerShell 7 on Windows.'
}

if ([string]::IsNullOrWhiteSpace($LogDirectory)) {
    $scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
    $LogDirectory = Join-Path (Split-Path -Parent $scriptDir) 'logs'
}
New-Item -ItemType Directory -Force -Path $LogDirectory | Out-Null

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$tools = Get-ToolReport
$header = New-SessionHeader -Tools $tools
Write-Host ("Computer: {0}    PowerShell {1}    Elevated: {2}" -f $header.HostName, $tools.PowerShell, $header.Elevated)
Write-Host ("USBView: {0}" -f $(if ($tools.UsbViewPresent) { $tools.UsbView } else { 'not installed (PnP inventory is used instead)' }))

if ($Mode -eq 'disks') {
    $diskReport = Get-DiskReport
    $diskPayload = @{
        Header = $header
        Disks = $diskReport
    }
    $diskPath = Join-Path $LogDirectory "disks-$stamp.json"
    Set-Content -LiteralPath $diskPath -Value (ConvertTo-JsonText $diskPayload) -Encoding UTF8
    Write-Host 'Disk inventory (no writes):'
    foreach ($disk in $diskReport.Disks) {
        Write-Host ("  Disk {0}  {1}  {2} bytes  bus={3}  serial={4}" -f $disk.Number, $disk.FriendlyName, $disk.SizeBytes, $disk.BusType, $disk.SerialNumber)
    }
    Write-Host "Saved $diskPath"
    Write-Host 'No disk was selected for writing. Inserting a card into the radio was not requested.'
    return
}

$sessionLog = Join-Path $LogDirectory "session-$stamp.log"
Add-Content -LiteralPath $sessionLog -Value ("{0} start mode={1}" -f $header.CapturedAtUtc, $Mode) -Encoding UTF8

$records = @(Get-UsbInventory)
$serialPorts = @(Get-SerialPorts)
$jsonPath = Export-Snapshot -Directory $LogDirectory -Stamp $stamp -Label 'baseline' -Header $header -Records $records -SerialPorts $serialPorts
$pnputilPath = Join-Path $LogDirectory "pnputil-usb-$stamp.txt"
Export-PnputilListing -Path $pnputilPath
Write-DeviceTable -Records $records
Write-Host "Baseline JSON: $jsonPath"
Write-Host "pnputil listing: $pnputilPath"
Add-Content -LiteralPath $sessionLog -Value ("baseline devices={0} json={1}" -f $records.Count, $jsonPath) -Encoding UTF8

if ($Mode -eq 'baseline') {
    Write-Host 'Baseline complete. The radio was not connected.'
    return
}

$eventsPath = Join-Path $LogDirectory "events-$stamp.jsonl"
Set-Content -LiteralPath $eventsPath -Value '' -Encoding UTF8
$wmiReady = $false
try {
    Register-WmiEvent -Class Win32_DeviceChangeEvent -SourceIdentifier '7023BUsbChange' -ErrorAction Stop | Out-Null
    $wmiReady = $true
    Write-Host 'Watching Win32_DeviceChangeEvent plus a 2-second poll.'
} catch {
    Write-Host "WMI device events are unavailable ($($_.Exception.Message)). Polling every 2 seconds."
}

$previous = $records
$deadline = $null
if ($DurationSeconds -gt 0) {
    $deadline = (Get-Date).AddSeconds($DurationSeconds)
    Write-Host "Watching for $DurationSeconds seconds."
} else {
    Write-Host 'Watching until Ctrl+C.'
}

try {
    while ($true) {
        if ($null -ne $deadline -and (Get-Date) -ge $deadline) {
            break
        }
        $eventType = ''
        if ($wmiReady) {
            $evt = Wait-Event -SourceIdentifier '7023BUsbChange' -Timeout 2
            if ($evt) {
                try {
                    $eventType = [string]$evt.SourceEventArgs.NewEvent.EventType
                } catch {
                    $eventType = 'signal'
                }
                Remove-Event -EventIdentifier $evt.EventIdentifier -ErrorAction SilentlyContinue
            }
        } else {
            Start-Sleep -Seconds 2
        }
        $current = @(Get-UsbInventory)
        $delta = Compare-Inventory -Previous $previous -Current $current
        foreach ($record in $delta.Arrived) {
            Write-EventLine -Path $eventsPath -Kind 'arrived' -Record $record -EventType $eventType
            Add-Content -LiteralPath $sessionLog -Value ("arrived {0}:{1} {2}" -f $record.Vid, $record.Pid, $record.FriendlyName) -Encoding UTF8
        }
        foreach ($record in $delta.Removed) {
            Write-EventLine -Path $eventsPath -Kind 'removed' -Record $record -EventType $eventType
            Add-Content -LiteralPath $sessionLog -Value ("removed {0}:{1} {2}" -f $record.Vid, $record.Pid, $record.FriendlyName) -Encoding UTF8
        }
        $previous = $current
    }
} finally {
    if ($wmiReady) {
        Unregister-Event -SourceIdentifier '7023BUsbChange' -ErrorAction SilentlyContinue
        Get-Event -SourceIdentifier '7023BUsbChange' -ErrorAction SilentlyContinue | Remove-Event
    }
    $finalRecords = @(Get-UsbInventory)
    $finalHeader = New-SessionHeader -Tools $tools
    $finalPath = Export-Snapshot -Directory $LogDirectory -Stamp $stamp -Label 'final' -Header $finalHeader -Records $finalRecords -SerialPorts @(Get-SerialPorts)
    Write-Host "Final snapshot: $finalPath"
    Write-Host "Events: $eventsPath"
    Add-Content -LiteralPath $sessionLog -Value ("final json={0}" -f $finalPath) -Encoding UTF8
}
