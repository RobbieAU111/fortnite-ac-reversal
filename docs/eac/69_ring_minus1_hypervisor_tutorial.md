# Ring -1 hypervisor tutorial (research track)

Pedagogical path for **x86 virtualization** in the Fortnite EAC-EOS context: privilege rings, how Windows already uses a hypervisor, what **`error_virtual`** / flag **`0x18`** measure, and how to study HV without confusing **lab VMs** with **cheat hypervisors**. Implementation snippets: [`20_hypervisor_reference.md`](20_hypervisor_reference.md). Cheat-tier economics (EPT page-split, ML): [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 5.

**Hub:** [`63_help_hub_everything.md`](63_help_hub_everything.md) · **Master compendium:** [`71_hypervisor_master_compendium.md`](71_hypervisor_master_compendium.md) · **EAC HV RE:** [`72_eac_hv_vm_detection_reversal.md`](72_eac_hv_vm_detection_reversal.md) · **Ring 0 HV bridge:** [`70_ring0_hypervisor_bridge.md`](70_ring0_hypervisor_bridge.md) · **Environment:** [`51`](51_anti_debug_and_environment_catalog.md) · **Matrix:** [`31`](31_cheat_feature_detection_matrix.md) **E4** / **VM/HV lab** · **Launcher keys:** [`54`](54_launcher_game_error_compendium.md) · **Digest HV row:** [`13`](13_fortnite_eac_detections_digest.md) §2.1

---

## 1. Ring terminology (fix “ring 1 hypervisor”)

On modern Windows x64 the **numeric rings 1–2 are not used** for normal kernel/user code. When forums say “ring 1 hypervisor” they usually mean **ring -1** (the host/hypervisor privilege).

| Term (colloquial) | Correct model | Who runs there |
|-------------------|---------------|----------------|
| **Ring 3** | User mode | Game, EAC agent DLL, launcher UI |
| **Ring 0** | Kernel mode | `EasyAntiCheat_EOS.sys`, `ntoskrnl.exe`, your WDM lab driver |
| **Ring -1** | VMX root / SVM host | Hyper-V, WSL2 host partition, **thin cheat HV** `[inf]` |
| **Ring -2** | SMM | Firmware chipsets; see [`10`](10_cheat_architectures.md) Part 6 |
| **VTL1** | Secure world on Hyper-V | HVCI / secure kernel — not a legacy “ring” `[inf]` |

**Virtualization types (cheat + lab):**

| Type | Boot picture | Typical detection story |
|------|--------------|-------------------------|
| **Type-1** | HV owns hardware; Windows is guest from power-on | Boot driver visibility, PCR/WBCL `[inf]` |
| **Type-1.5 (“blue pill”)** | OS booted bare, driver runs `VMXON`, virtualizes **running** kernel | Second HV under Hyper-V; MSR/topology `[inf]` |
| **Type-2** | VMware/VBox on Windows host | `error_virtual`, MAC OUIs, obvious CPUID brands |

This corpus covers **architecture, observables, and reversal** — not recipes to run stealth HV on live Fortnite.

**“Ring 0 hypervisor”** is almost always the **`.sys` loader + exit handler image** in kernel virtual address space — hardware **root** is still **ring -1**. Full bridge (EAC `.sys` vs cheat HV driver vs Hyper-V ring-0 helpers): **[`70`](70_ring0_hypervisor_bridge.md)**.

---

## 2. Learning outcomes

After working through §3 and §10 you should be able to:

1. Walk **GVA → GPA → HPA** and explain where EAC’s kernel driver sits in that picture.
2. Record **two baselines** (Hyper-V off vs on) and name which CPUID/MSR classes moved.
3. Map launcher **`error_virtual`** / in-game **`virtual`** / flag **`0x18`** to probe classes in [`54`](54_launcher_game_error_compendium.md).
4. List **driver digest** HV techniques (CPUID `0x40000000`, TSC, MSR latency, `vmcall`) from [`13`](13_fortnite_eac_detections_digest.md) §2.1 without conflating them with external **DMA**.
5. Separate **tier E4** ([`31`](31_cheat_feature_detection_matrix.md)) from “I use VMware for IDA.”
6. Log **`HvBaseline`** + optional **`CpuidNotes`** in `notes/` per [`68`](68_evidence_and_notes_standards.md).

---

## 3. Memory and execution model (read before coding)

### 3.1 Two-stage translation (Intel + EPT)

```text
                    GUEST (Windows thinks this is real)
  CR3 ──► guest page tables ──► GPA (guest-physical frame)

                    HOST (hypervisor)
  EPTP ──► EPT walk (4 levels) ──► HPA (machine frame in RAM)

  Instruction fetch/load/store:
    GVA ──[guest PT]─► GPA ──[EPT]─► HPA
```

Without EPT, VMX still runs but guest physical == host physical (identity). **EPT** is what enables permission tricks discussed in [`10`](10_cheat_architectures.md) §5.3 — this tutorial explains *why* detectors moved beyond “hash the page once.”

### 3.2 Who runs when

```mermaid
flowchart TB
  subgraph ring3 [Ring 3]
    GAME[Fortnite / agent DLL]
  end
  subgraph ring0 [Ring 0]
    EAC[EasyAntiCheat_EOS.sys]
    NT[ntoskrnl / drivers]
  end
  subgraph ringm1 [Ring -1 VMX root]
    HV[Hyper-V and/or lab HV]
  end
  GAME --> NT
  EAC --> NT
  NT -->|VMRUN / guest mode| HV
  HV -->|VM-exit| EAC
```

On a **Hyper-V–enabled** Win11 desktop, Windows is often already a guest (or split across VTL0/VTL1). Your lab HV may be **L1**, **nested under L0**, or absent — baseline first.

### 3.3 AMD naming

| Intel | AMD |
|-------|-----|
| VMX, VMCS | SVM, VMCB |
| EPT | NPT (nested page tables) |
| `VMXON` / `VMLAUNCH` | `VMRUN` |
| `VMREAD` / `VMWRITE` | VMCB fields in memory |

Modules **M1–M3** below call out both; RVAs and errata differ by vendor.

---

## 4. Module curriculum (M0–M12)

### M0 — Prerequisites (1–2 days)

| Topic | Resource |
|-------|----------|
| Paging / CR3 | [`18_kernel_driver_reference.md`](18_kernel_driver_reference.md) |
| EAC driver session | [`01`](01_driver_load_and_init.md) · [`59`](59_driver_session_lifecycle.md) |
| Intel SDM Vol. 3C | Chapters 23–33 (VMX, VMCS, EPT) |
| AMD APM Vol. 2 | SVM + nested paging |

**RE exercise:** On pinned `.sys` / launcher, harvest strings: `virtual`, `hypervisor`, `VM`, `CPUID`, `Microsoft Hv` — [`Export-UnicodeStrings.ps1`](../../tools/Export-UnicodeStrings.ps1). Tag `[byte]` only with manifest SHA256.

### M1 — Enable virtualization on lab CPU (half day)

| Check | Intel | AMD |
|-------|-------|-----|
| Feature bit | `CPUID.1:ECX[5]` VMX | `CPUID.80000001:ECX[2]` SVM |
| Firmware | VT-x / SVM in BIOS | same |
| MSR lock | `IA32_FEATURE_CONTROL` (0x3A) | `VM_CR` / EFER.SVME |

**Windows gotcha:** `bcdedit` **`hypervisorlaunchtype`** `auto` means Microsoft hypervisor may load **before** your teaching driver. Document with `Get-HvPostureBaseline.ps1`.

**EAC gotcha:** Driver init includes **integrity / CI posture** probes [`61`](61_driver_loading_techniques.md) — orthogonal to HV tutorial but same launch window.

### M2 — VMCS / VMCB lifecycle (2–4 days)

**Intel sequence (per logical processor):**

1. `VMXON` region (4 KiB aligned, revision id from `IA32_VMX_BASIC`).
2. `VMCLEAR` → `VMPTRLD` on VMCS.
3. Fill **guest state**, **host state**, **execution controls** (pin-based, proc-based, entry/exit).
4. `VMLAUNCH` (first entry) or `VMRESUME`.
5. Guest runs until **#VMEXIT** → host RIP = your handler → emulate or adjust → `VMRESUME`.

**Minimal first intercept:** **CPUID** (exit reason 10) or **RDMSR** — log count; passthrough everything else.

**AMD:** allocate VMCB; set `intercepts` for CPUID; `VMRUN`; read `exitcode` from VMCB.

Code-shaped checklist: [`20`](20_hypervisor_reference.md) §2.

### M3 — Multi-core bring-up (1–2 days)

| Mistake | Symptom |
|---------|---------|
| VMXON on one core only | Random bugchecks under load |
| Shared VMCS across CPUs | Corruption |
| Wrong host stack on IPI | Exit handler on wrong stack |

Pattern: **per-CPU** `VMXON`, VMCS, host stack, EPT root; `KeIpiGenericCall` / affinity to initialize each core before guest resumes wide.

### M4 — EPT / NPT (1–2 weeks)

| Stage | Goal |
|-------|------|
| A | Identity map all GPA → HPA, 2 MiB pages where possible |
| B | Mark one GPA page **execute-only** → watch EPT violation exit |
| C | `INVEPT` after permission change (type 1 or 2 per SDM) |
| D | (Concept only) read vs exec **different HPAs** for same GPA — see [`10`](10_cheat_architectures.md) §5.3 |

**TLB rule:** guest PT shootdown ≠ EPT shootdown. Forgetting `INVEPT`/`INVVPID` → subtle memory bugs, not AC bans.

### M5 — Windows + Hyper-V baseline (ongoing)

| Setting | Where to read | Fortnite relevance |
|---------|---------------|-------------------|
| Hyper-V platform | Optional Features / `Get-HvPostureBaseline` | Launcher VM detect |
| **Core isolation / Memory integrity** | Windows Security | HVCI [`13`](13_fortnite_eac_detections_digest.md) DSE/HVCI row |
| VBS | DeviceGuard WMI | `error_missing_secure_core_feature` adjacent [`54`](54_launcher_game_error_compendium.md) |
| Credential Guard | Group Policy | nested L1 complexity `[inf]` |

Run **before** interpreting “hypervisor present” bit — Microsoft HV is **expected** on many FN PCs.

### M6 — Nested virtualization (optional, advanced)

```text
L0: bare metal OR firmware HV
L1: Hyper-V (Windows guest view)
L2: your teaching HV OR Hyper-V nested guest
L3: VMware inside nested guest (often blocked or unstable)
```

**Why anti-cheat cares:** leaf `0x40000000` may report **Microsoft Hv** while a **second** unauthorized HV still leaves MSR/topology/`vmcall` artifacts `[byte/inf]` per digest §2.1.

Lab: [`66_lab_vm_checklist.md`](66_lab_vm_checklist.md) — snapshots, no main Epic account.

### M7 — EAC / Fortnite layer map `[byte/inf]`

| Layer | Binary | HV-related behavior (corpus) |
|-------|--------|--------------------------------|
| **Launcher** | `…_EAC_EOS.exe` | **`error_virtual`**: CPUID, VM MAC OUI [`54`](54_launcher_game_error_compendium.md) |
| **Pre-game gates** | same | 62× `launcher_error.error_*` includes VM class [`40`](40_launcher_preflight_reversal.md) |
| **Agent** | `.dll` | In-game string `virtual` → flag family **`0x18`** [`57`](57_flag_family_workbook.md) |
| **Driver** | `.sys` | Digest: CPUID `0x40000000`, TSC skew, MSR latency, **`vmcall`** [`13`](13_fortnite_eac_detections_digest.md) §2.1 |
| **Service** | `.exe` | TPM/OS context; not primary HV plane [`35`](35_service_agent_ipc_and_telemetry.md) |
| **Server** | — | ML correlates sessions [`56`](56_server_side_detection_inference.md) `[inf]` |

**Reversal order:** static strings (`54`) → launcher preflight (`40`) → agent workers (`39`) → driver IOCTL + callbacks (`06`, `37`) → correlate timeline (`42`).

### M8 — Cheat tier placement (read-only)

| Tier | Doc | Notes |
|------|-----|-------|
| **E4** HV / kernel broker | [`31`](31_cheat_feature_detection_matrix.md) | Highest stealth cost [`10`](10_cheat_architectures.md) Part 5 |
| External DMA | [`25`](25_external_cheat_driver_matrix.md) | **PCIe/FPGA** — not VMX; same digest table row family different mechanism |
| Stack timelines | [`62`](62_driver_loading_for_external_internal_stacks.md) | Cheat driver load ≠ EAC L2 load |

### M9 — Study repos (offline hardware)

| Project | You learn |
|---------|-----------|
| SimpleVisor | Minimal VMX, per-CPU |
| HyperDbg | Debugger UX on exits |
| DdiMon | EPT monitor hooks |

Cited in [`10`](10_cheat_architectures.md) §5.6 — licenses apply; **not** for logged-in FN anti-cheat evasion.

### M10 — DFIR companion

- Driver lists + manual map [`60`](60_driver_load_traces_and_forensics.md)
- CodeIntegrity EVTX (HVCI)
- No single “cheat HV installed” reg key — **timeline** + baseline diff

### M11 — Timing & side channels (research ethics)

Historically: RDTSC around `CPUID`, MSR read latency, `vmcall` probing.

Corpus position ([`10`](10_cheat_architectures.md) §5.5): **timing alone** is disputed as a sole flag; **MSR/APIC/topology** and **server-side** correlation matter more `[inf]`.

**Lab method:** fixed-pin C loop, report **distribution** (median, p99), tag `[observed]`, never claim “undetectable.”

### M12 — Capstone

1. `manifest.txt` + `hv_baseline.txt` (two configurations).  
2. String diff launcher/agent for `virtual` / `hypervisor`.  
3. One driver string xref to a digest HV technique — or mark **R0x** in [`41`](41_reversal_research_backlog.md) if blocked without live run.  
4. `notes/` page, tags per [`68`](68_evidence_and_notes_standards.md).

---

## 5. Intel VMCS field tour (study map)

You rarely program all fields; this map tells you **where to look in SDM** when reversing a commercial HV or debugging your own.

| VMCS region | Examples | Typical use |
|-------------|----------|-------------|
| **Guest-state** | CR0/3/4, segment selectors, GDTR/IDTR, RIP, RSP, RFLAGS | Capture OS at `VMLAUNCH` |
| **Host-state** | Host CR3, RIP (exit handler), RSP, selectors | Where you land on exit |
| **VM-exit controls** | Save debug controls, MSR bitmap | What guest state is preserved |
| **VM-entry controls** | IA-32e mode guest | 64-bit guest entry |
| **Primary proc-based** | CPUID exiting, MSR bitmaps, secondary controls | **Intercept policy** |
| **Secondary proc-based** | Enable EPT, RDTSC exiting, enable VPID | EPT + timing |
| **Pin-based** | External interrupt exiting | Optional |
| **EPT pointer** | EPTP | Root of second-level tables |

**MSR bitmap:** when set, read/write to selected MSRs causes VM-exit instead of hardware — common for hiding or emulating `IA32_FEATURE_CONTROL`, `IA32_DEBUGCTL`, etc. Detectors compare **guest-visible** vs **bare-metal** distributions `[inf]`.

---

## 6. VM-exit reason catalog (Intel, partial)

| Reason (decimal) | Name | Teaching / AC note |
|------------------|------|---------------------|
| 10 | CPUID | Launcher `error_virtual` path |
| 12 | RDMSR | MSR latency probes |
| 13 | WRMSR | TSC adjust narratives |
| 18 | VMCALL | Digest lists **`vmcall`** [`13`](13_fortnite_eac_detections_digest.md) |
| 28 | CR access | Shadowing CR0/CR4 |
| 48 | EPT violation | Page-split / hook research |
| 55 | XSETBV | Less common in AC talk |

Full enum: Intel SDM Vol. 3C, Appendix C. Log **`EXIT_REASON`** + **`EXIT_QUALIFICATION`** + guest RIP on lab HV first.

---

## 7. CPUID leaf reference (HV / VM detection)

| Leaf | Subleaf | Field | Meaning |
|------|---------|-------|---------|
| 1 | 0 | ECX[31] | **Hypervisor present** (if set, guest may be virtualized) |
| 1 | 0 | ECX[5] | VMX available (Intel) |
| 0x40000000 | 0 | EBX–EDX | **Hypervisor vendor ID** (12 chars) e.g. `Microsoft Hv`, `VMwareVMware`, `KVMKVMKVM` |
| 0x40000001+ | — | hypervisor-specific | Hyper-V interface leaves when Microsoft vendor |
| 0x80000001 | — | ECX[2] | SVM available (AMD) |
| 0x8000000A | — | — | SVM revision (AMD) |

**Hyper-V on Windows:** bit 31 may be set **legitimately** — Fortnite may still run; **`error_virtual`** targets **forbidden VM environments** (brand, NIC, combined rules), not “any HV bit” [`54`](54_launcher_game_error_compendium.md).

**Research task:** document **your** machine’s leaves in `notes/cpuid_<date>.txt` — do not paste into git if tied to account identity.

---

## 8. MSR inventory (research & detection)

| MSR (hex) | Name | Why it appears in HV talk |
|-----------|------|---------------------------|
| 0x3A | IA32_FEATURE_CONTROL | VMX lock / enable outside SMX |
| 0x480+ | IA32_VMX_* | Capabilities, true controls |
| 0x10B | IA32_DEBUGCTL | LBR / BTF — leak narratives [`10`](10_cheat_architectures.md) §5.5 |
| 0x10F | IA32_PERF_GLOBAL_CTRL | PT-related research |
| 0x174 | IA32_SYSENTER_CS | guest/host mismatch checks |
| 0x1B | APIC_BASE | x2APIC topology `[inf]` |
| 0x3B | IA32_TSC_ADJUST | TSC compensation under HV |

**Method:** user-mode `rdmsr` often faults — probes run in **kernel** (EAC driver) or via **hypervisor intercept**. Reversal: find `__readmsr` / `rdmsr` in pinned `.sys` and MSR index constants.

---

## 9. Windows hypervisor stack (VTL sketch) `[inf]`

```text
  User apps (VTL0)
  ntoskrnl.exe (VTL0 guest kernel)
  securekernel.exe / CI (VTL1)  ← HVCI enforcement
  hypervisor (ring -1)
```

**HVCI:** kernel code integrity enforced with help from hypervisor — [`05`](05_historical_bypass_surface_kernel.md) DSE surface closed on many FN boxes. A **cheat HV** that fights HVCI is a different project than SimpleVisor on an old Win10 lab image.

**bcdedit / policy knobs** (document in baseline script output):

- `hypervisorlaunchtype` — `off` | `auto`
- DeviceGuard / VBS registry keys (see script WMI)

---

## 10. Extended lab workbook

| ID | Exercise | Expected output |
|----|----------|-----------------|
| L01 | Run `Get-HvPostureBaseline.ps1` twice (HV feature off/on) | Diff in optional feature + `systeminfo` |
| L02 | Leaf 1 ECX + `0x40000000` on host OS | Text log `[observed]` |
| L03 | Load lab HV on **offline** second PC | Exit count per second at idle |
| L04 | Enable CPUID exiting only | Every `CPUID` exits |
| L05 | Identity EPT map 4 GiB | Guest stable 30 min |
| L06 | One EPT execute-only page | Forced EPT violation |
| L07 | Procmon during FN launch (vault host) | No lesson HV — observe **EAC** `.sys` load only [`59`](59_driver_session_lifecycle.md) |
| L08 | Strings `error_virtual` on launcher | List in `notes/` `[byte]` if pinned |
| L09 | Compare VMware vs bare-metal MAC | OUI table from digest / `51` |
| L10 | Read [`10`](10_cheat_architectures.md) §5.3 paper diagram | Explain read vs exec GPA view in prose |
| L11 | `fltmc` + driverquery during session | [`60`](60_driver_load_traces_and_forensics.md) |
| L12 | Optional: WinDbg **local** kernel on **non-FN** HV lab | `error_kernel_debug` on FN — do not cross [`51`](51_anti_debug_and_environment_catalog.md) |

---

## 11. Bugcheck catalog (HV development)

| Code | Common HV cause |
|------|-----------------|
| 0x139 | KERNEL_SECURITY_CHECK_FAILURE — bad VMCS/EPT |
| 0x7E | SYSTEM_THREAD_EXCEPTION — exit handler bug |
| 0x1E | KMODE_EXCEPTION — guest state corrupt |
| 0x20001 | HYPERVISOR_ERROR (vendor-specific subcodes) |

Capture **!analyze -v** on lab machine only; zip dump stays local per [`68`](68_evidence_and_notes_standards.md).

---

## 12. Hypervisor vs DMA vs kernel driver (choose the right doc)

| Approach | Hardware needs | Primary corpus | EAC digest bucket |
|----------|----------------|----------------|-------------------|
| **VMX / SVM HV** | VT-x/SVM CPU | **69**, `20`, `10` §5 | HV/VM row [`13`](13_fortnite_eac_detections_digest.md) |
| **Kernel cheat .sys** | signed or BYOVD load | `61`, `25`, `62` | IOCTL, integrity, DRIVER_LIST |
| **DMA (FPGA)** | PCIe device | `02`, `25` DMA | DMA/PCIe row |
| **Type-2 VMware** | none extra | `66`, `51` | `error_virtual` |

Mixing terms (“DMA hypervisor”) in notes — define which bucket you mean.

---

## 13. Observable → mitigation economics (detector view) `[inf]`

| Observable | Cheat author goal | Detector response (corpus view) |
|------------|-------------------|----------------------------------|
| CPUID brand leaf | Hide or spoof | Launcher gate |
| TSC latency | Pass timing tests | Debated alone; distribution tests |
| MSR mismatches | Emulate bare metal | Kernel driver probes |
| Second HV | Full memory control | `vmcall`, nested anomalies |
| EPT split | Integrity bypass | Behavioral + server ML [`56`](56_server_side_detection_inference.md) |
| Bootkit HV | Pre-OS install | DFIR + attestation paths `[ext]` |

**Takeaway:** anti-cheat moved from “one cheap test” to **layered** gates + backend scoring — your research should log **which layer** fired (launcher vs agent vs driver).

---

## 14. Reversal playbook (HV strings → behavior)

1. **Pin** all PEs — [`34`](34_eac_reversal_master_playbook.md) §2.  
2. **Launcher** — xref `error_virtual`, `virtual`, `VMware`, `VirtualBox`, `hypervisor` [`40`](40_launcher_preflight_reversal.md).  
3. **Agent** — `REPORT_*` / `virtual` / game_error paths [`39`](39_agent_workers_reversal.md).  
4. **Driver** — CPUID implementation: inline asm vs helper; search `0x40000000`, `0x0D` (leaf 13), `vmcall`, `invept` [`06`](06_ioctl_handlers_full_walk.md) helpers `[inf]`.  
5. **Correlate** IOCTL bursts when flag `0x18` path runs [`42`](42_ioctl_to_agent_correlation.md).  
6. **Record** as R0x in [`41`](41_reversal_research_backlog.md) until `[byte]` proof.

---

## 15. INVEPT / INVVPID (when EPT is on)

| Instruction | Use |
|-------------|-----|
| **INVEPT** | Flush EPT-derived mappings after EPT entry change |
| **INVVPID** | Flush linear+combined mappings per VPID |

**VPID:** tag guest address-space generation — required for sane TLB behavior when using EPT. Teaching HV without VPID on multi-core guest OS → Heisenbugs.

---

## 16. Decision tree (what to read next)

```text
Implementation (VMCS, EPT code)?
  → 20_hypervisor_reference.md

Tutorial modules + lab book?
  → this doc §4 + §10

Why launcher blocked (VM)?
  → 54 error_virtual → 51 §4 → 66 lab VM setup

Cheat tier page-split theory?
  → 10 Part 5

Driver PCIe / FGPA?
  → 25 DMA — not §69

Reversing EAC HV checks?
  → §14 here → 40 → 06 → 37

Formal navigation?
  → 65_decision_trees.md §7 (HV branch)
```

---

## 17. Common pitfalls

| Pitfall | Why it hurts |
|---------|----------------|
| “Ring 1 hypervisor” | Means ring **-1** in practice |
| FN account on HV lab machine | `0x18`, deferred ban [`36`](36_reports_bans_and_enforcement.md) |
| Ignore Microsoft HV baseline | False cheat-HV conclusion |
| VMware for play | `error_virtual` |
| Single-sample TSC | Noise; need distribution |
| Publish EPT split howto | Out of corpus scope |
| Unpinned RVA from old `06` | Wrong handler [`68`](68_evidence_and_notes_standards.md) |

---

## 18. FAQ (inline)

**Q: Do I need a hypervisor to reverse EAC?**  
A: No. Static RE of `.sys`/launcher works without VMX. HV tutorial is for **virtualization literacy** and HV-tier cheat context.

**Q: Will Hyper-V block Fortnite?**  
A: Many configs run FN; **blocked VM environments** are not the same as “HV bit set” — see launcher keys [`54`](54_launcher_game_error_compendium.md).

**Q: SimpleVisor on same PC as Epic?**  
A: Treat as **contaminated** for fair FN testing; use disposable OS.

**Q: Where is `16_hypervisor_detection.md`?**  
A: Retired path — use **`20`**, **`51` §4**, **`69`**.

**Q: AMD-only lab?**  
A: Follow **M1–M4** with SVM/VMCB/NPT; detection ideas parallel digest HV row.

---

## 19. Glossary hooks → [`50`](50_master_glossary_and_taxonomy.md)

VMCS · VMCB · EPTP · GPA/HPA · VM-exit qualification · VPID · INVEPT · nested virt · type-1.5 · VTL0/VTL1 · `vmcall` · leaf `0x40000000`

---

## 20. Cross-links

| Doc | Role |
|-----|------|
| [`20_hypervisor_reference.md`](20_hypervisor_reference.md) | Code snippets |
| [`05_historical_bypass_surface_kernel.md`](05_historical_bypass_surface_kernel.md) §7 | HV stealth history |
| [`14_kernel_refs_matrix.md`](14_kernel_refs_matrix.md) | HV matrix row |
| [`65_decision_trees.md`](65_decision_trees.md) §9 | HV branch |
| [`tools/Get-HvPostureBaseline.ps1`](../../tools/Get-HvPostureBaseline.ps1) | Baseline |
| [`tools/Export-UnicodeStrings.ps1`](../../tools/Export-UnicodeStrings.ps1) | String harvest |
| [`70_ring0_hypervisor_bridge.md`](70_ring0_hypervisor_bridge.md) | Ring 0 `.sys` vs ring -1 root |

---

*Tag lab rows `HvBaseline` / `CpuidNotes` in [`notes/README.md`](../../notes/README.md). Stepping-specific VMX errata: Intel / AMD revision guides.*