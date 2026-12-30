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

These block **before** in-match telemetry. They are **not** the same as a backend ban, but they prove EAC examined the host and often leave **log lines** anyway.

### 9.1 `launcher_error.*` (packed launcher strings, Dec 2026 pin) `[byte]`

```
error_already_running              error_patched
error_another_launcher             error_patched_boot_loader
error_bad_exe_format               error_process_crash
error_bitset_64                    error_safe_mode
error_case_sensitive_game_path     error_service_update_timeout
error_certificate_validation       error_set_environment_variables
error_configuration_validation     error_start
error_debugger                     error_uncpath_forbidden
error_deleted_driver               error_unknown_game
error_disk_space                   error_unknown_process
error_dotlocal                     error_unrecognized_blacklisted_driver
error_driver_handle                error_unsigned_driver
error_driver_verifier_enabled      error_unsupported_arm64
error_dtrace_enabled               error_win10_22h2_required
error_failed_path_query            success_loaded
error_failed_to_execute
error_forbidden_driver
error_forbidden_tool
error_game_running
error_game_security_violation
error_generic / error_generic_ex
error_incompatible_driver_version
error_incompatible_service
error_instance_count_limit
error_kernel_debug
error_kernel_dse
error_kernel_modified
error_memory / error_memory_ex
```

### 9.2 `setup_error.*`

```
error_encrypted    — EFS-encrypted install folder
error_not_installed
error_rights       — elevation required
error_service_ex
```

### 9.3 `game_error.*`

```
error_missing_secure_core_feature
error_tool_forbidden
error_virtual
```

### 9.4 In-game / integrity `game_error` family (agent) `[byte/inf]`

From digest — local kick strings, not exhaustive:

`corrupted_memory` · `module_forbidden` · `tool_forbidden` · `violation` · `virtual` · `file_version` · `certificate_revoked` · `system_configuration` · `system_version` · `executable_not_hashed`

### 9.5 User-visible driver prose (launcher)

```
"The driver {0} is loaded but its file is missing..."
"The driver {0} is loaded without valid signature..."
```

Maps to **manual-map / kdmapper-class** drivers still resident in kernel memory.

See [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 1.6 for trigger notes (`error_dotlocal`, `error_dtrace_enabled`, etc.).

---

## 10. Session launch timeline — what gets touched when

Use this for **temporal** DFIR (“what existed only while the game was running”).

| Phase | Process | Artifacts created or updated |
|-------|---------|------------------------------|
| 1 | `EpicGamesLauncher.exe` | Launcher logs, download cache, may start EAC service |
| 2 | `FortniteClient-Win64-Shipping_EAC_EOS.exe` | Prefetch, launcher_error checks, CDN module fetch |
| 3 | `EasyAntiCheat_EOS.exe` (service) | Pipe server, shared section, `ErrRpt_*` on init/crash paths |
| 4 | `NtLoadDriver` → `EasyAntiCheat_EOS.sys` | **Transient** kernel load; `ErrRpt_LastInitInfo1/2` updated `[byte]` |
| 5 | Game + `EasyAntiCheat_EOS.dll` agent | EACP traffic, `REPORT_*`, local logs, input stats |
| 6 | Exit / crash | `ErrRpt_GameCrash*`, WER queue, minidump under `Saved\Crashes` |

**At rest after exit:** kernel driver **gone** from SCM; **ErrRpt** + Shimcache + Prefetch + Amcache **remain**.

---

## 11. `Settings.json` (per-install EAC config)

Path:

```
<Fortnite>\FortniteGame\Binaries\Win64\EasyAntiCheat\Settings.json
```

Corpus pin: **352 bytes**, **10 flat string-typed keys** (4 boolean-as-string) `[byte]` in [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md). Treat as **install fingerprint** — survives some repairs; re-validate key names on each binary pin.

---

## 12. Log formats and filenames

### 12.1 `anticheatlauncher.log` grammar `[byte]`

```
[HH:MM:SS:mmm] [Platform] [Component] [Level] <message>
```

Documented as **HWID/PII-free** on reference host (no MachineGuid, disk serial, MAC, EpicAccountId in that file) `[byte]`.

Known codes cited in corpus: success **301** (`Easy Anti-Cheat successfully loaded in-game`); blacklist examples **206** with opaque tokens / `WinPmem`-class strings.

### 12.2 Epic EAC program logs

```
C:\ProgramData\Epic\EasyAntiCheat\Logs\
```

Session/component structured lines; correlate with launcher `Data\Logs\`.

### 12.3 Fortnite client logs

```
%LOCALAPPDATA%\FortniteGame\Saved\Logs\FortniteLog*.log
```

UE logging — build version, session, errors; Epic can correlate with backend `SessionId` / `BuildId` `[ext]`.

### 12.4 Service account log

```
C:\Windows\SysWOW64\config\systemprofile\AppData\Roaming\EasyAntiCheat\service.log
```

Written from **service context** (different principal than your user logs).

---

## 13. `prod-fn` CDN deployment cache (Roaming)

```
%APPDATA%\Roaming\EasyAntiCheat\prod-fn\<deployment-id>\
```

Holds **CDN-pinned** EAC modules (`easyanticheat_x64.eac`, packed agent, `pbrules.bin` drops) `[byte]` digest §7. **`deployment-id`** and blob hashes change when Epic ships anti-cheat updates **without** a Fortnite content patch.

Research row should record:

- deployment folder name  
- file names + SHA256 per pin  
- last-write time (USN / `$MFT` if disputing tampering)

---

## 14. `pbrules.bin` — live rules artifact

Shipped inside packed module; decrypted with AES-GCM + RSA + Zstd (`0x28B52FFD` magic) `[byte]`.

| Section type | Enforces against |
|--------------|------------------|
| `0x01` / `0x02` | Process name / path |
| `0x03` / `0x04` | Module SHA256 / PE signature |
| `0x20` / `0x21` | Window class / title |
| `0x30`–`0x32` | Driver pattern / name / signer |
| `0x40` / `0x50` | Strings / byte patterns (ImGui, mappers) |
| `0x60` | Signer whitelist |
| `0x70` / `0x71` | SMBIOS/BIOS |
| `0x80` | Aimbot HID drivers |

On-disk copy under `prod-fn` is a **trace** that this machine received rule set revision *N*.

---

## 15. Agent ↔ service protocol (trace in memory & dumps)

| Element | Detail |
|---------|--------|
| Pipe | `\\.\pipe\EACP` (verify exact name on pin) |
| Section | `Global\EasyAntiCheat_EOSBin` (~64 KiB) |
| Framing | AES-GCM + RSA session signing `[byte]` |
| Agent → service | `HEARTBEAT`, `REPORT_FLAG`, `REPORT_MODULE_LIST`, `REPORT_VAD`, `REPORT_DRIVERS`, `REPORT_CALLBACKS`, `REPORT_SCREENSHOT`, `REPORT_INPUT_STATS`, `REPORT_ENV_DRIFT`, `PIPE_LOG`, `BAIL` |
| Service → agent | `RULES_UPDATE`, `REQUEST_SCAN`, `REQUEST_SCREENSHOT`, `KICK`, `HARD_KILL`, `REMOTE_MODULE_LOAD` |

Paged to **pagefile/hiberfil** `[inf]`; recoverable in WER/minidumps of service or game.

---

## 16. `env_worker` drift — what “clean logs” does not reset

Every **~30s** the agent compares live machine state to prior sessions `[byte]`:

| Signal class | Examples |
|--------------|----------|
| SMBIOS / firmware | UUID, board serial drift vs. last telemetry |
| Network | Permanent MAC, ARP history |
| Disk | Volume serial, SMART-class ids |
| Registry | `MachineGuid`, install markers |
| GPU / display | DXGI LUID, EDID cache |

**Deleting logs** does not rewind live collectors — next launch still sees current HW unless spoofed ([`23_spoofer_layers_fortnite_eac.md`](23_spoofer_layers_fortnite_eac.md)).

---

## 17. Fortnite `Saved\` — high-value user files

| Path | Typical contents |
|------|------------------|
| `Config\WindowsClient\GameUserSettings.ini` | Resolution, DXGI fullscreen mode, HUD |
| `Config\WindowsClient\Input.ini` | Binds |
| `Config\WindowsClient\Game.ini` | Engine toggles |
| `Cloud\` | Cloud-save blobs tied to account |
| `Crashes\` | `*.dmp`, `*.runtime-xml` with module list |
| `Demos\` | Replay headers (build version) |
| `PersistentDownloadDir\` | Manifests, staged patches |
| `Logs\` | Session timeline |
| `LMS\` | Learning manager caches |
| `webcache\` | Embedded browser storage |

`Intermediate\` (outside `Saved\`) — **DDC shaders**, derived data; can reveal GPU + build pairing.

---

## 18. Epic launcher — additional paths

```
%LOCALAPPDATA%\EpicGamesLauncher\Saved\webcache_*\Default\Cookies
%LOCALAPPDATA%\EpicGamesLauncher\Saved\webcache_*\Default\Local Storage\
%LOCALAPPDATA%\EpicGamesLauncher\Saved\Config\Windows\GameUserSettings.ini
C:\ProgramData\Epic\EpicGamesLauncher\Data\Manifests\
C:\Program Files (x86)\Epic Games\Launcher\Portal\Logs\
C:\Program Files (x86)\Epic Games\Launcher\Portal\Config\
```

`DeviceIdCache` — binary cache Epic uses for **device identity** on auth `[ext]`; treat as sensitive in appeals.

---

## 19. Kernel / driver forensic residues

Even without persistent `Services\EasyAntiCheat_EOSSys`:

| Surface | Why it matters |
|---------|----------------|
| Code Integrity log | Transient driver load events |
| `ErrRpt_LastInitInfo1` | Last known **kernel VA** of mapped driver image |
| Pool / crash dumps | Driver code fragment if bugchecked during session |
| DriverStore | If an INF ever staged EAC-related packages |

**Full driver load trace guide:** [`60_driver_load_traces_and_forensics.md`](60_driver_load_traces_and_forensics.md) · script [`../../tools/Audit-DriverLoadTraces.ps1`](../../tools/Audit-DriverLoadTraces.ps1).

---

## 20. Telemetry field glossary (client half) `[byte]`

Common JSON-ish keys in AntiCheat / DataRouter payloads:

`entId` · `SessionId` · `BuildId` · `OSName` · `OSVer` · EOS sandbox/deployment GUIDs · product user ids `[ext]`

Endpoints (representative):

```
https://api.epicgames.dev/telemetry/data/datarouter/api/v1/public/data?AppID=EOSSDK.AntiCheatExt.Service&...
https://datarouter.ol.epicgames.com/...AppID=easyanticheat...
```

Backend joins sessions → accounts → HWID hashes → ban list **[inf]** [`13`](13_fortnite_eac_detections_digest.md) §8.

---

## 21. Correlation matrix (who reads what)

| Artifact | Launcher | Service | Agent | Driver | Epic backend |
|----------|:--------:|:-------:|:-----:|:------:|:------------:|
| Prefetch / Amcache | — | — | — | — | — (DFIR only) |
| `ErrRpt_*` | read | write |间接 | write | inf |
| `prod-fn` blobs | write | read | read | — | version pin |
| `MachineGuid` | read | read | read | read | yes |
| Shimcache | read | read | read | — | inf |
| Fortnite `Saved\Logs` | — | — | — | — | yes |
| TPM quote status | read | attest | — | — | yes |
| SRUM network | — | — | — | — | inf |

---

## 22. Alternate install roots

Epic allows non-default library paths. Also hunt:

```
D:\Epic Games\Fortnite\
E:\Games\Fortnite\
\\server\share\Fortnite\          — blocked by error_uncpath_forbidden when used for game binaries
```

Shimcache / MUICache store **actual paths executed**, not only default `C:\Program Files\Epic Games\`.

---

## 23. Uninstall vs. ban — what uninstall removes

| Removed by Epic uninstall | Typically **not** removed |
|---------------------------|---------------------------|
| Game binaries under Epic library | `ErrRpt_*` registry |
| Some `FortniteGame\Saved` if user opts out | Shimcache / Prefetch / Amcache |
| EAC user-mode service registration (varies) | `prod-fn` Roaming cache (often) |
| | TPM `EacQuoteKey` platform slot |
| | BAM / UserAssist history |
| | Account/HWID ban server-side |

[`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) Part 7.

---

## 24. Extended DFIR artifact notes

| Artifact | Extra Fortnite tie-in |
|----------|----------------------|
| **Compatibility Assistant** | `CompatFlags` registry for failed launches |
| **WER** `ReportArchive` | Archived crash metadata with exe path |
| **CustomDestinations** | Jump list to `.exe` under Fortnite folder |
| **IconCache** | Thumbnail of `FortniteClient` icon in folder view |
| **PCIe / USB logs** | DMA-card or cheat dongle insert during session |
| **Defender** `DetectionHistory` | If cheat quarantined mid-session |
| **WER kernel** `LiveKernelReports` | Bugchecks involving `EasyAntiCheat_EOS.sys` |

Full narrative: [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) Parts 2–3.

---

## 25. Quick audit (read-only PowerShell)

**Driver-focused audit:** [`60_driver_load_traces_and_forensics.md`](60_driver_load_traces_and_forensics.md) · `.\tools\Audit-DriverLoadTraces.ps1`

General presence check (does not delete):

```powershell
$candidates = @(
  "$env:ProgramData\EasyAntiCheat_EOS",
  "$env:ProgramData\Epic\EasyAntiCheat\Logs",
  "$env:ProgramData\Epic\EpicGamesLauncher\Data\Logs",
  "$env:LOCALAPPDATA\FortniteGame\Saved\Logs",
  "$env:LOCALAPPDATA\FortniteGame\Saved\Crashes",
  "$env:LOCALAPPDATA\FortniteGame\Saved\Config",
  "$env:LOCALAPPDATA\EpicGamesLauncher\Saved\Logs",
  "$env:LOCALAPPDATA\EasyAntiCheat_EOS",
  "$env:APPDATA\Roaming\EasyAntiCheat\prod-fn",
  "${env:ProgramFiles(x86)}\EasyAntiCheat_EOS",
  "$env:ProgramFiles\Epic Games\Fortnite\FortniteGame\Binaries\Win64\EasyAntiCheat\Settings.json",
  'HKLM:\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS',
  'HKLM:\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS'
)
foreach ($c in $candidates) {
  if ($c -like 'HK*') {
    if (Test-Path $c) { Write-Host "OK  $c" } else { Write-Host "MISS $c" }
  } elseif (Test-Path -LiteralPath $c) {
    if ((Get-Item -LiteralPath $c).PSIsContainer) {
      $n = (Get-ChildItem -LiteralPath $c -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object).Count
      Write-Host "OK  $c  ($n items)"
    } else {
      $h = (Get-FileHash -LiteralPath $c -Algorithm SHA256).Hash
      Write-Host "OK  $c  SHA256=$h"
    }
  } else {
    Write-Host "MISS $c"
  }
}
Get-ChildItem "$env:WINDIR\Prefetch\*FORTNITE*","$env:WINDIR\Prefetch\*EASYANTICHEAT*","$env:WINDIR\Prefetch\*EPICGAMES*" -ErrorAction SilentlyContinue |
  Select-Object Name, LastWriteTime
```

---

## 26. Document map

| Depth | File |
|-------|------|
| Cleaner inventory + community notes | [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) |
| Digest §7 trace list | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) |
| HWID live reads | [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) |
| Ban types | [`07_ban_taxonomy.md`](07_ban_taxonomy.md) |

---

*Deployment folder names under `prod-fn` and CDN module hashes change without a Fortnite content patch — re-list on each pin.*