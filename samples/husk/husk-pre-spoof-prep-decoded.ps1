# ============================================================
#   Husk pre-spoof prep script  .  batch 68.9.92
#   One-shot machine hardener. AC-safe: nothing that leaves an
#   anti-cheat footprint. Run once, reboot if asked, done.
#
#   Changes made:
#     - Memory Integrity / HVCI off   (needed, AC-neutral for EAC/BE)
#     - VBS off                       (needed, AC-neutral)
#     - Microsoft Vulnerable Driver Blocklist off   (needed for BYOVD)
#     - Hyper-V feature off           (needed if installed)
#     - Blocker services stopped + marked Disabled
#     - Blocker processes killed
#     - Husk added to Defender exclusions
#     - SmartScreen off
#     - DNS + ARP caches flushed
#     - Third-party NDIS filters REPORTED + per-filter Y/N unbind
#
#   NOT CHANGED (would flag anti-cheats):
#     - bcdedit testsigning           (Vanguard/EAC/BE all read this)
#     - bcdedit nointegritychecks     (same)
#     - DisableExceptionChainValidation (advanced AC probe surface)
#
#   REVERT PATH:
#     If a previous prep run left testsigning or nointegritychecks
#     ON, this script turns them back OFF on next run.
# ============================================================

$ErrorActionPreference = 'SilentlyContinue'
$Host.UI.RawUI.WindowTitle = 'Husk pre-spoof prep'

$needsReboot = $false
$manualActions = @()

function Write-Section($n, $t) {
    Write-Host ''
    Write-Host "[$n] $t" -ForegroundColor Cyan
}
function Write-Ok($t)   { Write-Host "  $t" -ForegroundColor Green }
function Write-Warn($t) { Write-Host "  $t" -ForegroundColor Yellow }
function Write-Bad($t)  { Write-Host "  $t" -ForegroundColor Red }
function Write-Dim($t)  { Write-Host "  $t" -ForegroundColor DarkGray }

Write-Host ''
Write-Host ' ===============================================================' -ForegroundColor Cyan
Write-Host '   HUSK PRE-SPOOF PREP   |   batch 68.9.92' -ForegroundColor Cyan
Write-Host '   AC-safe. One-time changes. Reboot only if needed.'
Write-Host ' ===============================================================' -ForegroundColor Cyan

# ============================================================
# [1/8]  Detect current security state
# ============================================================
Write-Section '1/9' 'current security state'

$dg = Get-CimInstance -ClassName Win32_DeviceGuard -ErrorAction SilentlyContinue
$hvciOn = $false
$vbsOn  = $false
if ($dg) {
    $hvciOn = ($dg.SecurityServicesRunning -contains 2)
    $vbsOn  = ($dg.VirtualizationBasedSecurityStatus -eq 2)
}
Write-Dim ("HVCI (Memory Integrity): " + $(if($hvciOn){"ON"}else{"off"}))
Write-Dim ("VBS: " + $(if($vbsOn){"ON"}else{"off"}))

$vdbOn = $false
$vdbReg = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config' -Name VulnerableDriverBlocklistEnable -ErrorAction SilentlyContinue
if ($vdbReg -and $vdbReg.VulnerableDriverBlocklistEnable -eq 1) { $vdbOn = $true }
Write-Dim ("Vulnerable Driver Blocklist: " + $(if($vdbOn){"ON"}else{"off"}))

# batch 68.9.93 - AUTHORITATIVE Hyper-V probe. Get-WindowsOptionalFeature
# reports the DISM feature state, which can diverge from reality on boxes
# where bcdedit hypervisorlaunchtype is manually flipped, or where VBS /
# HVCI is bringing up the mini-hypervisor without the full Hyper-V feature.
# Win32_ComputerSystem.HypervisorPresent is sourced from CPUID leaf
# 0x40000000 and returns true iff a Microsoft hypervisor is actively
# running in ring -1 RIGHT NOW. Same probe Preflight.cs uses in-process,
# so the two agree.
$hypervisor = $false
try {
    $cs = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
    $hypervisor = [bool]$cs.HypervisorPresent
} catch { }
Write-Dim ("Hyper-V (HypervisorPresent): " + $(if($hypervisor){"ACTIVE"}else{"inactive"}))

$bcdeditOut = (bcdedit | Out-String)
$testSigOn   = $bcdeditOut -match 'testsigning\s+Yes'
$noIntegrity = $bcdeditOut -match 'nointegritychecks\s+Yes'
$hvLaunchOn  = $bcdeditOut -match 'hypervisorlaunchtype\s+Auto'
if ($testSigOn)   { Write-Warn 'Test signing: ON (will be reverted - AC-flag risk)' }
if ($noIntegrity) { Write-Warn 'nointegritychecks: ON (will be reverted - AC-flag risk)' }

# ============================================================
# [2/8]  REVERT any AC-flag bcdedit flags a previous prep set
# ============================================================
Write-Section '2/9' 'reverting AC-flag bcdedit settings (if any)'

$reverted = $false
if ($testSigOn) {
    & bcdedit /set testsigning off 2>&1 | Out-Null
    Write-Ok 'Test signing: reverted to OFF'
    $reverted = $true
    $needsReboot = $true
}
if ($noIntegrity) {
    & bcdedit /set nointegritychecks off 2>&1 | Out-Null
    Write-Ok 'nointegritychecks: reverted to OFF'
    $reverted = $true
    $needsReboot = $true
}
# Also revert the exception-chain validation registry change if present
$ec = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -Name 'DisableExceptionChainValidation' -ErrorAction SilentlyContinue
if ($ec -and $ec.DisableExceptionChainValidation -eq 1) {
    Remove-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel' -Name 'DisableExceptionChainValidation' -ErrorAction SilentlyContinue
    Write-Ok 'Kernel exception-chain validation: reverted to default'
    $reverted = $true
}
if (-not $reverted) { Write-Dim 'nothing to revert.' }

# ============================================================
# [3/8]  Disable kernel-mode blockers that actually matter
# ============================================================
Write-Section '3/9' 'disabling kernel-mode blockers (persistent)'

if ($hvciOn) {
    try {
        New-Item -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' -Force | Out-Null
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' -Name 'Enabled' -Value 0 -Type DWord
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity' -Name 'WasEnabledBy' -Value 0 -Type DWord
        Write-Ok 'Memory Integrity (HVCI): disabled (reboot required)'
        $needsReboot = $true
    } catch { Write-Bad "Memory Integrity: FAILED to disable - $($_.Exception.Message)" }
} else {
    Write-Dim 'Memory Integrity: already off'
}

if ($vbsOn) {
    try {
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard' -Name 'EnableVirtualizationBasedSecurity' -Value 0 -Type DWord -Force
        & bcdedit /set hypervisorlaunchtype off 2>&1 | Out-Null
        Write-Ok 'VBS + hypervisor launch type: disabled (reboot required)'
        $needsReboot = $true
    } catch { Write-Bad "VBS: FAILED - $($_.Exception.Message)" }
} elseif ($hvLaunchOn) {
    & bcdedit /set hypervisorlaunchtype off 2>&1 | Out-Null
    Write-Ok 'hypervisor launch type: off (reboot required)'
    $needsReboot = $true
} else {
    Write-Dim 'VBS: already off'
}

if ($vdbOn) {
    try {
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Config' -Name 'VulnerableDriverBlocklistEnable' -Value 0 -Type DWord -Force
        Write-Ok 'Vulnerable Driver Blocklist: disabled (reboot required)'
        $needsReboot = $true
    } catch { Write-Bad "Vulnerable Driver Blocklist: FAILED - $($_.Exception.Message)" }
} else {
    Write-Dim 'Vulnerable Driver Blocklist: already off'
}

if ($hypervisor) {
    try {
        Write-Dim '  disabling Hyper-V feature (takes ~30 sec)...'
        $null = Disable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -NoRestart -ErrorAction Stop
        Write-Ok 'Hyper-V feature: disabled (reboot required)'
        $needsReboot = $true
    } catch { Write-Bad "Hyper-V: FAILED - $($_.Exception.Message)" }
} else {
    Write-Dim 'Hyper-V feature: already disabled'
}

# ============================================================
# [4/8]  Stop + disable blocker services (immediate, no reboot)
# ============================================================
Write-Section '3b/9' 'all virtualization optional features (Sandbox/WSL/Containers)'

# batch 68.9.94 - disable EVERY Windows optional feature that activates
# a hypervisor or container isolation layer. Hyper-V alone isn't enough -
# Windows Sandbox, VirtualMachinePlatform, HypervisorPlatform, WSL2, and
# Containers all pull up ring -1 in exactly the same way the full Hyper-V
# feature does, and temp.exe hangs the same way.
$optFeatures = @(
    'Microsoft-Hyper-V-All',
    'Microsoft-Hyper-V',
    'Microsoft-Hyper-V-Hypervisor',
    'HypervisorPlatform',
    'VirtualMachinePlatform',
    'Containers',
    'Containers-DisposableClientVM',       # Windows Sandbox
    'Microsoft-Windows-Subsystem-Linux',   # WSL1
    'HostGuardian'                         # rare - Enterprise guarded host
)
foreach ($feat in $optFeatures) {
    try {
        $f = Get-WindowsOptionalFeature -Online -FeatureName $feat -ErrorAction Stop
        if ($f.State -eq 'Enabled' -or $f.State -eq 'EnablePending') {
            Write-Dim "  disabling $feat ..."
            $null = Disable-WindowsOptionalFeature -Online -FeatureName $feat -NoRestart -ErrorAction Stop
            Write-Ok "  $feat : disabled (reboot required)"
            $needsReboot = $true
        }
    } catch {
        # Feature not available on this SKU / already fully gone - fine.
    }
}

# Kill any running Windows Sandbox / Codex-sandbox sessions. These keep
# the hypervisor armed even after the feature flag is flipped.
# batch 68.9.95 - explicit codex-windows-sandbox-service process name
# (OpenAI Codex / ChatGPT Desktop sandbox service) added. Despite its
# name it does NOT use a hypervisor - but it runs as LocalSystem Auto,
# has open reopen-failure + persistence bugs, and shows up as a blank-
# publisher driver in Husk's blocker report. Stop + disable regardless.
$sandboxProcs = @(
    'WindowsSandbox','WindowsSandboxClient','WindowsSandboxRemoteSession','WindowsSandboxServer',
    'vmcompute','vmwp',
    'codex-windows-sandbox-service','codex-windows-sandbox-setup','codex-command-runner'
)
foreach ($p in $sandboxProcs) {
    try {
        $list = Get-Process -Name $p -ErrorAction Stop
        foreach ($i in $list) {
            Stop-Process -Id $i.Id -Force -ErrorAction SilentlyContinue
            Write-Ok "  killed sandbox proc: $p (pid $($i.Id))"
        }
    } catch { }
}

# batch 68.9.95 - EXPLICIT codex-windows-sandbox-service handling.
# Packaged MSIX service, LocalSystem Auto-start. sc.exe start often
# returns error 87 but sc config + sc stop still work. If left running
# it holds DPAPI refs and blocks the user's post-prep spoof.
$codexSvc = 'CodexSandboxService.OpenAI.Codex'
try {
    $cs = Get-Service -Name $codexSvc -ErrorAction Stop
    if ($cs.Status -ne 'Stopped') {
        & sc.exe stop $codexSvc 2>&1 | Out-Null
        Start-Sleep -Milliseconds 300
        # If sc stop fails (packaged-service quirk, error 87), kill procs directly
        Get-Process -Name 'codex-windows-sandbox-service' -ErrorAction SilentlyContinue |
            ForEach-Object { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue }
    }
    & sc.exe config $codexSvc start= disabled 2>&1 | Out-Null
    Write-Ok "  stopped+disabled Codex sandbox service: $codexSvc"
} catch { }

# Any service that includes the words 'sandbox' or 'hypervisor' in its
# name - stop + disable. Catches installer-managed VM helpers I don't
# know by name.
try {
    Get-Service -ErrorAction Stop | Where-Object {
        $_.Name -match '(?i)sandbox|hypervisor|hyper-v|hvhost|windowscontainers|codexsandbox' -and $_.Status -eq 'Running'
    } | ForEach-Object {
        Stop-Service -Name $_.Name -Force -ErrorAction SilentlyContinue
        try { Set-Service -Name $_.Name -StartupType Disabled -ErrorAction Stop } catch {
            & sc.exe config "$($_.Name)" start= disabled 2>&1 | Out-Null
        }
        Write-Ok "  stopped+disabled sandbox/hv svc: $($_.Name)"
    }
} catch { }

# batch 68.9.95 - deep scan via Win32_Service PathName + Description for
# any third-party service whose image points at Windows Sandbox host
# container APIs. Get-Service name matching is not enough - some
# installers register the service under an opaque GUID / display name
# but the ImagePath still mentions sandbox / WindowsContainers / vmcompute.
try {
    $cim = Get-CimInstance -ClassName Win32_Service -ErrorAction Stop
    foreach ($svc in $cim) {
        $path = "$($svc.PathName)"
        $desc = "$($svc.Description)"
        $name = "$($svc.Name)"
        # Skip Microsoft's own sandbox stack - we handle those via the
        # optional-features disable above. Match only on names that look
        # third-party or third-party-ish signals in ImagePath/Description.
        if ($name -match '^(vmms|vmcompute|hvhost|HvHost|LxssManager|WslService)$') { continue }
        $hit = $false
        if ($path -match '(?i)sandbox|windowscontainers|vmcompute\.exe|codex-windows-sandbox') { $hit = $true }
        elseif ($desc -match '(?i)sandbox|windows containers|hyper-v container') { $hit = $true }
        if (-not $hit) { continue }
        if ($svc.State -eq 'Running' -or $svc.StartMode -eq 'Auto') {
            try { Stop-Service -Name $name -Force -ErrorAction Stop } catch {
                & sc.exe stop "$name" 2>&1 | Out-Null
            }
            try { Set-Service -Name $name -StartupType Disabled -ErrorAction Stop } catch {
                & sc.exe config "$name" start= disabled 2>&1 | Out-Null
            }
            Write-Ok "  stopped+disabled sandbox svc (ImagePath match): $name"
        }
    }
} catch { }

Write-Section '4/9' 'blocker products installed (kernel drivers)'

# batch 68.9.93 - detect installed products whose kernel drivers block
# the spoof. VirtualBox, VMware Workstation/Player, Hyper-V (via DISM),
# Docker Desktop, Sandboxie, Android-emulator hypervisors. Stopping
# the services isn't enough - these load drivers at boot that stay
# resident until Full Uninstall. Offer auto-uninstall Y/N; on N, mark
# as a HARD BLOCK so the spoof will refuse until cleared.

function Get-InstalledBlockers {
    $patterns = @(
        @{ Match = 'Oracle VM VirtualBox|Oracle VirtualBox|^VirtualBox( |$)'; Name = 'Oracle VirtualBox' },
        @{ Match = 'VMware Workstation Pro|VMware Workstation Player|VMware Workstation(?! Tools)'; Name = 'VMware Workstation' },
        @{ Match = 'VMware Horizon Client'; Name = 'VMware Horizon Client' },
        @{ Match = 'Docker Desktop'; Name = 'Docker Desktop' },
        @{ Match = 'Sandboxie'; Name = 'Sandboxie' },
        @{ Match = 'BlueStacks'; Name = 'BlueStacks' },
        @{ Match = 'NoxPlayer|Nox App Player'; Name = 'NoxPlayer' },
        @{ Match = 'LDPlayer'; Name = 'LDPlayer' },
        @{ Match = 'MEmu'; Name = 'MEmu' },
        @{ Match = 'GameLoop'; Name = 'GameLoop' },
        @{ Match = 'Npcap'; Name = 'Npcap (Wireshark)' }
    )
    $hives = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall',
        'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall'
    )
    $found = @()
    foreach ($hive in $hives) {
        try {
            Get-ChildItem $hive -ErrorAction Stop | ForEach-Object {
                $p = Get-ItemProperty $_.PSPath -ErrorAction SilentlyContinue
                if (-not $p.DisplayName) { return }
                foreach ($pat in $patterns) {
                    if ($p.DisplayName -match $pat.Match) {
                        $found += [PSCustomObject]@{
                            Family       = $pat.Name
                            DisplayName  = $p.DisplayName
                            Version      = $p.DisplayVersion
                            UninstallCmd = $p.QuietUninstallString
                            FallbackCmd  = $p.UninstallString
                        }
                        break
                    }
                }
            }
        } catch { }
    }
    return $found
}

$installed = Get-InstalledBlockers
if (-not $installed -or $installed.Count -eq 0) {
    Write-Dim 'no blocker products installed. clean machine.'
} else {
    Write-Warn "found $($installed.Count) blocker product(s):"
    foreach ($i in $installed) {
        Write-Warn "   $($i.DisplayName)  ($($i.Version))"
    }
    Write-Host ''
    Write-Host '  These install kernel drivers that WILL hang the spoof at 180s.' -ForegroundColor Yellow
    Write-Host '  Uninstall them now? [Y = auto-uninstall each / N = skip (spoof' -ForegroundColor Yellow
    Write-Host '  will HARD-REFUSE until they are gone)]' -ForegroundColor Yellow -NoNewline
    $ans = Read-Host ' '
    if ($ans -match '^[Yy]') {
        foreach ($i in $installed) {
            Write-Host ''
            Write-Host "  uninstalling: $($i.DisplayName) ..." -ForegroundColor Cyan
            $cmd = if ($i.UninstallCmd) { $i.UninstallCmd } else { $i.FallbackCmd }
            if (-not $cmd) {
                Write-Bad "    no uninstall string known - uninstall manually via Settings > Apps"
                $manualActions += "uninstall $($i.DisplayName) manually"
                continue
            }
            # Try to coerce into a silent uninstall
            try {
                # MsiExec product uninstalls: force /qn
                if ($cmd -match '(?i)msiexec') {
                    $g = [regex]::Match($cmd,'\{[0-9A-F\-]{36}\}').Value
                    if ($g) {
                        Start-Process 'msiexec.exe' -ArgumentList "/x $g /qn /norestart" -Wait -WindowStyle Hidden
                    } else {
                        Start-Process 'cmd.exe' -ArgumentList "/c $cmd /qn /norestart" -Wait -WindowStyle Hidden
                    }
                } else {
                    # VirtualBox installer accepts -silent; Docker accepts /quiet; others try /S
                    # Parse exe + args
                    $exe = ''
                    $args = ''
                    if ($cmd -match '^"([^"]+)"\s*(.*)$') { $exe = $matches[1]; $args = $matches[2] }
                    else { $parts = $cmd -split ' ',2; $exe = $parts[0]; if ($parts.Count -gt 1) { $args = $parts[1] } }
                    # Append quiet flags based on product family
                    switch -Wildcard ($i.Family) {
                        'Oracle VirtualBox' { $args = "-silent $args" }
                        'VMware Workstation' { $args = "/S /v`"/qn REBOOT=ReallySuppress`" $args" }
                        'VMware Horizon Client' { $args = "/silent /norestart $args" }
                        'Docker Desktop' { $args = "uninstall --quiet $args" }
                        default { $args = "/S /qn $args" }
                    }
                    Write-Dim "    $exe $args"
                    Start-Process $exe -ArgumentList $args -Wait -WindowStyle Hidden -ErrorAction Stop
                }
                Write-Ok "    uninstalled $($i.DisplayName)"
                $needsReboot = $true
            } catch {
                Write-Bad "    FAILED to auto-uninstall - open Settings > Apps > $($i.DisplayName) > Uninstall"
                $manualActions += "uninstall $($i.DisplayName) manually (auto-uninstall failed)"
            }
        }
        Write-Warn '  Reboot required for uninstall to fully release kernel drivers.'
    } else {
        Write-Bad '  SKIPPED. Spoofer will refuse to run until these are uninstalled.'
        foreach ($i in $installed) {
            $manualActions += "uninstall $($i.DisplayName)"
        }
    }
}

Write-Section '5/9' 'stopping + disabling blocker services'

$services = @(
    'MBAMService','MBAMEssentials','avast! Antivirus','AvastSvc','AVGSvc','avgsvc','avgnt','AntiVirSchedulerService','AntiVirService',
    'McAfeeFramework','McShield','mfemms','McAPExe','NortonSecurity','NAV','Norton Security Service',
    'ekrn','ESET Service','EraAgentSvc','KavSvc','klnagent','avp','AVP','KLIF',
    'BdDesktopSvc','VSSERV','UPDATESRV','WRCoreService','WRSVC','CSAgent','SentinelAgent',
    'Sysmon','Sysmon64','CbDefense','CbComms','CylanceSvc','CyOptics','CyMemDef',
    'cyveraservice','traps','SAVService','SophosFileScanner','SophosHealth','SophosMCSAgent',
    'tmbmsrv','ntrtscan','TmPfw','EmsisoftService','GRD','fshoster32','fsaua','fsorsp',
    'DIService','CRAService','CybereasonService','PavFnSvr','PAVFNSVR','PSHost','cmdagent',
    'Sense','WdNisSvc',
    'WindscribeService','NordVPNService','NordVPN Service','nordlynx','Mullvad VPN','Mullvad Daemon',
    'ProtonVPN Service','ExpressVPN Service','ExpressVPNConnectivityService','ExpressVPNCli',
    'OpenVPNService','OpenVPN','SurfsharkService','SurfsharkAutoProtect',
    'PrivateInternetAccessService','pia-service','Private Internet Access Service',
    'cyberghostvpn','CyberGhostService','TunnelBearMaintenance','hmasvc','KeepSolidVPNSvc',
    'PureVPNService','WireGuardManager','WireSockService','Hotspot Shield Service','HSSELERTService',
    'ZeroTierOneService','TailscaleIPN','goodbyedpi',
    'VBoxNetLwf','VBoxNetAdp','VBoxSDS','VBoxUSBMon','VBoxDrv','VBoxUSB',
    'VMAuthdService','VMwareHostd','vmnetbridge','VMUSBArbService','VMnetDHCP','VMwareNatService',
    'vm3dservice','VGAuthService','vmware-authd','vmusbarbitrator','VMnetAdapter',
    'LxssManager','WslService','HvHost','vmcompute','hcsCommon',
    'com.docker.service','com.docker.proxy','vpnkit','docker',
    'npcap','klim6',
    'ZSATunnel','ZSAService','PanGpa','PanGps','FortiClient','FA_Scheduler','FortiShield',
    'csc_vpnagent','vpnagent','CiscoSecureClientServiceAgent','CPE_svc',
    'vgc','vgk','faceit','faceitservice','ESEA','ESEA Service',
    'neacsafe64','xhunter1','nprotect',
    'TeamViewer','AnyDesk Service','Splashtop Streamer'
)

$stopped = 0; $disabled = 0; $notFound = 0
foreach ($svc in $services) {
    try {
        $s = Get-Service -Name $svc -ErrorAction Stop
        if ($s.Status -ne 'Stopped') {
            Stop-Service -Name $svc -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 100
            $stopped++
        }
        if ((Get-Service -Name $svc).StartType -ne 'Disabled') {
            try { Set-Service -Name $svc -StartupType Disabled -ErrorAction Stop; $disabled++ }
            catch { & sc.exe config "$svc" start= disabled 2>&1 | Out-Null }
        }
    } catch { $notFound++ }
}
Write-Ok "$stopped stopped, $disabled marked Disabled, $notFound not installed"

# ============================================================
# [5/8]  Kill blocker processes
# ============================================================
Write-Section '6/9' 'killing blocker processes'

$procs = @(
    'FortniteClient-Win64-Shipping','FortniteLauncher','FortniteClient-Win64-Shipping_EAC_EOS',
    'EpicGamesLauncher','EpicWebHelper','EpicOnlineServicesUIHelper','EpicOnlineServices',
    'EasyAntiCheat','EasyAntiCheat_EOS','EASLauncher','UnrealCEFSubProcess',
    'BEService','BEDaisy','BEClient_x64',
    'vgc','vgk','faceit-ac','faceit',
    'TeamViewer','AnyDesk','Splashtop',
    'steam','steamwebhelper','Battle.net','Agent',
    'Riot Client','RiotClientServices','VALORANT-Win64-Shipping',
    'RainbowSix','R6_launcher','r5apex',
    'vmware','vmware-vmx','vmware-tray','vmware-unity-helper','vmware-view',
    'VirtualBox','VBoxHeadless','VBoxSVC','VBoxTray','VBoxSDS','VBoxManage',
    'vmnat','vmnetdhcp','vmware-authd',
    'Docker Desktop','docker','com.docker.proxy','com.docker.service','vpnkit',
    'wsl','wslhost','wslservice'
)
$killed = 0
foreach ($p in $procs) {
    try {
        $instances = Get-Process -Name $p -ErrorAction Stop
        foreach ($inst in $instances) {
            try { Stop-Process -Id $inst.Id -Force -ErrorAction Stop; $killed++ } catch { }
        }
    } catch { }
}
Write-Ok "$killed processes killed"

# ============================================================
# [6/8]  Third-party NDIS filter REPORT + opt-in unbind
# ============================================================
Write-Section '6b/9' 'orphaned driver store cleanup (VBoxNetAdp etc.)'

# batch 68.9.95 - FORCED orphaned VBox driver purge.
#
# Prior behaviour (68.9.94) only walked pnputil /enum-drivers. In practice
# Oracle's VBox uninstaller frequently removes the OEM##.inf from the driver
# store while leaving the service registration + loaded .sys resident - so
# pnputil has nothing to enumerate and the script used to produce the
# "no orphaned third-party driver packages found" false-negative, while
# `sc query VBoxNetAdp` still returns SERVICE_RUNNING.
#
# Order matters:
#   1. netcfg -u VBoxNetLwf    (release NDIS LightWeight filter binding -
#                               only reliable method; pnputil cannot do this)
#   2. remove device instances via pnputil /remove-device /force
#   3. sc stop + sc delete each VBox service (filter FIRST, then adp/usb/sup)
#   4. pnputil /delete-driver OEMnn.inf /uninstall /force for Oracle/vbox INFs
#   5. sweep leftover .sys in System32\drivers\ - if locked, schedule
#      MoveFileEx /DELAY_UNTIL_REBOOT via a P/Invoke
#   6. sweep residual HKLM\SYSTEM\CurrentControlSet\Services\VBox* keys
#   7. verify via Win32_SystemDriver / registry - residency = reboot required
$vboxServices    = @('VBoxNetLwf','VBoxNetAdp','VBoxUSBMon','VBoxSup','VBoxUSB','VBoxDrv','VBoxSDS')
$vboxDriverFiles = @(
    'VBoxNetAdp6.sys','VBoxNetAdp.sys','VBoxNetLwf.sys',
    'VBoxSup.sys','VBoxDrv.sys','VBoxUSBMon.sys','VBoxUSB.sys'
)

# MoveFileEx MOVEFILE_DELAY_UNTIL_REBOOT P/Invoke, so a .sys we cannot
# delete because it is still loaded gets scheduled for removal at next
# boot. Falls back to schtasks on failure.
if (-not ([System.Management.Automation.PSTypeName]'HuskPrep.PendingDelete').Type) {
    Add-Type @'
using System;
using System.Runtime.InteropServices;
namespace HuskPrep {
    public static class PendingDelete {
        [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)]
        static extern bool MoveFileExW(string lpExistingFileName, string lpNewFileName, uint dwFlags);
        public const uint MOVEFILE_DELAY_UNTIL_REBOOT = 0x4;
        public static bool Schedule(string path) {
            return MoveFileExW(path, null, MOVEFILE_DELAY_UNTIL_REBOOT);
        }
    }
}
'@ -ErrorAction SilentlyContinue
}

# 1. Unbind NDIS LWF filter so device-instance removal + driver-package
# delete do not return ERROR_INF_IN_USE_BY_DEVICES.
try {
    $nc = & netcfg.exe -u VBoxNetLwf 2>&1 | Out-String
    if ($nc -match '(?i)success|removed|not installed') { Write-Dim "  netcfg -u VBoxNetLwf: $($nc.Trim())" }
} catch { }

# 2. Remove device instances for everything Oracle / VBox-named
try {
    $pnpDevs = Get-PnpDevice -ErrorAction SilentlyContinue | Where-Object {
        $_.Manufacturer -eq 'Oracle Corporation' -or
        $_.FriendlyName -match '(?i)VirtualBox|VBox Host-Only|VBox NDIS'
    }
    foreach ($d in $pnpDevs) {
        try {
            Disable-PnpDevice -InstanceId $d.InstanceId -Confirm:$false -ErrorAction SilentlyContinue
            & pnputil.exe /remove-device "$($d.InstanceId)" /force 2>&1 | Out-Null
            Write-Ok "  removed device: $($d.FriendlyName)"
        } catch { }
    }
} catch { }

# 3. Stop + delete VBox services (filter FIRST, then everything else)
foreach ($svc in $vboxServices) {
    try {
        $s = Get-Service -Name $svc -ErrorAction Stop
        if ($s.Status -ne 'Stopped') {
            try { Stop-Service -Name $svc -Force -ErrorAction Stop } catch {
                & sc.exe stop $svc 2>&1 | Out-Null
            }
        }
        & sc.exe delete $svc 2>&1 | Out-Null
        Write-Ok "  sc delete $svc"
        $needsReboot = $true
    } catch { }
}

# 4. pnputil /delete-driver on every driver package whose Provider is
# Oracle Corporation OR whose Original Name starts with vbox. Also
# retained the 68.9.94 wider sweep for VMware / Sandboxie / BlueStacks /
# emulators / Npcap (those uninstallers have the same pattern).
try {
    $pn = & pnputil.exe /enum-drivers 2>$null | Out-String
    $blocks = $pn -split '(?ms)(?=Published Name:|Published name:|Driver Name:)'
    $providers = @('Oracle','VMware','Sandboxie','BlueStacks','Nox','LDPlayer','MEmu','GameLoop','Wireshark','Riverbed')
    $purged = 0
    foreach ($b in $blocks) {
        if (-not $b.Trim()) { continue }
        $pub  = if ($b -match '(?mi)^Published [Nn]ame\s*:\s*(\S+)') { $Matches[1] }
                elseif ($b -match '(?mi)^Driver Name\s*:\s*(\S+)')   { $Matches[1] }
                else { $null }
        $prov = if ($b -match '(?mi)^(Driver provider|Provider [Nn]ame|Provider)\s*:\s*(.+)$') { $Matches[2].Trim() } else { '' }
        $orig = if ($b -match '(?mi)^Original Name\s*:\s*(.+)$') { $Matches[1].Trim() } else { '' }
        $cls  = if ($b -match '(?mi)^Class\s*Name\s*:\s*(.+)$')  { $Matches[1].Trim() } else { '' }
        if (-not $pub) { continue }
        $hit = $false
        foreach ($p in $providers) { if ($prov -match "(?i)$p") { $hit = $true; break } }
        if (-not $hit -and $orig -match '(?i)^(vbox|vmware|nox|bluestacks|ld|memu|npcap|npf)') { $hit = $true }
        if (-not $hit) { continue }
        try {
            $out = & pnputil.exe /delete-driver $pub /uninstall /force 2>&1 | Out-String
            Write-Ok "  purged $pub  ($prov / $orig$(if($cls){" / $cls"}))"
            $purged++
            $needsReboot = $true
        } catch {
            Write-Warn "  could not purge $pub : $($_.Exception.Message)"
        }
    }
    if ($purged -eq 0) { Write-Dim '  (pnputil: no OEM INFs matched - checking for loaded-but-orphaned drivers)' }
} catch {
    Write-Dim "  (pnputil enum failed - $($_.Exception.Message))"
}

# 5. Sweep leftover .sys files. If still mapped (driver resident) they
# cannot be deleted live - schedule MoveFileEx pending-delete + mark
# reboot-required.
foreach ($f in $vboxDriverFiles) {
    $p = Join-Path $env:SystemRoot "System32\drivers\$f"
    if (Test-Path -LiteralPath $p) {
        try {
            Remove-Item -LiteralPath $p -Force -ErrorAction Stop
            Write-Ok "  deleted $p"
        } catch {
            $ok = $false
            try { $ok = [HuskPrep.PendingDelete]::Schedule($p) } catch { }
            if ($ok) {
                Write-Ok "  scheduled pending-delete (post-reboot): $p"
                $needsReboot = $true
            } else {
                # schtasks fallback - delete at next startup
                $tn = "HuskPrepPurge_" + [guid]::NewGuid().ToString('N').Substring(0,8)
                $cmd = "cmd /c del /f /q `"$p`""
                try {
                    & schtasks.exe /Create /TN $tn /TR $cmd /SC ONSTART /RU SYSTEM /F 2>&1 | Out-Null
                    Write-Ok "  scheduled onstart task $tn to delete $p"
                    $needsReboot = $true
                } catch {
                    Write-Warn "  could not schedule delete for $p"
                }
            }
        }
    }
}

# 6. Residual Services registry keys (after sc delete they may still be
# marked-for-delete; this catches the VBoxDrv/VBoxUSB variants).
foreach ($svc in $vboxServices) {
    $k = "HKLM:\SYSTEM\CurrentControlSet\Services\$svc"
    if (Test-Path $k) {
        try {
            Remove-Item -LiteralPath $k -Recurse -Force -ErrorAction Stop
            Write-Ok "  removed reg key $k"
        } catch { }
    }
}

# 7. Residency check. Reports via Win32_SystemDriver (walks the kernel
# driver table, picks up loaded-but-no-INF orphans - the exact false-
# negative state 68.9.94 was missing).
try {
    $still = Get-CimInstance Win32_SystemDriver -ErrorAction Stop |
             Where-Object { $_.PathName -match '(?i)VBox' }
    if ($still) {
        $names = ($still | ForEach-Object { $_.Name }) -join ', '
        Write-Warn "  VBox driver(s) still resident until reboot: $names"
        $needsReboot = $true
    } else {
        Write-Ok '  no VBox drivers resident. purge clean.'
    }
} catch { }

Write-Section '7/9' 'third-party NDIS filters (report + per-filter prompt)'

& ipconfig /flushdns  | Out-Null
& arp -d * 2>&1 | Out-Null
& netsh interface ip delete arpcache 2>&1 | Out-Null
Write-Dim 'DNS + ARP caches flushed.'

try {
    $bindings = Get-NetAdapterBinding -AllBindings -ErrorAction Stop
    $bad = @()
    foreach ($b in $bindings) {
        if (-not $b.Enabled) { continue }
        if ($b.ComponentID -match '^(ms_|microsoft_)') { continue }
        $bad += $b
    }
    if ($bad.Count -eq 0) {
        Write-Ok 'no third-party NDIS filters bound. NIC stack clean.'
    } else {
        $uniqueIds = $bad | Select-Object -ExpandProperty ComponentID -Unique
        Write-Warn "found $($uniqueIds.Count) third-party NDIS component(s):"
        foreach ($b in ($bad | Select-Object -Unique ComponentID,DisplayName)) {
            Write-Warn "   $($b.ComponentID)  ($($b.DisplayName))"
        }
        Write-Host ''
        Write-Host '  These MIGHT block MAC rotation during spoof. They might also be fine.' -ForegroundColor Yellow
        Write-Host '  Only unbind if your spoof is hitting the 180s ceiling error.' -ForegroundColor Yellow
        Write-Host '  Unbinding Wireshark NPCAP = no Wireshark captures.' -ForegroundColor Yellow
        Write-Host '  Unbinding VirtualBox NDIS = no VBox Bridged networking (NAT still fine).' -ForegroundColor Yellow
        Write-Host ''
        Write-Host '  Unbind all? [Y = unbind + mark reboot / N = skip]' -ForegroundColor Yellow -NoNewline
        $ans = Read-Host ' '
        if ($ans -match '^[Yy]') {
            foreach ($cid in $uniqueIds) {
                try {
                    $null = & netcfg.exe -u "$cid" 2>&1
                    Write-Ok "   unbind queued: $cid"
                    $needsReboot = $true
                } catch { }
            }
            Write-Warn '  Reboot required for unbind to take effect.'
        } else {
            Write-Dim '  skipped NDIS unbind. If spoof fails with 180s ceiling,'
            Write-Dim '  re-run this script and say Y here.'
        }
    }
} catch { Write-Dim "(could not enumerate NDIS bindings - $($_.Exception.Message))" }

# ============================================================
# [7/8]  Defender exclusions + SmartScreen (immediate)
# ============================================================
Write-Section '8/9' 'Defender exclusions + SmartScreen'

try {
    $husk = Join-Path $env:LOCALAPPDATA 'Husk'
    Add-MpPreference -ExclusionPath $husk -ErrorAction SilentlyContinue
    Add-MpPreference -ExclusionProcess 'Husk.exe' -ErrorAction SilentlyContinue
    Add-MpPreference -ExclusionProcess 'temp.exe' -ErrorAction SilentlyContinue
    Write-Ok "Defender exclusion added: $husk"
} catch { Write-Dim '(Defender already off or no perms)' }

try {
    Set-ItemProperty -Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer' -Name 'SmartScreenEnabled' -Value 'Off' -Type String -Force -ErrorAction SilentlyContinue
    Set-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\System' -Name 'EnableSmartScreen' -Value 0 -Type DWord -Force -ErrorAction SilentlyContinue
    Write-Ok 'SmartScreen disabled'
} catch { Write-Dim '(SmartScreen already off or no perms)' }

# ============================================================
# [8/8]  Boot-time anti-cheat drivers (manual uninstall required)
# ============================================================
Write-Section '9/9' 'boot-time anti-cheat drivers (manual uninstall needed)'

$boot = @()
foreach ($b in @('vgk','vgc','faceit','faceitservice','ESEA','ESEA Service','nprotect','xhunter1','neacsafe64')) {
    try {
        $s = Get-Service -Name $b -ErrorAction Stop
        if ($s.StartType -eq 'Boot' -or $s.StartType -eq 'System') { $boot += $b }
    } catch { }
}
if ($boot.Count -gt 0) {
    Write-Bad "WARNING: $($boot -join ', ')"
    Write-Bad '  These load at boot before anything can stop them.'
    Write-Bad '  You MUST UNINSTALL the matching client:'
    Write-Bad '    vgk / vgc   -> uninstall Valorant / League of Legends'
    Write-Bad '    faceit*     -> uninstall FACEIT client'
    Write-Bad '    ESEA        -> uninstall ESEA client'
    Write-Bad '    nprotect    -> uninstall the game using nProtect GameGuard'
    Write-Bad '    xhunter1    -> uninstall the game using Wellbia XignCode3'
    Write-Bad '    neacsafe64  -> uninstall NetEase launcher / the NEAC game'
    $manualActions += 'uninstall boot-loaded anti-cheat(s): ' + ($boot -join ', ')
} else {
    Write-Ok 'none found. good.'
}

# ============================================================
# batch 68.9.95 - AUTHORITATIVE POST-PREP HYPERVISOR RE-CHECK
# ============================================================
# Every disable above has been applied. If HypervisorPresent STILL
# reads true at this point then something on the machine is actively
# arming ring -1 outside of what we can see from PowerShell - usually:
#   - an open Windows Sandbox / WSL2 / Docker Desktop window
#   - a running Hyper-V VM (vmwp.exe per VM)
#   - VirtualBox 6.1+ running in Hyper-V mode with a VM up
#   - the machine is itself a nested-virt guest
# In every case the spoof will hit the 180s ceiling with 14/21 stages
# skipped, so we hard-tell the user what to do BEFORE they hit Spoof.
Write-Host ''
Write-Host '[post] authoritative hypervisor re-check' -ForegroundColor Cyan
$postHv = $false
try {
    $cs2 = Get-CimInstance -ClassName Win32_ComputerSystem -ErrorAction Stop
    $postHv = [bool]$cs2.HypervisorPresent
} catch { }
if ($postHv) {
    Write-Bad 'HypervisorPresent is STILL TRUE after all disables.'
    Write-Bad ''
    Write-Bad 'Something is keeping the hypervisor armed. Check for:'
    Write-Bad '  - an open Windows Sandbox window (close it)'
    Write-Bad '  - a running Codex / ChatGPT Desktop app (quit it)'
    Write-Bad '  - a running Hyper-V VM (vmwp.exe - close the VM window)'
    Write-Bad '  - VirtualBox 7.x with a VM powered on (shut down the VM)'
    Write-Bad '  - WSL2 distros running (wsl --shutdown)'
    Write-Bad '  - Docker Desktop (quit from the tray)'
    Write-Bad '  Close whatever is running, then re-run this prep script.'
    $manualActions += 'HypervisorPresent still TRUE - close any open Sandbox/VM/WSL and re-run prep'
    $needsReboot = $true
} else {
    Write-Ok 'HypervisorPresent: false. ring -1 is down. clear to spoof.'
}

# ============================================================
# summary
# ============================================================
Write-Host ''
if ($needsReboot) {
    Write-Host ' ===============================================================' -ForegroundColor Red
    Write-Host '   REBOOT REQUIRED' -ForegroundColor Red
    Write-Host '   At least one change above only takes effect after reboot.' -ForegroundColor Red
    Write-Host '   After reboot, open Husk and spoof. You do NOT need to re-run' -ForegroundColor Red
    Write-Host '   this script.' -ForegroundColor Red
    Write-Host ' ===============================================================' -ForegroundColor Red
    if ($manualActions.Count -gt 0) {
        Write-Host ''
        Write-Host '   MANUAL ACTIONS STILL OUTSTANDING:' -ForegroundColor Yellow
        foreach ($m in $manualActions) { Write-Host "     - $m" -ForegroundColor Yellow }
    }
    Write-Host ''
    Write-Host 'Reboot now? [Y/N]' -ForegroundColor Yellow -NoNewline
    $k = Read-Host ' '
    if ($k -match '^[Yy]') {
        Write-Host 'Rebooting in 5 seconds. Save work.' -ForegroundColor Red
        Start-Sleep -Seconds 5
        Restart-Computer -Force
    } else {
        Write-Host 'OK. Reboot manually when ready. After reboot, launch Husk.' -ForegroundColor Yellow
    }
} else {
    Write-Host ' ===============================================================' -ForegroundColor Green
    Write-Host '   READY. Nothing needed a reboot. Open Husk and click Spoof.' -ForegroundColor Green
    if ($manualActions.Count -gt 0) {
        Write-Host '   NOTE: manual actions still outstanding:' -ForegroundColor Yellow
        foreach ($m in $manualActions) { Write-Host "     - $m" -ForegroundColor Yellow }
    }
    Write-Host ' ===============================================================' -ForegroundColor Green
}

Write-Host ''
Write-Host 'Press any key to close this window ...' -ForegroundColor DarkGray
$null = $Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
