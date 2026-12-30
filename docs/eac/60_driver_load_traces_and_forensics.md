# Driver load — traces, artifacts & DFIR

**Scope:** Everything left on disk, in registry, and in logs when **`EasyAntiCheat_EOS.sys`** is staged, loaded, runs, and unloads on Fortnite EAC-EOS (transient kernel model).

**Load mechanics:** [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md) (L1/L2/A1–A5) · [`01_driver_load_and_init.md`](01_driver_load_and_init.md) · **Timeline:** [`59_driver_session_lifecycle.md`](59_driver_session_lifecycle.md) · **ErrRpt:** [`48_errrpt_registry_reference.md`](48_errrpt_registry_reference.md) · **Cleaner:** [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md)

Evidence: persistent SCM/reg claims **`[observed]`** cycle 3 in [`09`](09_cleaner_ban_traces.md); section map magic **`[byte]`** in [`01`](01_driver_load_and_init.md).

---

## 1. Mental model (current Fortnite EOS)

```text
On disk (rest)          During session                 After exit
─────────────────       ─────────────────────          ──────────
Program Files (x86)\    .sys copied / mapped           Kernel driver unloaded
  EasyAntiCheat_EOS\      DriverEntry + callbacks        No SCM kernel service key
prod-fn CDN blobs         \Device\EasyAntiCheat_EOS      ErrRpt_LastInit* UPDATED
User SCM service          Minifilter active              Prefetch / Amcache / EVTX remain
  EasyAntiCheat_EOS.exe   IOCTL from service only
```

**Not at rest:** persistent `Services\EasyAntiCheat_EOSSys` / kernel `ImagePath` in registry `[observed]` — older guides are wrong [`09`](09_cleaner_ban_traces.md).

**Still at rest:** user-mode **`Services\EasyAntiCheat_EOS`**, WOW6432Node **`ErrRpt_*`**, **`ProductsInstalled`**, forensic sinks (Prefetch, Shimcache, Code Integrity log).

---

## 2. Pre-load file traces (before `DriverEntry`)

| Artifact | Path / pattern | When written | Pin for research |
|----------|----------------|--------------|------------------|
| System install tree | `C:\Program Files (x86)\EasyAntiCheat_EOS\` | Installer / first launch | SHA256 service + DLL |
| CDN deployment | `%AppData%\Roaming\EasyAntiCheat\prod-fn\<deployment-id>\` | Launcher fetch | `pbrules.bin`, packed modules `[byte]` |
| Per-user cache | `%LOCALAPPDATA%\EasyAntiCheat_EOS\` | Session | Logs, temp extracts |
| ProgramData | `C:\ProgramData\EasyAntiCheat_EOS\` | Install | Config / logs class |
| Game EAC settings | `...\FortniteGame\Binaries\Win64\EasyAntiCheat\Settings.json` | Install | 352-byte fingerprint `[byte]` [`29`](29_fortnite_epic_eac_trace_catalog.md) §11 |
| Driver on disk (copy) | `%SystemRoot%\System32\drivers\EasyAntiCheat_EOS.sys` | Extract before/during load | **May exist between sessions** — hash vs CDN |
| Staging buffer | Section `Global\EasyAntiCheat_EOSBin` | Service maps ~64 KiB | Magic XOR at `0x1C` → `0x9B9BDCD5` `[byte]` [`01`](01_driver_load_and_init.md) |

**RE note:** Corpus also describes **CreateServiceW** `SERVICE_KERNEL_DRIVER` + `ImagePath` `\SystemRoot\System32\drivers\EasyAntiCheat_EOS.sys` during bring-up [`01`](01_driver_load_and_init.md) — on live Fortnite pins the **kernel service key does not persist at rest**; treat install path as **session-scoped or demand** behavior, re-verify per build.

---

## 3. Load sequence & who touches what

| Step | Actor | Trace produced |
|------|-------|----------------|
| 1 | Epic / Fortnite launcher | Prefetch `*EAC_EOS*`, launcher logs, `prod-fn` write |
| 2 | SCM start | `EasyAntiCheat_EOS.exe` → Prefetch, System **7036** service running `[ext]` |
| 3 | Service | Pipe create, `ErrRpt_ServiceState`, `service.log` (systemprofile) |
| 4 | Section map | Named section handle (Procmon: `CreateFileMapping` / `MapViewOfFile`) |
| 5 | `NtLoadDriver` / load | **Code Integrity** operational events, optional `.sys` on disk |
| 6 | `DriverEntry` | Device `\Device\EasyAntiCheat_EOS`, symlink, minifilter registration |
| 7 | `SESSION_AUTH` class IOCTL | `0x22E04B` — backlog R01 [`41`](41_reversal_research_backlog.md) |
| 8 | Success path | **`ErrRpt_LastInitInfo1/2`**, `LastInitTime`, deployment/sandbox ids |
| 9 | Unload | `ErrRpt_LastUnloadDuration`; driver absent from `driverquery` |

IOCTL correlation: [`42`](42_ioctl_to_agent_correlation.md).

---

## 4. Registry (driver-related)

### 4.1 Persistent (survives game uninstall) `[byte/observed]`

Hive: **`HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS\`**

| Value | Driver-load relevance |
|-------|------------------------|
| `ErrRpt_LastInitInfo1` | QWORD — **kernel VA** of last mapped image |
| `ErrRpt_LastInitInfo2` | DWORD — image size (e.g. `0x02C57000`) |
| `ErrRpt_LastInitTime` | Wall time of last successful init |
| `ErrRpt_LastInitDeploymentId` | CDN deployment id for that load |
| `ErrRpt_LastInitSandboxId` | Product sandbox id |
| `ErrRpt_LastUnloadDuration` | Last teardown cost |
| `ProductsInstalled` | Titles using EAC on this machine |

Full catalog: [`48`](48_errrpt_registry_reference.md).

### 4.2 User-mode SCM (persistent) `[observed]`

```
HKLM\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS
```

WIN32 own process, demand start, LocalSystem — **not** the kernel `.sys` service.

### 4.3 Absent at rest (do not hunt in vain)

- `Services\EasyAntiCheat_EOSSys` / legacy `EasyAntiCheat` **kernel** service key  
- Persistent PnP enum solely for EAC anti-cheat driver  

---

## 5. Filesystem & execution artifacts

| Surface | What proves driver **load attempt** or **session** |
|---------|-----------------------------------------------------|
| **Prefetch** | `EASYANTICHEAT_EOS.EXE-*.pf`, `FORTNITECLIENT-*_EAC_EOS*.pf` |
| **Amcache** | SHA1 of `EasyAntiCheat_EOS.sys` / service EXE if executed |
| **Shimcache** | Path + mtime last run [`09`](09_cleaner_ban_traces.md) |
| **BAM** | Last execution times per SID |
| **USN journal** | Create/write `System32\drivers\EasyAntiCheat_EOS.sys` |
| **DriverStore** | `C:\Windows\System32\DriverStore\FileRepository\` — INF if ever staged [`09`](09_cleaner_ban_traces.md) |
| **Dump** | `C:\Windows\MEMORY.DMP` / minidump if bugcheck during driver code |

---

## 6. Event logs (Windows) `[ext/inf]`

Standard channels — filter provider/message for **EasyAntiCheat**, **EasyAntiCheat_EOS**, or image name **`EasyAntiCheat_EOS.sys`**.

| Log | Typical content |
|-----|------------------|
| `System.evtx` | Service start/stop **7036**; kernel/driver load notices |
| `Microsoft-Windows-CodeIntegrity/Operational.evtx` | Driver load **success/failure**, signing issues |
| `Microsoft-Windows-Kernel-PnP/Operational.evtx` | Device start if PnP path involved |
| `Application.evtx` | EAC/game crash buckets |

**Failure load** (unsigned driver, CI policy): surfaces as launcher `error_unsigned_driver`, `error_forbidden_driver`, or `error_kernel_dse` [`54`](54_launcher_game_error_compendium.md) — correlate EVTX timestamp.

**Security.evtx** (if auditing enabled): service install **4697**, object access — optional.

---

## 7. Live session indicators (driver **currently** loaded)

Run only while Fortnite/EAC session active:

| Command | Expected if loaded |
|---------|-------------------|
| `driverquery /v /fo list` | Row **EasyAntiCheat_EOS** |
| `fltmc instances` | Minifilter instance for EAC altitude (name pin-specific) |
| `!object \Device\EasyAntiCheat_EOS` (kernel dbg) | Device object |
| Procmon | `EasyAntiCheat_EOS.exe` → `DeviceIoControl` to device |

After clean exit: driver row **gone**; **ErrRpt** still shows **last** load.

---

## 8. Logs mentioning load (not kernel EVTX)

| File | Signal |
|------|--------|
| `anticheatlauncher.log` | Code **301** success loaded in-game `[byte]` [`29`](29_fortnite_epic_eac_trace_catalog.md) §12 |
| `C:\ProgramData\Epic\EasyAntiCheat\Logs\` | Session lines |
| `...\systemprofile\...\EasyAntiCheat\service.log` | Service-side |
| Fortnite `Saved\Logs\FortniteLog*.log` | UE + AC init ordering |

Blacklist code **206** class in launcher log = module deny (not necessarily driver).

---

## 9. What EAC reads on **next** launch (driver history)

Cheap cross-boot reads [`13`](13_fortnite_eac_detections_digest.md) §7.4:

- `ErrRpt_LastInitInfo1/2` — proof a driver **did** map recently  
- Shimcache paths for `.sys` / launcher  
- `ProductsInstalled` — multi-title graph  
- Forensic enumeration from **service** principal (Shimcache, etc.)  

Cleaning **logs only** without understanding ErrRpt does not reset backend HWID [`36`](36_reports_bans_and_enforcement.md) §8.

---

## 10. Load failure vs cheat driver confusion

| Symptom | Likely trace |
|---------|----------------|
| EAC driver failed CI | Code Integrity log + no `LastInitInfo1` update |
| **Foreign** BYOVD loaded | `error_forbidden_driver`, driver list IOCTL path, **no** EAC `LastInit` pairing |
| Mapper ghost driver | Launcher prose “file missing” [`54`](54_launcher_game_error_compendium.md) §1 |
| EAC driver OK | `LastInitInfo*` set + `301` launcher |

---

## 11. DFIR collection order (incident / lab)

1. **Volatile (if game still running):** `driverquery`, `fltmc`, list handles to `\Device\EasyAntiCheat_EOS`.  
2. **Registry export:** `HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS` (redact if publishing).  
3. **Files:** copy `System32\drivers\EasyAntiCheat_EOS.sys` if present; `prod-fn` folder hash.  
4. **Logs:** export CodeIntegrity + System (24h window around session).  
5. **Forensics:** Prefetch, Amcache, Shimcache, SRUM [`09`](09_cleaner_ban_traces.md).  
6. **Pin:** SHA256 all PEs + note `LastInitDeploymentId`.

---

## 12. Reversal / dynamic observation

| Tool | Filter / break |
|------|----------------|
| Procmon | Path contains `EasyAntiCheat_EOS.sys`; `Load Image` for driver |
| Procmon | `CreateService`, `StartService` on SCM |
| WinDbg | `bu EasyAntiCheat_EOS!DriverEntry` (RVA from pin) |
| WinDbg | `bp nt!NtLoadDriver` + stack to service |

Map **first IOCTL** after load: [`42`](42_ioctl_to_agent_correlation.md).

---

## 13. Audit script

Read-only collector (extends [`29`](29_fortnite_epic_eac_trace_catalog.md) §25):

```powershell
.\tools\Audit-DriverLoadTraces.ps1
```

See [`tools/README.md`](../../tools/README.md).

---

## 14. Cross-links

| Topic | Doc |
|-------|-----|
| IOCTL after load | [`03`](03_ioctl_surface.md) · [`06`](06_ioctl_handlers_full_walk.md) |
| Minifilter | [`37`](37_ring0_callbacks_minifilter.md) |
| Trace master | [`29`](29_fortnite_epic_eac_trace_catalog.md) §10, §19 |
| Playbook acquire | [`34`](34_eac_reversal_master_playbook.md) §2 |

---

*Re-verify SCM kernel-service claims on each Windows + Fortnite pin — layout changed from legacy `EasyAntiCheat.sys` era.*