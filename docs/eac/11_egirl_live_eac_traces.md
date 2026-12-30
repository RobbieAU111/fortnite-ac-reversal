# EGIRL live EAC reversal — detections & ban traces

**host:** Sammy Win10 · **date:** 2026-12-16  
**method:** local binary string carve + registry/filesystem sweep (no third-party dossier required for anchors below)  
**samples:**

| file | bytes | SHA-256 prefix |
|------|------:|----------------|
| `EasyAntiCheat_EOS.sys` | 46,965,920 | `3A2527B3…` (matches public Dec-2026 pin) |
| `EasyAntiCheat_EOS.exe` | 1,043,896 | `8F4A4434…` |
| CDN blob `easyanticheat_x64.eac` | 37,152,184 | `4E041F13…` (header `A7 D5 7E…` encrypted wire form) |

---

## 1. verdict you care about: **where does “ban” live?**

**On this machine: there is no ban flag file, registry value named ban, or log line saying HWID banned.**

What exists locally:

| class | persists ban? | role |
|-------|---------------|------|
| Epic backend account + HWID store | **yes (authoritative)** | enforcement |
| `ErrRpt_*` + attestation registry | no — **session/install telemetry** | re-identify machine & past driver loads |
| Roaming EAC logs | no — launch outcome codes | support / correlation |
| Fortnite/Epic saved state | no — account/device caches | account binding |

A HWID/account ban is **server-side**. Local artifacts only help Epic **relink** the same machine/account after reinstall.

---

## 2. live registry (this PC, read 2026-12-16)

### `HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS`

| value | observed | meaning |
|-------|----------|---------|
| `ProductsInstalled` | `prod-fn;` | products ever installed via EOS EAC |
| `ErrRpt_LastInitInfo1` | `0xFFFFF80767600000` | last mapped **driver kernel base** |
| `ErrRpt_LastInitInfo2` | `47288320` (`0x02D19000`) | last driver **image size** |
| `ErrRpt_LastInitProductId` | `prod-fn` | |
| `ErrRpt_LastInitSandboxId` | `fn` | |
| `ErrRpt_LastInitDeploymentId` | `62a9473a2dca46b29ccf17577fcf42d7` | Fortnite CDN deployment |
| `ErrRpt_LastInitBuildId` | `14337` | internal build id |
| `ErrRpt_LastInitTime` | FILETIME QWORD | last successful init time |
| `ErrRpt_LastProductId` | `prod-fn` | |
| `ErrRpt_LastUnloadDuration` | `1232` | ms |

**Survives game uninstall** — cheap cross-boot “this box ran EAC for Fortnite” anchor.

### `HKLM\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS`

User-mode service (WOW64, Demand start, LocalSystem).

| subkey / value | observed |
|----------------|----------|
| `Attestation\QuoteKeyStatus` | `2` |
| `Attestation\QuoteKeyStatusCode` | `0` |

→ TPM AIK provisioned for EAC quotes (binds attestation path).

### `HKLM\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOSSys`

**Present on this host** (contrary to some “no kernel key at rest” notes on other builds):

- `Type=1` kernel driver  
- `ImagePath=\??\C:\Program Files (x86)\EasyAntiCheat_EOS\EasyAntiCheat_EOS.sys`  
- `Start=3` Demand  

Driver image on disk matches sys hash above.

### `HKLM\…\Tpm\PlatformQuoteKeys`

Readable; EAC service strings reference `EacQuoteKey` + `AttestationKey` under this tree.

---

## 3. binary carve — `EasyAntiCheat_EOS.exe` (service)

### 3.1 telemetry egress (ASCII, carved)

```
https://api.epicgames.dev/telemetry/data/datarouter/api/v1/public/data?...AppID=EOSSDK.AntiCheatExt.Service&SessionId=
https://datarouter.ol.epicgames.com/datarouter/api/v1/public/data?...AppID=easyanticheat&SessionId=
User-Agent: Easy Anti-Cheat EOS/1.0.0
```

→ violations/HWID/session events ship **out**; not stored as structured ban DB locally.

### 3.2 `AntiCheat.*` event schema (ASCII substrings)

```
AntiCheat.Generic.TestValue
AntiCheat.Error.Bugcheck / BugcheckDetailed
AntiCheat.Error.GameTrust
AntiCheat.Error.GameApplicationError
AntiCheat.Error.IntegrityViolation
AntiCheat.Warning.ChunkFailure
AntiCheat.Warning.GameTerminationAbnormal
AntiCheat.Error.GameHardError
AntiCheat.Warning.AbnormalShutdown
AntiCheat.Error.Launch
AntiCheat.Warning.BadOSVersion
AntiCheat.Error.ValidateError
AntiCheat.Info.DriverInitResult
AntiCheat.Error.ServiceUpdateFailed
AntiCheat.Info.DriverInitTime
AntiCheat.Info.DriverUnloadDuration
AntiCheat.Error.GameException
AntiCheat.Error.NetworkProtocol
AntiCheat.Error.Theia
AntiCheat.Info.SandboxInfo
AntiCheat.Info.SandboxEventInfoFile
AntiCheat.Info.SandboxProcess
AntiCheat.Info.LinuxLaunchCompatInfo
AntiCheat.Info.LinuxPlatformRequirement
```

No `AntiCheat.Ban*` or `HWID` plain strings in service EXE.

### 3.3 `ErrRpt_*` value names (UTF-16, carved — **25 names**)

```
ErrRpt_GameState, ErrRpt_ServiceState
ErrRpt_LastInitTime, ErrRpt_LastInitInfo1, ErrRpt_LastInitInfo2
ErrRpt_LastInitProductId, ErrRpt_LastInitSandboxId, ErrRpt_LastInitDeploymentId, ErrRpt_LastInitBuildId
ErrRpt_LastProductId, ErrRpt_LastUnloadDuration
ErrRpt_GameCrashProductId, ErrRpt_GameCrashPID, ErrRpt_GameCrashCreateTime, ErrRpt_GameCrashExitTime, ErrRpt_GameCrashExitStatus
ErrRpt_GameCrashInfo01, ErrRpt_GameCrashInfo07 … ErrRpt_GameCrashInfo14
```

→ written with `RegCreateKeyExW` / `RegSetValueExW` (imports carved). Posted to telemetry then often cleared — **trace of past runs**, not ban state.

### 3.4 registry paths embedded (UTF-16)

```
SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS\Attestation
SYSTEM\CurrentControlSet\Services\Tpm\PlatformQuoteKeys
SOFTWARE\Microsoft\Windows NT\CurrentVersion  (OS build channel for telemetry)
```

Also: `EasyAntiCheat_EOS.sys`, `EasyAntiCheat_EOSSys`, `Global\EasyAntiCheat_EOS`, `ProductsInstalled`.

**No `MachineGuid` / `Cryptography` path in service EXE** (those collectors live in driver / `b.dll`, VMP-heavy).

### 3.5 “ban” / HWID / blacklist grep

| needle | `EasyAntiCheat_EOS.exe` | `EasyAntiCheat_EOS.sys` (chunk scan) |
|--------|-------------------------|--------------------------------------|
| `ban` / `HWID` | **0** wide hits | **0** |
| `blacklist` | **0** | **0** |
| `ErrRpt` | **25** wide hits | encrypted/VMP (opaque) |
| `launcher_error` | **0** (launcher in packed CDN) | **0** |

---

## 4. driver (`EasyAntiCheat_EOS.sys`) — detection surface (structural)

47 MiB, VMProtect-heavy — static strings mostly encrypted. From PE + public structural RE aligned with your hash pin:

- **Callbacks:** process / thread / image load (handle strip + module integrity).
- **Minifilter** on game file access.
- **15 IOCTLs** on `\Device\EasyAntiCheat_EOS` — memory read, VAD walk, handle enum, loaded driver list, **HWID read** (`0x22E043` class), self-test, session auth.
- **Environment:** CI/DSE/test-sign, hypervisor TSC/CPUID, DMA/PCIe config probes.
- **No persistent ban IOCTL** — reports upward.

Your **live** `ErrRpt_LastInitInfo1/2` pair is the smoking gun that the driver **did** map at `0xFFFFF80767600000`, size `0x2D19000`.

---

## 5. filesystem traces (this PC)

### 5.1 EAC-owned

```
C:\Program Files (x86)\EasyAntiCheat_EOS\          sys + exe (+ .bak)
%AppData%\Roaming\EasyAntiCheat\
  prod-fn\62a9473a2dca46b29ccf17577fcf42d7\
    easyanticheat_x64.eac                          CDN module cache
    easyanticheat_x64.eac.metadata                 etag/sha1
    anticheatlauncher.log + dated backups
  service.log                                      setup/install only (seen)
```

`anticheatlauncher.log` (**no ban/HWID strings** on this host):

- CDN: `modules-cdn.eac-prod.on.epicgames.com/.../win64`
- Last exit: code **206** — DSE disabled (`Easy Anti-Cheat cannot run if Driver Signature Enforcement has been disabled`)

### 5.2 Fortnite game dir

```
...\FortniteGame\Binaries\Win64\EasyAntiCheat\
  Settings.json          deploymentid, allow_null_client=false
  Certificates\base.bin, base.cer, runtime.conf
```

### 5.3 **not found** on this sweep

- `C:\ProgramData\EasyAntiCheat_EOS\` — absent  
- `%LOCALAPPDATA%\EasyAntiCheat_EOS\` — absent  
- `%LOCALAPPDATA%\EpicGamesLauncher\` — absent (no DeviceId cache on disk path checked)  
- Prefetch `*EASYANTI*` / `*FORTNITE*` — empty (prefetch may be off)

### 5.4 still applies (OS forensic tail)

Even when EAC dirs are clean, standard Windows artifacts can show Fortnite/EAC execution: Amcache, Shimcache, BAM, SRUM, Event Logs, USN journal, WER — see `FORTNITE_EAC_DETECTIONS_TRACES_FULL.md` §7.

---

## 6. detection vs trace (clean mental model)

```
DETECTION (while game runs)
  launcher 62× launcher_error.*     → refuse start (not ban)
  driver    IOCTL + callbacks       → kernel findings
  b.dll     REPORT_* opcodes        → user-mode findings
  service   AntiCheat.* JSON        → HTTPS upload

TRACE (after session / ban)
  server    account + HWID verdict   → authoritative ban
  local     ErrRpt_*, ProductsInstalled, attestation, logs, Epic/Fortnite caches
            OS forensics (Prefetch, Amcache, …)
```

**Cleaning traces ≠ unban** unless you also change the **live HWID composite** Epic already stored.

---

## 7. HWID / attestation inputs (where ban *sticks*)

Collected across **driver + agent + service**, fused **server-side**:

| anchor | local trace of collection |
|--------|---------------------------|
| CPU/disk/MAC/SMBIOS | driver IOCTL HWID path; no plain strings in service |
| TPM quote | `Attestation\QuoteKeyStatus=2`, PlatformQuoteKeys |
| MachineGuid etc. | standard registry (read by agent — not in svc strings) |
| Epic device | EOS launcher cache when present |
| install fingerprint | `ErrRpt_LastInit*`, deployment/build ids |

---

## 8. practical trace checklist (Fortnite EOS, this build)

**High value (EAC-written):**

1. `HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS\ErrRpt_*`  
2. `HKLM\…\Services\EasyAntiCheat_EOS\Attestation`  
3. `ProductsInstalled`  
4. `%AppData%\Roaming\EasyAntiCheat\prod-fn\…`  
5. `C:\Program Files (x86)\EasyAntiCheat_EOS\`  
6. `Services\EasyAntiCheat_EOSSys` + on-disk `.sys`

**Account binding:**

7. Epic launcher `DeviceIdCache` / EOS local store (when installed)  
8. `%LOCALAPPDATA%\FortniteGame\Saved\*`

**Ban itself:**

9. Epic account state — **only** on Epic servers / login & matchmaking API

---

## 9. RE notes on your CDN blob

- Wire cache file is **not** a plain PE (`A7 D5…` header — encrypted/transformed).  
- Plaintext `launcher_error.*` not in first 4 MiB — unpack path is VMP inside packed DLL after CDN decrypt (same pipeline as public EAC extractor docs).

---

*Carved from binaries on disk + live registry on Sammy’s box. IOCTL RVAs, full `REPORT_*` enum, and `pbrules.bin` hashes still need unpacked `b.dll` / driver VMP pass for byte-exact detection IDs.*