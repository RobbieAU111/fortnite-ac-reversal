# Hypervisor discovery snapshot for notes/ — supplements Get-HvPostureBaseline.ps1 (docs 71/72).
# Read-only. CPUID vendor leaf needs guest execution; this script uses WMI/CIM + registry + driver names.

param(
    [string]$OutFile,
    [switch]$IncludeDriverNames
)

$lines = New-Object System.Collections.Generic.List[string]
$lines.Add("captured_utc: $([DateTime]::UtcNow.ToString('o'))")
$lines.Add("computer: $env:COMPUTERNAME")
$lines.Add("")

# Get-ComputerInfo (Win10+)
try {
    $ci = Get-ComputerInfo -Property @(
        'OsName', 'OsVersion', 'OsBuildNumber', 'WindowsVersion',
        'HyperVisorPresent', 'HyperVRequirementVirtualizationFirmwareEnabled',
        'HyperVRequirementSecondLevelAddressTranslation', 'HyperVRequirementVMMonitorModeExtensions',
        'DeviceGuardSmartStatus', 'DeviceGuardRequiredSecurityProperties',
        'DeviceGuardAvailableSecurityProperties', 'DeviceGuardSecurityServicesRunning',
        'DeviceGuardSecurityServicesConfigured', 'DeviceGuardCodeIntegrityPolicyEnforcementStatus',
        'DeviceGuardUserModeCodeIntegrityPolicyEnforcementStatus'
    ) -ErrorAction Stop
    $lines.Add('--- Get-ComputerInfo ---')
    $ci.PSObject.Properties | ForEach-Object {
        if ($null -ne $_.Value -and $_.Name -notmatch '^PS') {
            $lines.Add(("{0}: {1}" -f $_.Name, $_.Value))
        }
    }
} catch {
    $lines.Add("--- Get-ComputerInfo ---")
    $lines.Add("(failed: $($_.Exception.Message))")
}

$lines.Add('')
$lines.Add('--- Registry (selected) ---')
$regPaths = @(
    'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard',
    'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity',
    'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Virtualization'
)
foreach ($rp in $regPaths) {
    if (Test-Path $rp) {
        $lines.Add("[$rp]")
        Get-ItemProperty -Path $rp -ErrorAction SilentlyContinue | Format-List | Out-String -Stream | ForEach-Object { $lines.Add($_.TrimEnd()) }
    }
}

if ($IncludeDriverNames) {
    $lines.Add('')
    $lines.Add('--- Drivers (name match hv|vid|vmbus|hyper) ---')
    $pat = 'hv|vid|vmbus|hyper|hvservice|winhv'
    Get-CimInstance Win32_SystemDriver -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match $pat -or $_.PathName -match $pat } |
        ForEach-Object { $lines.Add(("{0} | {1} | {2}" -f $_.Name, $_.State, $_.PathName)) }
}

$lines.Add('')
$lines.Add('--- Manual CPUID (run on this machine) ---')
$lines.Add('Document in notes: CPUID.1 ECX bit31; leaf 0x40000000 vendor string (12 chars); if Microsoft, leaf 0x40000001 EAX (expect Hv#1 interface).')
$lines.Add('See: docs/eac/71_hypervisor_master_compendium.md section 5')

$lines.Add('')
$lines.Add('reference: docs/eac/71_hypervisor_master_compendium.md; docs/eac/72_eac_hv_vm_detection_reversal.md')

$text = ($lines -join "`n")
if ($OutFile) {
    $dir = Split-Path -Parent $OutFile
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    Set-Content -Path $OutFile -Value $text -Encoding UTF8
    Write-Host "Wrote $OutFile"
} else {
    Write-Output $text
}