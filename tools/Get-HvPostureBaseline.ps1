# Read-only hypervisor / VBS posture snapshot for lab notes (doc 69).
# Does not install or enable VMX. Run: .\tools\Get-HvPostureBaseline.ps1 [-OutFile path]

param(
    [string]$OutFile
)

function Get-HypervisorLaunchType {
    try {
        $bcd = & bcdedit /enum "{current}" 2>$null | Out-String
        if ($bcd -match 'hypervisorlaunchtype\s+(\S+)') { return $Matches[1].Trim() }
    } catch { }
    return '(unknown)'
}

$dg = Get-CimInstance -ClassName Win32_DeviceGuard -Namespace root\Microsoft\Windows\DeviceGuard -ErrorAction SilentlyContinue

$lines = @(
    "captured_utc: $([DateTime]::UtcNow.ToString('o'))"
    "computer: $env:COMPUTERNAME"
    ""
    "--- Windows hypervisor / VM features ---"
    "hypervisorlaunchtype_bcd: $(Get-HypervisorLaunchType)"
)

try {
    $feat = Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -ErrorAction Stop
    $lines += "optional_feature_Hyper-V-All: $($feat.State)"
} catch {
    $lines += "optional_feature_Hyper-V-All: (query failed; admin?)"
}

if ($dg) {
    $lines += ""
    $lines += "--- DeviceGuard (WMI) ---"
    $lines += "AvailableSecurityProperties: $($dg.AvailableSecurityProperties -join ',')"
    $lines += "SecurityServicesRunning: $($dg.SecurityServicesRunning -join ',')"
    $lines += "SecurityServicesConfigured: $($dg.SecurityServicesConfigured -join ',')"
    $lines += "VirtualizationBasedSecurityStatus: $($dg.VirtualizationBasedSecurityStatus)"
    $lines += "RequiredSecurityProperties: $($dg.RequiredSecurityProperties -join ',')"
}

$lines += ""
$lines += "--- Processor (partial) ---"
$proc = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
if ($proc) {
    $lines += "Name: $($proc.Name)"
    $lines += "VMMonitorModeExtensions: $($proc.VMMonitorModeExtensions)"
    $lines += "SecondLevelAddressTranslationExtensions: $($proc.SecondLevelAddressTranslationExtensions)"
    $lines += "VirtualizationFirmwareEnabled: $($proc.VirtualizationFirmwareEnabled)"
}

$lines += ""
$lines += "--- System summary (truncated) ---"
try {
    $si = systeminfo 2>$null | Select-String -Pattern 'Hyper-V|Virtualization|VM Monitor'
    if ($si) { $lines += ($si | ForEach-Object { $_.Line.Trim() }) }
    else { $lines += "(no Hyper-V lines in systeminfo)" }
} catch {
    $lines += "(systeminfo unavailable)"
}

$lines += ""
$lines += "reference: docs/eac/69_ring_minus1_hypervisor_tutorial.md"

$text = $lines -join "`n"
if ($OutFile) {
    $dir = Split-Path -Parent $OutFile
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Set-Content -Path $OutFile -Value $text -Encoding UTF8
    Write-Host "Wrote $OutFile"
} else {
    Write-Output $text
}