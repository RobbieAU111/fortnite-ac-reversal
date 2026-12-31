# Fortnite EAC-EOS — detections, enforcement & traces (full reversal digest)

**basis:** Dec 2026 local pin  
**evidence tags:** `[byte]` carved from shipped PEs · `[observed]` live capture · `[inf]` structure inference · `[ext]` public EOS/Epic contract

**Navigation (this repo):** [`00_START_HERE.md`](00_START_HERE.md) · [`36_reports_bans_and_enforcement.md`](36_reports_bans_and_enforcement.md) · RE deep dives [`39`](39_agent_workers_reversal.md) [`44`](44_service_static_reversal.md) [`46`](46_injection_detection_reversal_map.md) [`48`](48_errrpt_registry_reference.md) · [`30_detection_and_traces_index.md`](30_detection_and_traces_index.md) · [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md)

---

## 0. mental model

```
                    ┌─────────────────────────────────────────┐
                    │  Epic backend (verdict, HWID store)      │
                    │  DataRouter + cross-session correlation  │
                    └──────────────────▲──────────────────────┘
                                       │ HTTPS JSON AntiCheat.*
┌──────────────┐  pipe EACP   ┌────────┴────────┐  IOCTL    ┌──────────────┐
│ a.dll launch │◄────────────►│ EasyAntiCheat_  │◄─────────►│ EasyAntiCheat│
│ preflight 62 │   AES-GCM    │ EOS.exe service │           │ _EOS.sys     │
│ error_* keys │              │ TPM + ErrRpt_*  │           │ Ob/minifilter│
└──────┬───────┘              └────────▲────────┘           └──────┬───────┘
       │ manual-map                     │                          │ callbacks
       ▼                                │                          │ on game+system
┌──────────────┐                         │                          │
│ b.dll agent  │─────────────────────────┘                          │
│ 7 workers    │  REPORT_* opcodes ──────────────────────────────────┘
│ scans/game   │
└──────────────┘
       ▲
       │ EOS_AntiCheatClient_* (EOSSDK in shipping exe)
┌──────┴───────┐
│ FortniteClient│
│ -Win64-Ship  │
└──────────────┘
```

**client does not adjudicate permanent bans.** it **detects → reports → sometimes kicks locally**; **account/HWID ban** is backend `[ext]` with deferred/wave timing.

---

## 1. enforcement taxonomy

### 1.1 EOS action reasons (`EOS_EAntiCheatCommonClientActionReason`) `[ext]`

| ID | name | meaning |
|---:|------|---------|
| 6 | ClientViolation | failed runtime check on client |
| 7 | BackendViolation | failed backend check |
| 8 | TemporaryCooldown | short server block |
| 9 | TemporaryBanned | timed ban |
| 10 | PermanentBanned | permanent |

Companion action: `RemovePlayer=1` kick.

### 1.2 scopes `[ext]` + observed

| scope | effect |
|-------|--------|
| session kick | match only; `ClientWasKicked`, `PartyKickPlayerCheating` `[observed]` |
| account | matchmaking/auth bar; Epic policy: 1y first cheat offense, lifetime second (2025-02 policy) |
| HWID composite | same machine, new accounts flagged |
| launcher refusal | **not a ban** — 62 `launcher_error.error_*` keys block start |

### 1.3 inferred server scoring `[inf]`

`risk_score = Σ(weight × confidence × decay(age))` — weights 1/5/20/100; half-life ~14–30d.  
Hard kernel signature hit → instant lane. Most public bans **7–30d after session** (wave).

### 1.4 eight-tier ladder `[inf/ext mix]`

kick → soft ban → shadow queue → account hard → platform hard → HWID → IP/WFP → payment/fraud.

---

## 2. detection pipeline (where signal is born)

### 2.1 ring0 — `EasyAntiCheat_EOS.sys`

| subsystem | technique | catches |
|-----------|-----------|---------|
| **Ob callbacks** | process/thread/handle | cross-process OpenProcess, suspicious handles |
| **Minifilter** | file IRP | game file integrity, catalogue probes |
| **Ps callbacks** | load image / process create-exit | unsigned modules, injection, ErrRpt on exit |
| **IOCTL surface** | 15 codes `0x22E007`–`0x22E06B` | READ_MEM, ENUM_HANDLES, GET_VAD, DRIVER_LIST, HWID_READ `0x22E043`, PE_SECTION_RESOLVER, SESSION_AUTH, CALLBACK_DUMP, SELF_CHECK |
| **Integrity** | PE header walk on loaded drivers | BYOVD, deleted-file drivers, patch |
| **DMA/PCIe** | ECAM/MCFG config read | FPGA, bus-master DMA, spoofed NVMe |
| **HV/VM** | CPUID leaf 0x40000000, TSC skew, MSR latency, vmcall | hypervisor, VM brands, nested virt |
| **DSE/HVCI/VBS** | `NtQSI` CI classes, SecureBoot UEFI, `g_CiOptions` scan | test signing, debug boot |
| **HW collection** | SMART/disk, NDIS permanent MAC, WMI/SMBIOS paths | fingerprint inputs |
| **Hash dispatch** | fmix64-style ~1100 sites | API resolve + blacklist compare |

Driver **not persistent in registry at rest** `[byte]` — loaded via `NtLoadDriver` at launch, torn down after.

### 2.2 service — `EasyAntiCheat_EOS.exe`

- Pipe server + **64 KiB** shared section + 3 global events  
- Framing **AES-GCM**, RSA session signing  
- **TPM**: `tbs.dll` + `ncrypt.dll`; quote key `EacQuoteKey`; attestation magic `0x1eac92f3`  
- Assembles **`AntiCheat.*`** telemetry (24 event names `[byte]` count)  
- POST `api.epicgames.dev` / `datarouter.ol.epicgames.com`  
- Writes **`ErrRpt_*`** registry on crash/exit (see §4)

### 2.3 launcher — `FortniteClient-Win64-Shipping_EAC_EOS.exe`

**before game:**

1. CDN module fetch + Authenticode (DigiCert leaf `3CD980E3…`)  
2. **62 `launcher_error.error_*`** environment gates (§3)  
3. Active process scan: `DS4Windows.exe`, `InputMapper.exe`  
4. Service start (`Everyone` granted SERVICE_START on SCM ACE `[byte]`)

### 2.4 in-game agent — `b.dll` (`EasyAntiCheat_EOS.dll`)

**seven workers** `[byte]`:

| worker | period | role |
|--------|--------|------|
| scan_worker | ~2s `tick&7` | module/window/process rotation |
| integrity_worker | ~2s jitter | self + game `.text` + system DLL hashes |
| env_worker | ~30s | SMBIOS/MAC/disk/`MachineGuid` drift |
| input_worker | continuous | mouse/kb stats (macro/input integrity) |
| capture_worker | gated | DXGI dup / Win.Graphics.Capture screenshots |
| pipe_worker | blocking | EACP frames to service |
| telemetry_worker | batch | Zstd + encrypt |

**agent → service opcodes:**  
`HEARTBEAT, REPORT_FLAG, REPORT_MODULE_LIST, REPORT_VAD, REPORT_DRIVERS, REPORT_CALLBACKS, REPORT_SCREENSHOT, REPORT_INPUT_STATS, REPORT_ENV_DRIFT, PIPE_LOG, BAIL`

**service → agent:**  
`RULES_UPDATE, REQUEST_SCAN, REQUEST_SCREENSHOT, KICK, HARD_KILL, REMOTE_MODULE_LOAD`

**flag ID families** (high byte):

`0x10` module/VAD/inject · `0x11` thread · `0x12` handle · `0x13` window/overlay · `0x14` hook/integ · `0x15` driver/sign · `0x16` process parent · `0x17` debug · `0x18` VM · `0x19` registry/BCD · `0x1A` input · `0x1B` frame capture · `0x1C` env drift · `0x1D` remote module load

**severity:** 0 info · 1 soft · 2 hard (kick/deferred) · 3 fatal (terminate)

### 2.5 rules feed — `pbrules.bin`

AES-GCM + RSA + Zstd (`0x28B52FFD` magic). Section types:

`0x01` proc name · `0x02` path · `0x03` mod SHA256 · `0x04` PE sig · `0x10–0x11` driver hash/name · `0x20–0x21` window class/title · `0x30–0x32` pattern / driver / signer thumb · `0x40` strings · `0x50` byte patterns · `0x60` signer whitelist · `0x70–0x71` SMBIOS/BIOS · `0x80` aimbot HID drivers

---

## 3. launcher preflight map (62 keys) — detections **before** ban pipeline

### environment / kernel (12)

| key | check |
|-----|--------|
| error_kernel_modified | ntoskrnl/HAL `.text` hash |
| error_kernel_debug | `KdDebuggerEnabled`, `NtQSI(0x23)`, BCD debug |
| error_kernel_dse | CI info bit test-signing |
| error_debugger | `NtQIP` debug port/flags/object, PEB, remote debugger |
| error_patched | SHA256 of each EAC file vs baked |
| error_patched_boot_loader | TPM PCR 4/5/7/8 + WBCL |
| error_safe_mode | `SM_CLEANBOOT`, SafeBoot reg |
| error_dtrace_enabled | BCD dtrace, `\Driver\Dtrace` |
| error_driver_verifier_enabled | verifier `NtQSI(0x33)` |
| error_dotlocal | `.local` / IFEO DevOverride |
| error_set_environment_variables | CLR profiling env hijack |
| error_uncpath_forbidden | UNC game path |

### driver / tool (8)

`error_forbidden_driver` (rules 0x30/31/32) · `error_unsigned_driver` · `error_deleted_driver` · `error_unrecognized_blacklisted_driver` · `error_incompatible_driver_version` · `error_forbidden_tool` · `error_game_security_violation` · `error_driver_handle`

### game / crypto / virtual

`error_certificate_validation` · `error_virtual` (CPUID HV vendor + VM MAC OUIs) · `error_missing_secure_core_feature` (VBS/Secure Boot/TPM/DMA guard)

full launcher key lists: [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) §9 · [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 1.6.

---

## 4. blacklists (representative)

### 4.1 drivers `rules.bin` `[byte]`

`RTCore64.sys, GDRV.sys, DBUTIL_2_3.sys, iqvw64e.sys/NalDrv, WinRing0*, cpuz141/149, AsIO*, EneIo, AMDRyzenMasterDriver, rzpnk.sys, HwRwDrv, …`  
Mapped to public CVEs (DBUtil CVE-2021-21551, RTCore CVE-2019-16098, etc.).

### 4.2 processes `[byte]`

**other AC:** BattlEye, ACE-BASE, EchoAC, mhyprot2  
**RE/cheat:** Cheat Engine, Xenos, Process Hacker, PCHunter, WinDbg, LiveKD, Moonlight Engine, …  
**BYOVD:** WinPmem, WinDivert, CPU-Z drivers  
**fingerprints:** `"SMEP Bypass (B/C)"`, `"VirtualBox Exploit"`, opaque vendor tokens

### 4.3 game_error family (in-process)

`corrupted_memory, module_forbidden, tool_forbidden, violation, virtual, file_version, certificate_revoked, system_configuration, system_version, executable_not_hashed, …`

---

## 5. injection & manipulation detections (14) `[byte/inf]`

Reversal map (APIs, flags, lab template): [`46_injection_detection_reversal_map.md`](46_injection_detection_reversal_map.md).

| # | technique | signal |
|---|-----------|--------|
| 1 | LoadLibrary inject | PEB Ldr + pbrules 0x03 |
| 2 | Reflective DLL | private RWX VAD, no VadImageMap |
| 3 | Manual map | unbacked exec, no Ldr link |
| 4 | Process hollowing | `.text` hash mismatch |
| 5 | Doppelgänging | TxF section |
| 6 | Herpaderping | section hash at create ≠ post-rename |
| 7 | Phantom DLL hollowing | SEC_IMAGE W^X CoW dirty |
| 8 | Early-bird APC | ETHREAD APC + ETW Ti |
| 9 | Atom bombing | Global atom + APC |
| 10 | COM hijack | CLSID reg callback |
| 11 | Shadow mapping | cross-proc `NtMapViewOfSection` |
| 12 | Thread hijack | `NtSetContextThread` RIP outside image |
| 13 | Ghost writing | ROP SetThreadContext |
| 14 | Mapped file inject | exec VAD not SEC_IMAGE |

### anti-debug (11 continuous)

PEB.BeingDebugged · NtGlobalFlag/heap · `NtQIP` debug classes · HW breakpoints · RDTSC step · kernel debugger · ThreadHideFromDebugger mismatch · DRx in kernel on game threads · …

### usermode hooks watched

8× `Nt*VirtualMemory*` in **eac_usermode_*.dll** stub (System32 drop) inline hook on loader list.

---

## 6. HWID & attestation (ban stickiness)

### 6.1 anchors collected `[byte]` + `[ext]`

| class | sources |
|-------|---------|
| CPU | CPUID leaves — driver fn ~`0x140272010` |
| TPM | EK/AIK, `0x810eac00` handle class, `EacQuoteKey` |
| SMBIOS | types 1–4, 17 via RSMB / firmware table |
| disk | IOCTL storage SMART/NVMe NGUID/NQN |
| MAC | NDIS permanent OID, ARP, UUID node, PCIe DSN |
| GPU | DXGI LUID, VBIOS, EDID |
| OS | `MachineGuid`, install IDs, volume serials |
| Epic | device id cache, launcher fingerprint, payment/IP graph `[ext]` |

### 6.2 registry anchors surviving uninstall `[byte]`

`HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS\`:

- `ErrRpt_LastInitInfo1` — **driver kernel VA** (QWORD)  
- `ErrRpt_LastInitInfo2` — image size  
- `Attestation\QuoteKeyStatus` (=2 provisioned)  
- product/deployment/sandbox ids, crash fields, `ProductsInstalled`

**TPM clear** destroys BitLocker; **may not** clear ban if composite is non-TPM-weighted `[inf]`.

---

## 7. trace catalog (on-disk / registry / DFIR)

Two concerns:

- **(a)** forensic proof machine ran EAC / Fortnite / was reported  
- **(b)** live HWID read at next launch  

Cleaning **(a)** without spoofing **(b)** is incomplete.

Full expanded catalog: [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md).

### 7.1 EAC-owned `[byte-verified where noted]`

```
C:\ProgramData\EasyAntiCheat_EOS\
C:\Program Files (x86)\EasyAntiCheat_EOS\
%AppData%\Roaming\EasyAntiCheat\prod-fn\<deployment>\
%LOCALAPPDATA%\EasyAntiCheat_EOS\
HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS\   (ErrRpt_*, Attestation)
HKLM\SYSTEM\CurrentControlSet\Services\EasyAntiCheat_EOS   (usermode SCM only)
C:\Windows\SysWOW64\config\systemprofile\AppData\Roaming\EasyAntiCheat\service.log
...\FortniteGame\Binaries\Win64\EasyAntiCheat\Settings.json
```

### 7.2 Fortnite / Epic

```
%LOCALAPPDATA%\FortniteGame\Saved\{Logs,Config,Crashes}
%LOCALAPPDATA%\EpicGamesLauncher\Saved\DeviceIdCache*
C:\ProgramData\Epic\EpicGamesLauncher\Data\Logs\
C:\ProgramData\Epic\SocialBackendCache\
```

### 7.3 Windows forensics (standard, long tail)

| artifact | path | notes |
|----------|------|-------|
| Prefetch | `C:\Windows\Prefetch\*FORTNITE*`, `*EASYANTICHEAT*` | run count, DLLs |
| Amcache | `C:\Windows\appcompat\Programs\Amcache.hve` | SHA1 of binaries run |
| Shimcache | `...\Session Manager\AppCompatCache` | paths + mtime |
| BAM | `Services\bam\UserSettings\<SID>` | last run times |
| SRUM | `C:\Windows\System32\sru\SRUDB.dat` | ~60d net per exe |
| Event logs | System/Application/CodeIntegrity/PnP | driver load |
| USN journal | `$Extend\$UsnJrnl:$J` | file ops |
| pagefile/hiberfil | — | paged pipe/HWID blobs `[inf]` |
| WER/minidump | ProgramData WER, `Minidump\` | memory snapshots |
| DriverStore | `DriverStore\FileRepository\` | INF history |
| Search index | `Windows.edb` | log file text |

### 7.4 cross-boot evidence cheap reads for EAC

- `ErrRpt_LastInitInfo1/2`  
- Shimcache 1024-entry cap  
- `ProductsInstalled` list  

### 7.5 what is **not** a local ban file

ban state = **server-side** on account + HWID fusion. local = telemetry cache + identity anchors + DFIR history.

---

## 8. telemetry → verdict `[byte]` client half

Expanded: [`36_reports_bans_and_enforcement.md`](36_reports_bans_and_enforcement.md) §2, §5, §10.

**endpoints:**

- `https://api.epicgames.dev/telemetry/data/datarouter/api/v1/public/data?AppID=EOSSDK.AntiCheatExt.Service&...`  
- legacy `datarouter.ol.epicgames.com` `AppID=easyanticheat`

**identity fields in payloads:** `entId`, `SessionId`, `BuildId`, `OSName`, `OSVer`, EOS GUIDs `[byte]`

**backend `[ext]`:** ingest → per-session/account/HWID join → threshold → live `AddNotifyClientActionRequired` or deferred login ban → CDN rules update.

**anti-feedback-loop:** deferred + wave bans; module CDN ships new `pbrules` without game patch.

---

## 9. cheat architecture vs detection

| arch | detection pressure |
|------|-------------------|
| external read (DMA) | PCIe/DMA fingerprint, bus master, no MSI-X NVMe tells |
| external aim / input synth | `input_worker`, `REPORT_INPUT_STATS`, `0x1Axx`, rules `0x80` HID drivers — see [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md) + [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) |
| external overlay | window class/title rules, DXGI capture compare, `0x13xx`/`0x1Bxx` — see [`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md) |
| internal inject / memory aim | VAD/module list, hooks, integrity_worker — [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md) · [`28_memory_aim_detection.md`](28_memory_aim_detection.md) |
| external stack | broker + overlay + input — [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md) |
| kernel driver cheat | driver blacklist, CI, callback dump IOCTL, signing |
| hypervisor / HV cheat | TSC/MSR/vmcall, nested virt, HVCI coexistence checks |
| emulator / null client | `allow_null_client=false`; EOS interface must attest |
| service/pipe emu | RSA session + `base.bin` Epic PKI catalogue |

---

## 10. per-build RE checklist

**Full playbook (acquire → driver → service → agent → dynamic → deliverables):** [`34_eac_reversal_master_playbook.md`](34_eac_reversal_master_playbook.md).

Short list:

1. Pin binaries — `Program Files (x86)\EasyAntiCheat_EOS\` + `%AppData%\Roaming\EasyAntiCheat\prod-fn\...` · manifest in `notes/pins/`.  
2. Diff PE timestamps vs prior pin in `notes/`.  
3. Re-xref `REPORT_*` / `launcher_error.*` in agent + launcher.  
4. Refresh `pbrules.bin` from CDN drop; diff section types.  
5. Re-prove IOCTL handler RVAs — VMProtect layout drifts [`06_ioctl_handlers_full_walk.md`](06_ioctl_handlers_full_walk.md).  
6. Validate fmix dispatch constant `0xFF51AFD7ED558CCD` site count on driver.

---

## 11. in-repo equivalents (this git corpus)

| Topic | File in `fortnite-ac-reversal` |
|-------|--------------------------------|
| **Help / route any topic** | [`63_help_hub_everything.md`](63_help_hub_everything.md) |
| **Topic atlas + binaries** | [`74`](74_universal_topic_atlas.md) · [`73`](73_eac_binary_surface_encyclopedia.md) |
| **Hypervisor tutorial (ring -1)** | [`69_ring_minus1_hypervisor_tutorial.md`](69_ring_minus1_hypervisor_tutorial.md) |
| **Ring 0 HV / VMX drivers** | [`70_ring0_hypervisor_bridge.md`](70_ring0_hypervisor_bridge.md) |
| **HV master + EAC reversal** | [`71`](71_hypervisor_master_compendium.md) · [`72`](72_eac_hv_vm_detection_reversal.md) |
| **Read everything** | [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) |
| Glossary / taxonomy | [`50_master_glossary_and_taxonomy.md`](50_master_glossary_and_taxonomy.md) |
| Errors (all keys) | [`54_launcher_game_error_compendium.md`](54_launcher_game_error_compendium.md) |
| Flags workbook | [`57_flag_family_workbook.md`](57_flag_family_workbook.md) |
| Telemetry | [`53_telemetry_event_dictionary.md`](53_telemetry_event_dictionary.md) |
| HWID layers | [`52_hwid_collection_layer_map.md`](52_hwid_collection_layer_map.md) |
| Anti-debug | [`51_anti_debug_and_environment_catalog.md`](51_anti_debug_and_environment_catalog.md) |
| Driver × ex/in stacks | [`62_driver_loading_for_external_internal_stacks.md`](62_driver_loading_for_external_internal_stacks.md) |
| Driver load techniques | [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md) |
| Driver load traces | [`60_driver_load_traces_and_forensics.md`](60_driver_load_traces_and_forensics.md) |
| Traces | [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) · [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) |
| Bans | [`07_ban_taxonomy.md`](07_ban_taxonomy.md) · [`36_reports_bans_and_enforcement.md`](36_reports_bans_and_enforcement.md) |
| HWID | [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) |
| RE specialized 34–59 | [`README.md`](README.md) |
| Internal / external guides | [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md) · [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md) |
| Experiment log | [`../../notes/README.md`](../../notes/README.md) |

Store pinned `.sys` / `.exe` / `prod-fn` blobs **outside git**; record SHA256 in `notes/`.

---

*constants, IOCTL RVAs, and rule hashes rotate per CDN build — treat tables as structural, re-derive on your pin.*