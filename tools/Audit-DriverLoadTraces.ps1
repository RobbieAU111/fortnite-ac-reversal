# Read-only audit: EAC driver load traces (Fortnite EOS layout)
# Run elevated for Code Integrity / System EVTX sections.
param(
    [switch] $NoAdminOk  # skip events that need elevation
)

function Write-Section($t) { Write-Host "`n=== $t ===" -ForegroundColor Cyan }

Write-Section 'Driver image on disk'
$drvPath = Join-Path $env:WINDIR 'System32\drivers\EasyAntiCheat_EOS.sys'
if (Test-Path -LiteralPath $drvPath) {
    $fi = Get-Item -LiteralPath $drvPath
  $hash = (Get-FileHash -LiteralPath $drvPath -Algorithm SHA256).Hash
    Write-Host "PRESENT $drvPath"
    Write-Host "  Size=$($fi.Length)  LastWriteTime=$($fi.LastWriteTime)"
    Write-Host "  SHA256=$hash"
} else {
    Write-Host "ABSENT  $drvPath  (normal after unload or never installed)"
}

Write-Section 'driverquery (EasyAntiCheat)'
$dq = driverquery /v /fo csv 2>$null | ConvertFrom-Csv -ErrorAction SilentlyContinue
if ($dq) {
    $dq | Where-Object { $_.'Module Name' -match 'EasyAntiCheat' } |
        Format-Table 'Module Name', 'Display Name', 'Driver Type', 'Start Mode', 'State' -AutoSize
    if (-not ($dq | Where-Object { $_.'Module Name' -match 'EasyAntiCheat' })) {
        Write-Host 'No EasyAntiCheat* driver loaded in kernel right now.'
    }
} else {
    Write-Host 'driverquery failed or returned no rows.'
}

Write-Section 'SCM user-mode service'
& sc.exe query EasyAntiCheat_EOS 2>&1
$svcKey = 'HKLM:\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS'
if (Test-Path $svcKey) {
    Get-ItemProperty $svcKey | Select-Object PSPath, DisplayName, Start, Type, ImagePath |
        Format-List
} else {
    Write-Host "MISS $svcKey"
}

Write-Section 'Kernel driver SCM keys (expect MISS on current EOS)'
foreach ($name in @('EasyAntiCheat_EOSSys', 'EasyAntiCheat')) {
    $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$name"
    if (Test-Path $k) { Write-Host "PRESENT $k" } else { Write-Host "absent  $k" }
}

Write-Section 'ErrRpt (WOW6432Node\EasyAntiCheat_EOS)'
$eac = 'HKLM:\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS'
if (Test-Path $eac) {
    Get-ItemProperty $eac |
        Select-Object ErrRpt_LastInitInfo1, ErrRpt_LastInitInfo2, ErrRpt_LastInitTime,
        ErrRpt_LastInitDeploymentId, ErrRpt_LastInitSandboxId,
        ErrRpt_LastUnloadDuration, ProductsInstalled |
        Format-List
} else {
    Write-Host "MISS $eac"
}

Write-Section 'prod-fn deployment cache'
$prod = Join-Path $env:APPDATA 'Roaming\EasyAntiCheat\prod-fn'
if (Test-Path -LiteralPath $prod) {
    Get-ChildItem -LiteralPath $prod -Directory -ErrorAction SilentlyContinue |
        ForEach-Object {
            $n = (Get-ChildItem -LiteralPath $_.FullName -Recurse -File -ErrorAction SilentlyContinue | Measure-Object).Count
            Write-Host "$($_.Name)  ($n files)"
        }
} else {
    Write-Host "MISS $prod"
}

Write-Section 'Install tree (x86)'
$pfx86 = ${env:ProgramFiles(x86)} + '\EasyAntiCheat_EOS'
if (Test-Path -LiteralPath $pfx86) {
    Get-ChildItem -LiteralPath $pfx86 -File -ErrorAction SilentlyContinue |
        Select-Object Name, Length, LastWriteTime | Format-Table -AutoSize
} else {
    Write-Host "MISS $pfx86"
}

Write-Section 'Prefetch (Fortnite / EAC)'
Get-ChildItem "$env:WINDIR\Prefetch\*EASYANTICHEAT*", "$env:WINDIR\Prefetch\*FORTNITE*EAC*" -ErrorAction SilentlyContinue |
    Select-Object Name, LastWriteTime | Format-Table -AutoSize

Write-Section 'Minifilter instances (fltmc)'
try {
    fltmc instances 2>&1
} catch {
    Write-Host 'fltmc unavailable or no permission.'
}

if (-not $NoAdminOk) {
    Write-Section 'Code Integrity operational (last 15, needs admin)'
    try {
        Get-WinEvent -LogName 'Microsoft-Windows-CodeIntegrity/Operational' -MaxEvents 15 -ErrorAction Stop |
            Where-Object { $_.Message -match 'EasyAntiCheat|\.sys' } |
            Select-Object TimeCreated, Id, Message |
            Format-List
    } catch {
        Write-Host "Skipped or empty: $($_.Exception.Message)"
    }

    Write-Section 'System log — service / driver strings (last 30)'
    try {
        Get-WinEvent -LogName System -MaxEvents 200 -ErrorAction Stop |
            Where-Object { $_.Message -match 'EasyAntiCheat' } |
            Select-Object -First 30 TimeCreated, Id, ProviderName, Message |
            Format-List
    } catch {
        Write-Host "Skipped: $($_.Exception.Message)"
    }
}

Write-Section 'Done'
Write-Host 'Full reference: docs/eac/60_driver_load_traces_and_forensics.md'