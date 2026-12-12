$ErrorActionPreference = 'Stop'

if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
    throw 'This script must be run on Windows.'
}

$modules = @(Get-CimInstance -ClassName Win32_PhysicalMemory)
if ($modules.Count -eq 0) {
    throw 'Windows did not report any installed physical memory modules.'
}

$arrays = @(Get-CimInstance -ClassName Win32_PhysicalMemoryArray)

function Get-MemoryTypeName {
    param([object]$Code)

    $names = @{
        20 = 'DDR'
        21 = 'DDR2'
        22 = 'DDR2 FB-DIMM'
        24 = 'DDR3'
        26 = 'DDR4'
        30 = 'LPDDR4'
        34 = 'DDR5'
        35 = 'LPDDR5'
    }

    if ($null -ne $Code -and $names.ContainsKey([int]$Code)) {
        return $names[[int]$Code]
    }
    return "Unknown / not reported (code: $Code)"
}

function Get-FormFactorName {
    param([object]$Code)

    $names = @{
        8 = 'DIMM (desktop-size)'
        12 = 'SO-DIMM (laptop-size)'
        13 = 'Micro-DIMM'
        14 = 'Mini-DIMM'
        15 = 'FB-DIMM'
    }

    if ($null -ne $Code -and $names.ContainsKey([int]$Code)) {
        return $names[[int]$Code]
    }
    return "Unknown / not reported (code: $Code)"
}

function Format-PropertyValue {
    param([object]$Value)

    if ($null -eq $Value -or "$Value" -eq '') {
        return 'Not reported'
    }
    if ($Value -is [array]) {
        return ($Value -join ', ')
    }
    return "$Value"
}

$lines = [System.Collections.Generic.List[string]]::new()
$lines.Add('RAM UPGRADE REPORT')
$lines.Add("Computer: $env:COMPUTERNAME")
$lines.Add("Collected: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz')")
$lines.Add('')
$lines.Add('MATCHING PURCHASE CHECKLIST')
$lines.Add('Use the exact Part Number where available. Otherwise match memory generation, module form factor, capacity, and speed; confirm motherboard/PC compatibility before buying.')
$lines.Add('')
$lines.Add("Installed module count: $($modules.Count)")
$lines.Add("Total installed capacity: $([math]::Round((($modules | Measure-Object -Property Capacity -Sum).Sum / 1GB), 2)) GB")

if ($arrays.Count -gt 0) {
    $maxCapacityKb = ($arrays | Measure-Object -Property MaxCapacity -Sum).Sum
    if ($maxCapacityKb) {
        $lines.Add("Reported maximum memory capacity: $([math]::Round(($maxCapacityKb / 1MB), 2)) GB")
    }
    $slotCount = ($arrays | Measure-Object -Property MemoryDevices -Sum).Sum
    if ($slotCount) {
        $lines.Add("Reported memory slots: $slotCount")
    }
}

foreach ($module in $modules) {
    $capacityGb = [math]::Round(($module.Capacity / 1GB), 2)
    $generation = Get-MemoryTypeName -Code $module.SMBIOSMemoryType
    if ($generation -like 'Unknown*') {
        $generation = Get-MemoryTypeName -Code $module.MemoryType
    }
    $formFactor = Get-FormFactorName -Code $module.FormFactor

    $lines.Add('')
    $lines.Add(('=' * 72))
    $lines.Add("MODULE: $($module.DeviceLocator) / $($module.BankLabel)")
    $lines.Add("Capacity: $capacityGb GB")
    $lines.Add("Memory generation: $generation")
    $lines.Add("Form factor: $formFactor")
    $lines.Add("Part number: $(Format-PropertyValue $module.PartNumber)")
    $lines.Add("Manufacturer: $(Format-PropertyValue $module.Manufacturer)")
    $lines.Add("Current configured bus/data rate: $(Format-PropertyValue $module.ConfiguredClockSpeed) MT/s")
    $lines.Add("Rated maximum bus/data rate: $(Format-PropertyValue $module.Speed) MT/s")
    $lines.Add("Data width: $(Format-PropertyValue $module.DataWidth) bits")
    $lines.Add("Total width (including ECC, if present): $(Format-PropertyValue $module.TotalWidth) bits")
    $lines.Add("Configured voltage: $(Format-PropertyValue $module.ConfiguredVoltage) mV")
    $lines.Add("Rank / attributes: $(Format-PropertyValue $module.Attributes)")
    $lines.Add('')
    $lines.Add('All properties reported by Windows for this module:')

    foreach ($property in ($module.CimInstanceProperties | Sort-Object Name)) {
        $lines.Add("  $($property.Name): $(Format-PropertyValue $property.Value)")
    }
}

if ($arrays.Count -gt 0) {
    $lines.Add('')
    $lines.Add(('=' * 72))
    $lines.Add('MEMORY ARRAY DETAILS')
    foreach ($array in $arrays) {
        foreach ($property in ($array.CimInstanceProperties | Sort-Object Name)) {
            $lines.Add("  $($property.Name): $(Format-PropertyValue $property.Value)")
        }
    }
}

$report = $lines -join [Environment]::NewLine
Write-Host $report
$null = Read-Host 'Press Enter to close this report'
