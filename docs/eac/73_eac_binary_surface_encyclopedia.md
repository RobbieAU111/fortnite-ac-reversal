# EAC binary surface encyclopedia

**Per-PE map** of what to reverse, which strings to harvest, which corpus docs own which claims, and which **backlog** rows close on a pin. Complements [`16_eac_architecture_notes.md`](16_eac_architecture_notes.md) and digest [`13`](13_fortnite_eac_detections_digest.md).

**Hub:** [`63_help_hub_everything.md`](63_help_hub_everything.md) · **Playbook:** [`34`](34_eac_reversal_master_playbook.md) · **Evidence:** [`68`](68_evidence_and_notes_standards.md)

---

## 0. Pin roster (manifest fields)

| Artifact | Typical path | manifest key |
|----------|--------------|--------------|
| Driver | `%SystemRoot%\System32\drivers\EasyAntiCheat_EOS.sys` | `easyanticheat_sys_sha256` |
| Service | `Program Files (x86)\EasyAntiCheat_EOS\EasyAntiCheat_EOS.exe` | `easyanticheat_exe_sha256` |
| Agent | same folder `EasyAntiCheat_EOS.dll` | `easyanticheat_dll_sha256` |
| Launcher wrapper | Fortnite `*EAC_EOS*` / Epic bundle | `launcher_eac_eos_sha256` |
| Rules | `%AppData%\Roaming\EasyAntiCheat\prod-fn\<deployment>\` | `pbrules_sha256`, `prod_fn_deployment_id` |
| Game | `Fortnite\...\FortniteClient-Win64-Shipping.exe` | `fortnite_shipping_sha256` |
| IL2CPP | `...\FortniteGame\Binaries\Win64\GameAssembly.dll` | `gameassembly_sha256` |

Template: [`notes/pins/manifest.template.txt`](../../notes/pins/manifest.template.txt).

---

## 1. `EasyAntiCheat_EOS.sys` (kernel)

### Role

Transient session driver — callbacks, minifilter, **15** IOCTLs `0x22E007`–`0x22E06B`, fmix API resolve, environment init including **HV CPUID** [`01`](01_driver_load_and_init.md).

### Surfaces

| Surface | Doc | Backlog |
|---------|-----|---------|
| Load / unload / device | [`01`](01_driver_load_and_init.md), [`59`](59_driver_session_lifecycle.md) | — |
| IOCTL bank + SESSION_AUTH | [`03`](03_ioctl_surface.md), [`06`](06_ioctl_handlers_full_walk.md) | R01, R04 |
| VMProtect dispatch | [`45`](45_vmprotect_ioctl_recovery_notes.md) | — |
| Ob/minifilter/image/registry | [`37`](37_ring0_callbacks_minifilter.md) | R02, R12 |
| fmix dispatch / rules | [`38`](38_fmix_dispatch_and_pbrules.md) | R06, R13 |
| Module integrity / driver list | [`04`](04_kernel_module_integrity.md), [`10`](10_cheat_architectures.md) P1 | — |
| Physical / DMA reasoning | [`02`](02_physical_memory_paths.md) | R22 |
| HV/VM (CPUID, vmcall) | [`71`](71_hypervisor_master_compendium.md) §11, [`72`](72_eac_hv_vm_detection_reversal.md) | R15–R16 |
| Integrity IOCTL self-check | digest §2.1 | — |

### RE anchors `[byte/inf]`

- **One** PE import: `FltRegisterFilter`  
- fmix constant `0xFF51AFD7ED558CCD` (~1176 sites — **verify on pin**)  
- `\Device\EasyAntiCheat_EOS`, symlink `\DosDevices\EasyAntiCheat_EOS`  
- Section map from driver: `Global\EasyAntiCheat_EOSBin` magic XOR [`01`](01_driver_load_and_init.md)

### String / pattern grep

`REPORT`, `driver`, `virtual`, `hypervisor`, `cpuid`, `vmcall`, `SESSION`, `0x22E`, minifilter paths, `ErrRpt` writers (if any in `.sys`).

### Tools

`Count-FmixSites.ps1`, `Export-UnicodeStrings.ps1`, Procmon **IRP_MJ_DEVICE_CONTROL** from `EasyAntiCheat_EOS.exe` only [`03`](03_ioctl_surface.md).

---

## 2. `EasyAntiCheat_EOS.exe` (service)

### Role

**Only** authorized user-mode IOCTL client; pipe server; TPM / NCrypt; telemetry POST; SCM driver install [`35`](35_service_agent_ipc_and_telemetry.md).

### Surfaces

| Surface | Doc | Backlog |
|---------|-----|---------|
| Static layout / imports | [`44`](44_service_static_reversal.md) | — |
| Pipe + shared section + events | [`35`](35_service_agent_ipc_and_telemetry.md) | R01 |
| TPM quote (`EacQuoteKey`) | digest §2.2, [`52`](52_hwid_collection_layer_map.md) | R10 |
| Telemetry `AntiCheat.*` | [`53`](53_telemetry_event_dictionary.md) | R24 |
| WinHTTP endpoints | digest, [`29`](29_fortnite_epic_eac_trace_catalog.md) §5 | — |
| `ErrRpt_*` registry writer | [`48`](48_errrpt_registry_reference.md) | — |
| CreateService / Start driver | [`01`](01_driver_load_and_init.md), [`60`](60_driver_load_traces_and_forensics.md) | — |

### String grep

`AntiCheat`, `api.epicgames`, `datarouter`, `tbs`, `ncrypt`, `REPORT`, `pipe`, `EasyAntiCheat_EOS`, TPM, `launcher_error` (if embedded).

### Tools

`Export-UnicodeStrings.ps1`, Procmon on service PID, `Audit-DriverLoadTraces.ps1`.

---

## 3. `EasyAntiCheat_EOS.dll` (agent)

### Role

Injected into game process — **seven workers** [`39`](39_agent_workers_reversal.md), `REPORT_FLAG`, game_error strings, user-mode inspection (modules, windows, input).

### Surfaces

| Surface | Doc | Backlog |
|---------|-----|---------|
| Worker threads + periods | [`39`](39_agent_workers_reversal.md), digest §2.4 | R09 |
| Flag families `0x10`–`0x1D` | [`57`](57_flag_family_workbook.md) | R03 |
| game_error / `virtual` | [`54`](54_launcher_game_error_compendium.md) §4 | R18 |
| Integrity / scan | [`28`](28_memory_aim_detection.md), [`46`](46_injection_detection_reversal_map.md) | — |
| env_worker HWID | [`52`](52_hwid_collection_layer_map.md), [`23`](23_spoofer_layers_fortnite_eac.md) | R19 |
| input_worker | [`27`](27_aim_input_integrity_and_detection.md) | — |
| capture_worker | digest, [`26`](26_eac_overlay_detection_surfaces.md) | R05 |
| IOCTL-fed buffers from driver | [`42`](42_ioctl_to_agent_correlation.md) | R11 |

### Worker → detection map (mnemonic)

| Worker | Primary flags / strings |
|--------|-------------------------|
| scan | `module_forbidden`, `0x10`, tool deny |
| integrity | `corrupted_memory`, `0x14` |
| env | `0x1C`, SMBIOS/MAC drift |
| input | `0x1A`, `REPORT_INPUT_STATS` |
| capture | `0x1B`, screenshot path |

### String grep

`REPORT_`, `worker`, `integrity`, `virtual`, `violation`, `forbidden`, `EOS`, `EasyAntiCheat`.

---

## 4. Launcher / EAC wrapper (`*_EAC_EOS.exe`)

### Role

Pre-game — CDN module, Authenticode, **62+** `launcher_error.*`, process/driver deny lists, start service [`40`](40_launcher_preflight_reversal.md).

### Surfaces

| Surface | Doc | Backlog |
|---------|-----|---------|
| Full error index | [`54`](54_launcher_game_error_compendium.md) | R08, R17 |
| Tool/process deny | [`10`](10_cheat_architectures.md) §1.5–1.6 | R23 |
| VM / `error_virtual` | [`51`](51_anti_debug_and_environment_catalog.md) §4, [`72`](72_eac_hv_vm_detection_reversal.md) | R17, R19 |
| Secure core / VBS keys | [`54`](54_launcher_game_error_compendium.md) | — |
| Packed module RE | [`45`](45_vmprotect_ioctl_recovery_notes.md) analog | — |

### Dynamic RE

Procmon to **last** API before message box; map key → probe function RVA in `notes/`.

---

## 5. `FortniteClient-Win64-Shipping.exe` + EOS

### Role

Game + **`EOS_AntiCheatClient_*`** bridge [`43`](43_eos_anticheat_client_bridge.md); not full EAC binary but session consumer.

### Surfaces

- EOS register / poll / action required callbacks  
- IL2CPP / `GameAssembly.dll` for internal cheat **structure** only [`32`](32_internal_cheat_research_guide.md)  
- Offsets policy: [`OFFSETS.md`](../../OFFSETS.md) — no live values in repo

---

## 6. `pbrules.bin` (deployment rules)

### Role

CDN-delivered — process deny, driver sig sections, kernel patch patterns [`47`](47_pbrules_binary_layout.md), [`38`](38_fmix_dispatch_and_pbrules.md).

### Surfaces

| Section tag (community) | Purpose |
|-------------------------|---------|
| `0x01` | Process / tool rules |
| `0x30`–`0x32` | Driver hash / name / signer [`10`](10_cheat_architectures.md) |
| Kernel `.text` / `PAGE` / `PAGEKD` | Live kernel scan narrative |

### Backlog

R07 (layout), R13 (overlap with in-driver DB).

---

## 7. Cross-binary flows (close on pin)

```text
Launcher ──starts──► Service ──SCM/IOCTL──► Driver
                         │
                         ├──pipe/AES──► Agent (in game)
                         └──HTTP──────► Epic telemetry

Driver ──IOCTL snapshots──► Service ──► Agent REPORT_* ──► kick / telemetry
Rules CDN ──► driver fmix compare + launcher deny lists
```

Timeline doc: [`42`](42_ioctl_to_agent_correlation.md) · lifecycle: [`59`](59_driver_session_lifecycle.md).

---

## 8. IOCTL quick reference (driver)

Canonical table: [`06`](06_ioctl_handlers_full_walk.md). Names cited in corpus (verify per pin):

| Code (example pin) | Theme |
|--------------------|--------|
| `0x22E007`–`0x22E06B` | 15-code bank |
| `0x22E04B` | SESSION_AUTH narrative [R01] |
| `0x22E047` | PE parser [R04] |
| `0x22E043` | READ_MEM / virtual read [byte anchor per corpus] |

**Never** mix IOCTL semantics across unpinned builds.

---

## 9. Trace ownership (DFIR)

| Binary | Leaves traces |
|--------|----------------|
| Driver | Prefetch, CI EVTX, ErrRpt init, `driverquery` session window |
| Service | Service logs, registry ErrRpt, Epic caches |
| Agent | Less on disk — session artifacts in traces catalog |
| Launcher | Prefetch, Amcache, Epic logs |

Master list: [`29`](29_fortnite_epic_eac_trace_catalog.md) · audit [`60`](60_driver_load_traces_and_forensics.md).

---

## 10. Suggested RE order (one pin sprint)

1. Manifest all SHA256  
2. Strings: service → agent → launcher → driver  
3. Driver `DriverEntry` + IOCTL dispatch [`34`](34_eac_reversal_master_playbook.md)  
4. Launcher `error_*` xref table [`40`](40_launcher_preflight_reversal.md)  
5. Agent workers [`39`](39_agent_workers_reversal.md)  
6. One dynamic session + [`42`](42_ioctl_to_agent_correlation.md)  
7. Close **one** `41` row with `[byte]` or `[observed]`

---

*Add binary-specific rows when Epic ships new modules — duplicate nothing from [`13`](13_fortnite_eac_detections_digest.md); link instead.*