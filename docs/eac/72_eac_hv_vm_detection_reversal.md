# EAC hypervisor & VM detection — reversal guide

**Fortnite EAC-EOS only.** Maps **where** HV/VM checks live in the stack, **what** to export on a pin, and **how** to close open items — without treating forum timing myths as `[byte]` fact.

**Mega reference:** [`71_hypervisor_master_compendium.md`](71_hypervisor_master_compendium.md) · **Ring model:** [`69`](69_ring_minus1_hypervisor_tutorial.md) + [`70`](70_ring0_hypervisor_bridge.md) · **Playbook:** [`34`](34_eac_reversal_master_playbook.md) · **Backlog:** [`41`](41_reversal_research_backlog.md) R15–R24

---

## 1. Corpus-anchored facts (start here)

| Fact | Source | Tag |
|------|--------|-----|
| Driver `DriverEntry` queries **VBS/HVCI**, test-sign, kernel debugger, Secure Boot, **`CPUID` leaf 7 and `0x40000000..3`** | [`01`](01_driver_load_and_init.md) §DriverEntry step 3 | `[byte]` |
| Digest driver bucket **HV/VM**: CPUID `0x40000000`, TSC skew, MSR latency, **`vmcall`** | [`13`](13_fortnite_eac_detections_digest.md) §2.1 | `[byte/inf]` |
| Launcher **`error_virtual`**: CPUID + **VM MAC OUIs** | [`54`](54_launcher_game_error_compendium.md), digest §3 | `[byte]` |
| In-game string **`virtual`** → flag **`0x18`** | [`54`](54_launcher_game_error_compendium.md) §4, [`57`](57_flag_family_workbook.md) | `[byte/inf]` |
| **`env_worker`** ~30s SMBIOS/MAC/disk/`MachineGuid` drift | [`13`](13_fortnite_eac_detections_digest.md) §2.4 | `[byte]` |
| Community: **timing-only** HV detect **disputed** on current build | [`10`](10_cheat_architectures.md) §5.5 | `[inf]` |

Everything below is **methodology** until you prove it on **your** SHA256.

---

## 2. Detection timeline (one Fortnite launch)

```text
T0  Epic / EAC launcher EXE starts
    ├─ CDN module verify (error_patched, cert)
    ├─ 62+ launcher_error.* probes
    │     └─ error_virtual  ──►  CPUID class + MAC OUI class  [launcher user-mode RE target]
    └─ Start EasyAntiCheat_EOS service

T1  Service loads EasyAntiCheat_EOS.sys (transient)  [59]
    └─ DriverEntry:
          ├─ fmix resolve ntos APIs
          ├─ Environment: VBS/HVCI, debug, Secure Boot
          ├─ CPUID 7, 0x40000000..3  ◄── anchor for static RE [01]
          ├─ Device + minifilter + callbacks [37]
          └─ IOCTL path live for service

T2  Game + agent DLL
    ├─ env_worker (MAC/SMBIOS/disk drift) ──► can reinforce VM/HWID story
    ├─ scan/integrity workers
    └─ virtual / 0x18 path ──► agent + driver correlation [42]

T3  Server
    └─ Telemetry batches; ML on repeated env [56]  [inf]
```

**Launcher block** at T0 ≠ **kick** at T2 ≠ **deferred ban** at T3 [`36`](36_reports_bans_and_enforcement.md).

---

## 3. Static RE — binary split

### 3.1 Launcher / `…_EAC_EOS.exe` (preflight VM)

| Step | Action |
|------|--------|
| 1 | `Export-UnicodeStrings.ps1` → grep `virtual`, `error_virtual`, `VMware`, `VBox`, `QEMU` |
| 2 | Xref `error_virtual` → probe function [`40`](40_launcher_preflight_reversal.md) §4 |
| 3 | Classify callees: inline CPUID, `GetAdaptersAddresses`, WMI `Win32_NetworkAdapter` |
| 4 | Build `probe_function_rva` table in `notes/` per [`54`](54_launcher_game_error_compendium.md) §6 |
| 5 | Dynamic: Procmon **last registry/file** before dialog |

**Deliverable row:** `R17` in [`41`](41_reversal_research_backlog.md).

### 3.2 `EasyAntiCheat_EOS.sys` (kernel HV bucket)

| Step | Action |
|------|--------|
| 1 | Pin SHA256 → manifest |
| 2 | Search immediates: `0x40000000`, `0x40000001`, `0x40000003`, `0x0A`, hypervisor bit masks |
| 3 | Locate `DriverEntry` init cluster matching [`01`](01_driver_load_and_init.md) step 3 narrative |
| 4 | Xref **CPUID** helper — often not imported; inline or via resolved `ntos` stub |
| 5 | Search opcodes / strings: `vmcall`, `invept`, `invvpid`, `vmx` |
| 6 | Map to **IOCTL** consumers: does HV feed `REPORT_*` buffers? [`42`](42_ioctl_to_agent_correlation.md) |
| 7 | fmix sites: `Count-FmixSites.ps1` — expect drift vs old pins [`06`](06_ioctl_handlers_full_walk.md) |

**Deliverable rows:** `R15`–`R16`, `R18`–`R20`.

### 3.3 `EasyAntiCheat_EOS.dll` (agent `virtual` / `0x18`)

| Step | Action |
|------|--------|
| 1 | String `virtual` → xref |
| 2 | Trace to `REPORT_FLAG` builder [`39`](39_agent_workers_reversal.md) |
| 3 | Correlate worker period with kick timing |
| 4 | Diff seven worker prologues (`R09`) for shared env checks |

### 3.4 Service (`EasyAntiCheat_EOS.exe`)

HV is **secondary** here; focus TPM/attestation for **secure core** launcher keys. Still log **CPUID** strings if present for completeness [`44`](44_service_static_reversal.md).

---

## 4. Dynamic repro matrix (HV/VM only)

Run on **throwaway** account + VM snapshot [`66`](66_lab_vm_checklist.md). Log **TestId** + `HvBaseline` [`notes/README.md`](../../notes/README.md).

| ID | Manipulate | Expect (corpus) | Layer |
|----|------------|-----------------|-------|
| D01 | VMware/VBox guest, default NIC | `error_virtual` at launch | Launcher |
| D02 | Hyper-V **host** with FN on bare-metal install (not guest) | Often **passes**; Microsoft HV bit may be set | Baseline control |
| D03 | Nested virt inside Hyper-V guest | `error_virtual` or unstable | Launcher / HW |
| D04 | Spoof CPUID only (no MAC change) | **Inconclusive** — need pin proof | — |
| D05 | VM OUI NIC without hypervisor bit tricks | `error_virtual` / MAC path | Launcher |
| D06 | Load **lab** VMX driver on offline PC | Driver list / integrity [`70`](70_ring0_hypervisor_bridge.md) | Kernel |
| D07 | Mid-match after passing launcher | `game_error.virtual` / `0x18` | Agent |
| D08 | `vmcall` from test driver | Digest cites driver interest | Kernel `[inf]` |

**Do not** treat D04–D08 as “UD guidance” — they produce **evidence rows**.

---

## 5. IOCTL ↔ HV hypothesis board

Until closed on pin, treat as **hypotheses**:

| IOCTL / surface | Possible HV tie-in | Close with |
|-----------------|-------------------|------------|
| `0x22E043` READ_MEM | Unlikely direct HV | Memory read correlation |
| `DRIVER_LIST` class IOCTL | Loaded **hv_*** / cheat VMX driver | Driver enum trace |
| `SELF_CHECK` | Environment re-check | Init vs periodic |
| `SESSION_AUTH` | Gates who can trigger checks | R01 |
| Callback dump IOCTLs | DRx, module list | Parallel to HV MSRs `[inf]` |

Log **timestamp order** in [`42`](42_ioctl_to_agent_correlation.md) template when kick shows `0x18`.

---

## 6. MAC OUI / `env_worker` (VM fingerprint adjunct)

Digest launcher: **VM MAC OUIs** with CPUID [`13`](13_fortnite_eac_detections_digest.md) §3.

| Track | RE action |
|-------|-----------|
| Launcher | Find adapter enumeration + prefix table in launcher binary |
| Agent | `env_worker` NDIS permanent vs current [`52`](52_hwid_collection_layer_map.md) |
| Spoof interaction | Changing MAC without full seed discipline → `0x1C` drift [`23`](23_spoofer_layers_fortnite_eac.md) |

Common **VM OUIs** (diagnostic only, `[ext]`): VMware `00:0C:29`, `00:50:56`; VirtualBox `08:00:27`; Hyper-V dynamic MACs differ — **do not** treat this table as complete blocklist.

---

## 7. Microsoft Hyper-V baseline (control experiments)

When reversing, always run **two baselines**:

1. **Gaming PC**, Hyper-V **optional feature off**, firmware virt on.  
2. Same machine, **Hyper-V on** or **VBS core isolation on**.

Use:

```powershell
.\tools\Get-HvPostureBaseline.ps1 -OutFile notes\pins\<date>\hv_baseline_off.txt
.\tools\Export-HypervisorDiscovery.ps1 -IncludeDriverNames -OutFile notes\pins\<date>\hv_discovery.txt
```

Compare **before** claiming cheat HV detect — see [`71`](71_hypervisor_master_compendium.md) §5 Microsoft TLFS.

---

## 8. Evidence template (`notes/eac_hv/`)

```text
pin_date:
easyanticheat_sys_sha256:
launcher_sha256:
agent_dll_sha256:

hv_discovery_txt_hash:
hv_baseline_txt_hash:

static:
  cpuid_helper_rva:
  error_virtual_probe_rva:
  virtual_string_agent_rva:
  vmcall_ref_rva: (or NONE)

dynamic:
  test_id:
  repro_id: (D01–D08)
  launcher_error_key:
  report_flag:
  kick_timing:

tags: [byte|observed|inf] per line
```

---

## 9. Open backlog (HV/VM)

| ID | Task | Owner doc |
|----|------|-----------|
| R15 | Map `DriverEntry` CPUID `0x40000000..3` block to disasm | **72** + `01` |
| R16 | List all `vmcall` / VMX insn sites in pinned `.sys` | **72** |
| R17 | RVA table `error_virtual` → probe | `54`, `40` |
| R18 | Agent `virtual` → `REPORT_FLAG` opcode | `39`, `57` |
| R19 | MAC OUI table location (launcher or agent) | **72** §6 |
| R20 | Periodic HV re-check vs one-shot at init | dynamic |
| R21 | Nested virt: which leaf/bit used (if any) | **71** §6 |
| R22 | HV vs **DMA** flag family disambiguation | `02`, `25` |
| R23 | `pbrules` process rules for VM tools | `47`, `38` |
| R24 | Server event names for `virtual` | `53` `[inf]` |

---

## 10. What not to waste time on (unless pin proves)

| Myth | Corpus position |
|------|-----------------|
| Single `RDTSC` around one CPUID = ban | [`10`](10_cheat_architectures.md) disputed |
| Hypervisor present bit alone = block | Microsoft HV on many FN rigs |
| Hiding leaf `0x40000000` = full UD | MSR/topology/server ML still `[inf]` |
| Ring 0 driver = undetectable HV | [`70`](70_ring0_hypervisor_bridge.md) |

---

## 11. Cross-links

| Doc | Role |
|-----|------|
| [`71_hypervisor_master_compendium.md`](71_hypervisor_master_compendium.md) | CPUID tables, VM-exits, TLFS |
| [`51`](51_anti_debug_and_environment_catalog.md) §4 | Env catalog |
| [`65_decision_trees.md`](65_decision_trees.md) §7 | Navigation |
| [`tools/Export-HypervisorDiscovery.ps1`](../../tools/Export-HypervisorDiscovery.ps1) | Discovery export |

---

*Close R15–R24 on vault SHA256 or strike through — do not promote `[inf]` without pin.*