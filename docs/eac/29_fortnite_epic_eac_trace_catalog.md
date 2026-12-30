# Fortnite + Epic + EAC-EOS — full trace and artifact catalog

**Purpose:** Single reference for **every class of local artifact** Fortnite, the Epic launcher, and EAC-EOS can leave — for DFIR, ban-appeal hygiene, and `env_worker` drift research. Operational “cleaner” steps stay an **inventory only**; see [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) Parts 5–7.

**Tags:** `[byte]` pinned corpus · `[observed]` live host · `[ext]` Epic/EOS public · `[inf]` inference

**Host note:** Traces exist only after install/play. A machine without Fortnite may show **none** of the install paths below.

---

## 0. Two questions traces answer

| Question | Needs |
|----------|--------|
| “Did this PC run Fortnite / EAC?” | DFIR: Prefetch, Amcache, logs, `ErrRpt_*` |
| “Will the next launch match a banned HWID?” | Live collectors — [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md), not log deletion alone |

---

## 1. Executables and services (names to hunt)

### 1.1 Game and launcher

| Binary | Role |
|--------|------|
| `FortniteClient-Win64-Shipping.exe` | Game client |
| `FortniteClient-Win64-Shipping_EAC_EOS.exe` | EAC-wrapped launcher entry |
| `FortniteLauncher.exe` | Legacy/aux launcher strings in corpus |
| `EpicGamesLauncher.exe` | Epic Games Store |
| `EpicWebHelper.exe` | Embedded web |

### 1.2 EAC-EOS stack

| Binary | Role |
|--------|------|
| `EasyAntiCheat_EOS.exe` | User-mode service |
| `EasyAntiCheat_EOS.dll` | In-game agent (`b.dll` in dossier) |
| `EasyAntiCheat_EOS.sys` | Kernel driver (transient load) `[byte]` |
| `EasyAntiCheat_EOSSetup.exe` / installer | Install/uninstall |
| `anticheatlauncher.log` grammar | Session install log `[byte]` in `09` |

### 1.3 SCM (at rest)

| Service | Registry | Notes |
|---------|----------|-------|
| `EasyAntiCheat_EOS` | `HKLM\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS` | User-mode, demand start `[observed]` |
| Kernel `EasyAntiCheat_EOSSys` | — | **Not persisted at rest** on current EOS layout `[byte]` |

---

## 2. Filesystem — install and program data

### 2.1 Fortnite install tree (typical Epic path)

```
C:\Program Files\Epic Games\Fortnite\
  FortniteGame\
    Binaries\Win64\
      FortniteClient-Win64-Shipping.exe
      FortniteClient-Win64-Shipping_EAC_EOS.exe
      EasyAntiCheat\
        Settings.json                    — 10 string keys, per-install EAC config [byte]
      *.dll, *.pak, anti-cheat drops
    Content\                             — pak assets (not identity-heavy)
```

### 2.2 EAC program data

```
C:\ProgramData\EasyAntiCheat_EOS\        — EOS persistent config, boot cookies [byte]
C:\ProgramData\EasyAntiCheat\            — legacy non-EOS (other titles)
C:\Program Files (x86)\EasyAntiCheat_EOS\ — deployed driver/module cache (pin-dependent)
C:\Program Files (x86)\EasyAntiCheat\     — legacy
```

### 2.3 Epic program data

```
C:\ProgramData\Epic\
  EpicGamesLauncher\Data\Logs\           — launcher + EAC start/stop [byte]
  EpicGamesLauncher\                     — manifests, webcache fragments
  EasyAntiCheat\Logs\                    — `[Platform][Component]` lines [byte]
  SocialBackendCache\                    — social graph cache
  UnrealEngineLauncher\                  — if present
```

### 2.4 Per-user — Fortnite saved state

```
%LOCALAPPDATA%\FortniteGame\
  Saved\
    Logs\                                — session/client logs (account correlation) [ext]
    Config\
      WindowsClient\                       — GameUserSettings.ini, scalability
      *.ini                                — keybinds, last user
    Crashes\                               — WER-style dumps, hardware hints
    Demos\                                 — replay files (if enabled)
    LMS\                                   — learning manager / cached data
    PersistentDownloadDir\                 — manifests, staged patches
    Cloud\                                 — cloud save payloads (if used)
    webcache\ / WebCache\                  — embedded browser
  Intermediate\                            — shader/pipeline cache (build-specific)
```

### 2.5 Per-user — Epic launcher

```
%LOCALAPPDATA%\EpicGamesLauncher\
  Saved\
    Config\Windows\                        — launcher settings
    Data\
      Staged\                              — staging manifests
    Logs\                                  — auth, download, EAC events
    webcache_*\                            — Chromium cache (cookies, account UI)
    DeviceIdCache                          — Epic device fingerprint [ext]
    HardwareSurvey\                        — optional survey payloads [inf]
```

### 2.6 Per-user — EAC

```
%LOCALAPPDATA%\EasyAntiCheat_EOS\
%LOCALAPPDATA%\EasyAntiCheat\             — legacy
%APPDATA%\Roaming\EasyAntiCheat\
  prod-fn\                                 — Fortnite deployment sandbox [byte] digest §7
    <deployment-id>\                       — module cache, CDN-pinned blobs
```

### 2.7 System profile (service context)

```
C:\Windows\SysWOW64\config\systemprofile\AppData\Roaming\EasyAntiCheat\
  service.log                              — cited in digest §7 [byte]
```

---

## 3. Registry — EAC anchors

### 3.1 WOW6432Node root (primary)

```
HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS\
  ErrRpt_LastInitInfo1          — QWORD kernel VA of last driver mapping [byte]
  ErrRpt_LastInitInfo2          — DWORD image size [byte]
  ErrRpt_LastInitTime
  ErrRpt_LastInitDeploymentId
  ErrRpt_LastInitSandboxId
  ErrRpt_GameState / ErrRpt_ServiceState
  ErrRpt_GameCrashExitStatus / ExitTime / CreateTime
  ErrRpt_LastUnloadDuration
  ProductsInstalled             — other EAC titles on box
  Attestation\QuoteKeyStatus    — TPM quote provisioning [byte]
  Attestation\QuoteKeyStatusCode
```

### 3.2 Other EAC keys

```
HKLM\SOFTWARE\EasyAntiCheat_EOS\
HKCU\Software\EasyAntiCheat\               — per-user if present
HKLM\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS\
  ImagePath, Type, Start, FailureActions
  Security descriptor — Everyone SERVICE_START [observed]
```

### 3.3 TPM (Windows platform)

```
HKLM\SYSTEM\CurrentControlSet\Services\Tpm\PlatformQuoteKeys\
  EacQuoteKey
  AttestationKey
```

### 3.4 Epic launcher (examples)

```
HKLM\SOFTWARE\Epic Games\EpicGamesLauncher\
HKCU\Software\Epic Games\EpicGamesLauncher\
HKLM\SOFTWARE\WOW6432Node\Epic Games\EpicGamesLauncher\
```

### 3.5 Fortnite / UE (examples)

```
HKCU\Software\Epic Games\Unreal Engine\Identifiers\        — machine/account hashed ids [inf]
HKCU\Software\Epic Games\Fortnite\                         — if present per build
```

### 3.6 OS identity EAC reads (not “EAC keys” but collected)

```
HKLM\SOFTWARE\Microsoft\Cryptography\MachineGuid
HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ (InstallDate, ProductId, DigitalProductId)
HKLM\SYSTEM\CurrentControlSet\Control\IDConfigDB\...
HKLM\SYSTEM\CurrentControlSet\Control\Class\{4d36e972...}\ (network MAC history)
```

See [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) for collector detail.

---

## 4. Inter-process objects (runtime)

| Object | Role |
|--------|------|
| Named pipe `\\.\pipe\EACP` (or pin-specific name) | Agent ↔ service framing AES-GCM `[byte]` |
| Section `Global\EasyAntiCheat_EOSBin` | Shared mapping ~64 KiB `[byte]` |
| Events | Heartbeat / scan / kick signaling `[inf]` |
| Device `\Device\EasyAntiCheat_EOS` | IOCTL `0x22E0xx` bank `[byte]` |

Absent when game not running; may appear in crash dumps / pagefile.

---

## 5. Network and telemetry

### 5.1 Endpoints (representative)

```
https://api.epicgames.dev/telemetry/...AppID=EOSSDK.AntiCheatExt.Service...
https://datarouter.ol.epicgames.com/...AppID=easyanticheat...
https://api.epicgames.dev/...                                    — EOS backend [ext]
```

### 5.2 Local evidence of network use

| Artifact | Content |
|----------|---------|
| SRUM `C:\Windows\System32\sru\SRUDB.dat` | Per-exe bytes ~60d |
| Firewall / WFP logs | If enabled |
| Epic launcher logs | URL + session start |
| DNS cache | Short TTL |

Payload fields cited in digest: `entId`, `SessionId`, `BuildId`, `OSName`, `OSVer`, EOS GUIDs `[byte]`.

---

## 6. Windows DFIR (cross-cutting)

Full prose in [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) Part 2–3. Master checklist:

| # | Artifact | Fortnite/EAC relevance |
|---|----------|------------------------|
| 1 | Prefetch `*.pf` | `FORTNITECLIENT*`, `EASYANTICHEAT*`, `EPICGAMESLAUNCHER*` |
| 2 | Amcache.hve | SHA1 of executed binaries |
| 3 | Shimcache | Path + mtime, survives uninstall |
| 4 | BAM `...\bam\UserSettings\<SID>` | Last run times |
| 5 | MUICache | Friendly names + paths |
| 6 | UserAssist | ROT13 launch counts |
| 7 | Jump Lists / Recent / LNK | User opened paths |
| 8 | Event Logs System/App/CodeIntegrity/PnP | Service + driver loads |
| 9 | USN journal | File create/modify |
| 10 | WER / Minidump | Process memory snapshots |
| 11 | pagefile / hiberfil | Paged secrets, pipe buffers `[inf]` |
| 12 | VSS shadows | Point-in-time full disk |
| 13 | Windows Search `Windows.edb` | Indexed log text |
| 14 | ActivitiesCache.db | Timeline |
| 15 | DriverStore FileRepository | INF history for any staged driver |
| 16 | setupapi*.log | PnP install audit |
| 17 | Defender Quarantine | Quarantined cheats or tools |

---

## 7. Third-party and adjacent traces

| Source | Path / signal |
|--------|----------------|
| Discord | `%APPDATA%\discord\`, Rich Presence logs |
| NVIDIA | `C:\ProgramData\NVIDIA\`, ShadowPlay `%USERPROFILE%\Videos\` |
| Xbox Game Bar | Captures under `%USERPROFILE%\Videos\Captures\` |
| Steam | If launched alongside — `steamapps`, loginusers.vdf |
| Browser | Epic account cookies, MFA, store checkout |

---

## 8. Server-side and account (non-local but correlated)

| Field | Where it lives |
|-------|----------------|
| EOS `PermanentBanned` / `ClientViolation` | Epic backend `[ext]` |
| HWID composite hash | Epic + EAC fusion `[inf]` |
| `DeviceIdCache` | Local file → uploaded |
| Linked consoles (Steam/Xbox/PSN) | Account graph `[ext]` |
| Purchase / IP / fraud graph | Backend `[ext]` |

No local file stores “you are banned”; refusal manifests as launcher errors, kicks, or matchmaking anomalies — [`07_ban_taxonomy.md`](07_ban_taxonomy.md).

---

## 9. Launcher refusal keys (pre-trace)

62+ `launcher_error.error_*` strings block start before match telemetry — kernel debug, forbidden driver, virtual machine, patched EAC binaries, etc. [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) §3.

---

## 10. Quick audit (read-only PowerShell)

Run on a research host to see **what is present now** (does not delete):

```powershell
$candidates = @(
  "$env:ProgramData\EasyAntiCheat_EOS",
  "$env:ProgramData\Epic",
  "$env:LOCALAPPDATA\FortniteGame",
  "$env:LOCALAPPDATA\EpicGamesLauncher",
  "$env:LOCALAPPDATA\EasyAntiCheat_EOS",
  "$env:APPDATA\Roaming\EasyAntiCheat",
  "${env:ProgramFiles(x86)}\EasyAntiCheat_EOS",
  "$env:ProgramFiles\Epic Games\Fortnite",
  'HKLM:\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS',
  'HKLM:\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS'
)
foreach ($c in $candidates) {
  if ($c -like 'HK*') {
    if (Test-Path $c) { Write-Host "OK  $c" } else { Write-Host "MISS $c" }
  } elseif (Test-Path -LiteralPath $c) {
    $n = (Get-ChildItem -LiteralPath $c -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object).Count
    Write-Host "OK  $c  ($n items)"
  } else {
    Write-Host "MISS $c"
  }
}
```

---

## 11. Document map

| Depth | File |
|-------|------|
| Cleaner inventory + community notes | [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) |
| Digest §7 trace list | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) |
| HWID live reads | [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) |
| Ban types | [`07_ban_taxonomy.md`](07_ban_taxonomy.md) |

---

*Deployment folder names under `prod-fn` and CDN module hashes change without a Fortnite content patch — re-list on each pin.*