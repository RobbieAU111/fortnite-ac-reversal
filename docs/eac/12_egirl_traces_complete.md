# EGIRL — complete trace / ban-adjacent surface (Fortnite EAC-EOS)

**your box, 2026-12-16** — reg sweep + binary carve + filesystem grep.  
**still no local “banned” flag** — but yeah, there are **way more** anchors than the short list.

---

## how to read this

| tier | meaning |
|------|---------|
| **A** | found **on your PC right now** |
| **B** | **in EAC binaries** (carved) — created on crash/init, not always present until event |
| **C** | **standard EOS/Epic/Fortnite** paths (may be empty on you but real on other installs) |
| **D** | **Windows DFIR** (not EAC-owned; still correlates “this PC played FN”) |
| **E** | **server-side ban** (authoritative; nothing to delete locally) |

---

## A — verified on Sammy’s machine

### A1. Registry — EAC EOS

**`HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS`**

| value | data |
|-------|------|
| `ProductsInstalled` | `prod-fn;` |
| `ErrRpt_LastInitInfo1` | `0xFFFFF80767600000` (last driver base) |
| `ErrRpt_LastInitInfo2` | `0x02D19000` (driver size) |
| `ErrRpt_LastInitProductId` | `prod-fn` |
| `ErrRpt_LastInitSandboxId` | `fn` |
| `ErrRpt_LastInitDeploymentId` | `62a9473a2dca46b29ccf17577fcf42d7` |
| `ErrRpt_LastInitBuildId` | `0x3801` (14337) |
| `ErrRpt_LastInitTime` | FILETIME QWORD |
| `ErrRpt_LastProductId` | `prod-fn` |
| `ErrRpt_LastUnloadDuration` | `0x4D0` ms |

**`HKLM\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS`** (+ duplicate **`ControlSet001`**)

| item | data |
|------|------|
| service | WOW64 usermode, `ImagePath` → `Program Files (x86)\EasyAntiCheat_EOS\EasyAntiCheat_EOS.exe` |
| `Attestation\QuoteKeyStatus` | `2` |
| `Attestation\QuoteKeyStatusCode` | `0` |
| `Security` | custom SCM DACL (Everyone START/STOP) |

**`HKLM\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOSSys`** (+ `ControlSet001`)

| item | data |
|------|------|
| kernel service at rest | **yes on your PC** |
| `ImagePath` | `\??\C:\Program Files (x86)\EasyAntiCheat_EOS\EasyAntiCheat_EOS.sys` |

### A2. Registry — Windows / Epic identity (EAC reads class)

| path | value | notes |
|------|-------|-------|
| `HKLM\SOFTWARE\Microsoft\Cryptography` | `MachineGuid` = `09e65f71-7fcb-4e7b-909e-239ec62be8a8` | classic HWID anchor |
| `HKCU\Software\Epic Games\Unreal Engine\Identifiers` | `MachineId` = `51D1CB954CC74F31B68DC0BA776C17F5` | UE/Epic machine id |
| `HKCU\Software\Epic Games\EpicGamesLauncher` | `AppDataPath` → `com.epicgames.eglv2` | launcher data root |
| `HKCU\Software\Epic Games\EOS` | `OverlayPath` | overlay install |
| `HKCU\Software\Epic Games\GPUAnalytics` | `LastReportedVersion` (long GPU fingerprint string) | hardware telemetry |
| `HKCU\Software\Epic Games\Fortnite` | `LastSeasonDriverCacheClear` | client state |

### A3. Filesystem — EAC

```
C:\Program Files (x86)\EasyAntiCheat_EOS\
  EasyAntiCheat_EOS.sys / .exe / .exe.bak

%AppData%\Roaming\EasyAntiCheat\
  service.log
  prod-fn\62a9473a2dca46b29ccf17577fcf42d7\
    easyanticheat_x64.eac + .metadata (sha1/etag)
    anticheatlauncher.log + 6× dated backups

C:\Users\Robbie\Epic Games\Fortnite\...\EasyAntiCheat\
  Settings.json, DefaultSettings.json, Certificates\, Setup.exe, localization

C:\Windows\System32\eac_usermode_1290567794090.dll   ← dropped 2026-12-16, 21432 B
  hooks: NtAllocate/Free/Protect/Query/Read/Write/FlushVirtualMemory, SetInformationVirtualMemory
```

### A4. Filesystem — Epic / Fortnite (ban *correlation*, not EAC)

```
%LocalAppData%\com.epicgames.eglv2\          logs, telemetry spool, account cache, EBWebView
  IndexedDB on api.epicgames.dev
  cache\prod\account\<account-id>\*.json
  machine_bucket in launcher telemetry (session fingerprint class)

%LocalAppData%\FortniteGame\Saved\             Logs, Config, Crashes, WebCache
%LocalAppData%\FortniteGame\Saved\Logs\FortniteLauncher.log   prod-fn / EAC install state

%LocalAppData%\Epic Games\Epic Online Services\Bootstrapper\Logs\
%LocalAppData%\Epic Games\Launcher\             EOSSDK, overlay
```

### A5. Kernel objects (carved from service — exist while session runs)

```
\Device\EasyAntiCheat_EOS          (\\.\EasyAntiCheat_EOS)
Global\EasyAntiCheat_EOSBin         (~96 MiB section; driver mapping)
Global\EasyAntiCheat_EOSEventDriver
Global\EasyAntiCheat_EOSEventGame
Global\EasyAntiCheat_EOSEventModule
\\.\pipe\EasyAntiCheat_EOS_<pid>     (message pipe, EACP frames)
```

### A6. Telemetry URLs (carved from service EXE)

- `api.epicgames.dev` … `AppID=EOSSDK.AntiCheatExt.Service`
- `datarouter.ol.epicgames.com` … `AppID=easyanticheat`
- `AntiCheat.*` event names (IntegrityViolation, DriverInitResult, SandboxInfo, Theia, …)

---

## B — in binaries, populated on events (not all on disk today)

### B1. Full `ErrRpt_*` set (25 names carved from `EasyAntiCheat_EOS.exe`)

**Present in registry now:** see A1.

**Defined in binary, appear on crash/exit (often empty until event):**

```
ErrRpt_GameState, ErrRpt_ServiceState
ErrRpt_GameCrashProductId, ErrRpt_GameCrashPID
ErrRpt_GameCrashCreateTime, ErrRpt_GameCrashExitTime, ErrRpt_GameCrashExitStatus
ErrRpt_GameCrashInfo01, ErrRpt_GameCrashInfo07 … ErrRpt_GameCrashInfo14
```

Flow: driver/service writes → telemetry POST → **may delete keys** after upload (still re-created next run).

### B2. Inferred `ErrRpt_GameCrashInfo02..06`

Not plain-string confirmed in PE; community/repo infers contiguous crash slot range — service emulator creates them.

### B3. TPM / attestation (beyond QuoteKeyStatus)

```
HKLM\SYSTEM\CurrentControlSet\Services\Tpm\PlatformQuoteKeys\EacQuoteKey
HKLM\SYSTEM\CurrentControlSet\Services\Tpm\PlatformQuoteKeys\AttestationKey
```

Persistent quote key material — **survives EAC uninstall**; TPM clear nukes BitLocker.

### B4. Named objects / temp (carved)

```
EasyAntiCheat_Setup.exe.tmp
EasyAntiCheat\Localization\
```

### B5. Live driver collection (VMP — no plaintext on disk)

SMBIOS, disk serial IOCTLs, permanent MAC, CPUID, PCIe/DMA — consumed at runtime → **telemetry**, not saved as “hwid.txt” locally.

---

## C — common paths (empty on you today, show up on other installs)

```
C:\ProgramData\EasyAntiCheat_EOS\           boot cookies, session metadata
C:\ProgramData\EasyAntiCheat\               legacy non-EOS
C:\ProgramData\Epic\EasyAntiCheat\Logs\
%LOCALAPPDATA%\EasyAntiCheat\
%LOCALAPPDATA%\EasyAntiCheat_EOS\
%LOCALAPPDATA%\EpicGamesLauncher\Saved\DeviceIdCache*
C:\Program Files (x86)\EasyAntiCheat\       legacy shared install
HKLM\SOFTWARE\EasyAntiCheat_EOS             (non-WOW64 mirror)
HKCU\Software\EasyAntiCheat
C:\Windows\SysWOW64\config\systemprofile\AppData\Roaming\EasyAntiCheat\service.log
```

---

## D — Windows forensic tail (34+ surfaces)

EAC doesn’t own these; Epic/subpoena/DFIR still use them:

| # | artifact |
|---|----------|
| 1 | Prefetch `*FORTNITE*`, `*EASYANTI*` |
| 2 | Amcache.hve (binary SHA1 history) |
| 3 | Shimcache `AppCompatCache` |
| 4 | BAM `Services\bam\UserSettings\<SID>` |
| 5 | SRUM `SRUDB.dat` (~60d Epic endpoint bytes) |
| 6 | Event logs System/Application/CodeIntegrity/PnP |
| 7 | USN `$UsnJrnl` |
| 8 | pagefile / hiberfil (pipe/HWID tokens in slack) |
| 9 | WER + `Minidump\` |
| 10 | Jump lists / Recent / UserAssist |
| 11 | MUICache |
| 12 | Shellbags |
| 13 | ActivitiesCache.db (Timeline) |
| 14 | Windows Search `Windows.edb` |
| 15 | DriverStore `FileRepository` (EAC INF history) |
| 16 | `setupapi.dev.log` / Panther / CBS |
| 17 | VSS shadows |
| 18 | Defender quarantine |
| 19 | `$MFT` slack / `$LogFile` |
| 20 | ReadyBoot |
| 21 | Credential Manager + DPAPI |
| 22 | Browser history (Epic login) |
| 23 | `Windows.old\` after upgrade |
| 24 | Discord / Shadowplay / OBS side logs |
| 25 | NVIDIA Container logs |

---

## E — account & ban (server)

| field | where it lives |
|-------|----------------|
| HWID ban verdict | Epic anti-cheat backend |
| account ban | Epic account service |
| EOS `PermanentBanned` / `TemporaryBanned` | enforced on auth/matchmaking |
| correlated IDs | EpicAccountId, EOS ProductUserId, deployment/sandbox, session JWTs |

**Local logs may show** `PartyKickPlayerCheating` / kick — **not** persistent ban storage.

---

## Epic account binding table (ties machine ↔ account)

| field | your example / source |
|-------|----------------------|
| Epic account id | `d9e4ba50fe5c4202abf1804e9c843dce` (eglv2 logs) |
| EOS launcher ClientId / Sandbox / Deployment | in launcher log boot line |
| EGL session id | per launcher run |
| `machine_bucket` | launcher telemetry (0.6996…) |
| DEVICE_PROFILE GPU | RTX 4070 10de:2504 in logs |
| Fortnite deployment | `62a9473a…` in Settings.json + ErrRpt |
| EOS_SESSION_GUID | per bootstrapper run (env var) |

---

## checklist counter (operator inventory)

**EAC-direct:** 10 registry values + 2 service keys + 4 ErrRpt attestation + ProductsInstalled + Roaming cache + sys drop + usermode stub + game certs + CDN metadata.

**Epic/Fortnite:** 6+ HKCU Epic keys + MachineGuid + UE MachineId + eglv2 tree + Fortnite Saved.

**Runtime-only:** 4 global events + 96MB section + pipe + IOCTL HWID read.

**Binary-defined but latent:** 15 more ErrRpt crash slots + TPM quote keys.

**DFIR:** 25+ OS artifacts.

**Ban itself:** 1 place — **server**.

---

## what changed vs first pass

1. **`EasyAntiCheat_EOSSys` registry key exists** on your machine (not transient here).  
2. **`eac_usermode_*.dll` in System32** — fresh drop, 8× Nt VM hooks.  
3. **Epic `MachineId` + `MachineGuid` + GPUAnalytics** — separate from ErrRpt but same correlation graph.  
4. **6 launcher log backups** — session history without HWID in plaintext.  
5. **`ControlSet001` mirrors** — same keys as CurrentControlSet.  
6. **25 ErrRpt names** in binary vs **9 populated** in registry today.  
7. **`com.epicgames.eglv2`** is your real launcher root (not legacy `EpicGamesLauncher\Saved`).

---

*paired with `FORTNITE_EAC_DETECTIONS_TRACES_FULL.md` for detection taxonomy.*