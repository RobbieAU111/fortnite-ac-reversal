# Hypervisor master compendium (Fortnite EAC research)

**Largest HV/VM reference in this repo** — architecture, CPU vendor manuals (summarized), Microsoft Hyper-V TLFS, cheat-tier context, EAC touchpoints, labs, and bibliography. Tutorial paths: [`69`](69_ring_minus1_hypervisor_tutorial.md) (ring -1) · [`70`](70_ring0_hypervisor_bridge.md) (ring 0 `.sys`) · **Reversal sprint:** [`72`](72_eac_hv_vm_detection_reversal.md).

**Evidence tags:** `[byte]` pinned PE · `[observed]` your lab · `[inf]` structural/community · `[ext]` public specs/vendor docs.

---

## Table of contents

1. [Document map](#1-document-map)  
2. [Privilege & type model](#2-privilege--type-model)  
3. [Intel VMX operation](#3-intel-vmx-operation)  
4. [AMD SVM operation](#4-amd-svm-operation)  
5. [CPUID & Microsoft TLFS](#5-cpuid--microsoft-tlfs)  
6. [Nested virtualization](#6-nested-virtualization)  
7. [EPT / NPT reference](#7-ept--npt-reference)  
8. [VM-exit reason tables](#8-vm-exit-reason-tables)  
9. [MSR & timing observables](#9-msr--timing-observables)  
10. [Windows Hyper-V + VBS stack](#10-windows-hyper-v--vbs-stack)  
11. [Fortnite EAC HV/VM pipeline](#11-fortnite-eac-hvvm-pipeline)  
12. [Cheat hypervisor tiers](#12-cheat-hypervisor-tiers)  
13. [DMA vs hypervisor](#13-dma-vs-hypervisor)  
14. [DFIR & host artifacts](#14-dfir--host-artifacts)  
15. [Lab & tooling](#15-lab--tooling)  
16. [WinDbg & dynamic hints](#16-windbg--dynamic-hints-ext)  
17. [Research bibliography](#17-research-bibliography-ext)  
18. [Open research (R15–R24)](#18-open-research-r15r24)  
19. [FAQ](#19-faq)  

---

## 1. Document map

| Need | Doc |
|------|-----|
| Learn VMX step-by-step | [`69`](69_ring_minus1_hypervisor_tutorial.md) |
| Ring 0 driver vs ring -1 root | [`70`](70_ring0_hypervisor_bridge.md) |
| Code snippets (VMCS, EPT) | [`20`](20_hypervisor_reference.md) |
| EAC pin RE sprint | [`72`](72_eac_hv_vm_detection_reversal.md) |
| Cheat EPT economics | [`10`](10_cheat_architectures.md) Part 5 |
| Launcher strings | [`54`](54_launcher_game_error_compendium.md) |
| Flag `0x18` | [`57`](57_flag_family_workbook.md) |
| VM lab hygiene | [`66`](66_lab_vm_checklist.md) |

---

## 2. Privilege & type model

### 2.1 Rings and VTL

| Level | Name | Examples |
|-------|------|----------|
| 3 | User | Fortnite, EAC agent, launcher |
| 0 | Kernel | `EasyAntiCheat_EOS.sys`, `ntoskrnl.exe`, cheat/HV `.sys` |
| -1 | VMX root / SVM host | Hyper-V, lab exit handler |
| -2 | SMM | Firmware |
| VTL1 | Secure kernel guest | HVCI path `[inf]` |

### 2.2 Hypervisor taxonomy

| Class | Description | FN launcher typical |
|-------|-------------|---------------------|
| **Microsoft platform HV** | Hyper-V + VBS for core isolation | Allowed on many hosts |
| **Type-2 VM app** | VMware, VirtualBox | **`error_virtual`** class |
| **Type-1 / 1.5 cheat HV** | Thin VMX under or alongside Windows | Driver/agent/server `[inf]` |
| **Cloud / enterprise VM** | AVD, Citrix (not catalogued here) | Case-by-case |

Colloquial **“ring 0 hypervisor”** = **kernel driver implementing VMX** — see [`70`](70_ring0_hypervisor_bridge.md).

---

## 3. Intel VMX operation

`[ext]` Intel SDM Vol. 3C (2024): chapters 23–33, Appendix B (VMCS encoding), Appendix C (exit reasons).

### 3.1 Enable path

1. `CPUID.01H:ECX.VMX[bit 5]`  
2. `IA32_FEATURE_CONTROL` (MSR `0x3A`) — lock, enable VMX outside SMX  
3. `CR4.VMXE[bit 13]`  
4. Allocate **VMXON** region (4 KiB, revision id from `IA32_VMX_BASIC`)  
5. `VMXON` → **VMCS** `VMCLEAR`/`VMPTRLD` → guest/host state → `VMLAUNCH`/`VMRESUME`

### 3.2 VMCS regions (study map)

| Region | Role |
|--------|------|
| Guest-state | Saved on exit; loaded on entry |
| Host-state | Host RSP/RIP/CR3 on exit |
| VM-execution controls | What causes exits (CPUID, MSR bitmap, EPT, RDTSC…) |
| VM-exit controls | How exit saves state |
| VM-entry controls | How entry loads state |
| VM-exit information | **Read** exit reason, qualification, guest physical addr |

See also [`69`](69_ring_minus1_hypervisor_tutorial.md) §5 · [`20`](20_hypervisor_reference.md) §2.

### 3.3 Non-root vs root

Guest (Windows) runs in **VMX non-root** — still ring 0/3 semantics inside guest. On #VMEXIT, CPU loads **host state** = **root** at ring -1.

### 3.4 Instructions that matter for detection

| Instr | Note |
|-------|------|
| `VMXON`/`VMXOFF` | Enable/disable VMX per logical processor |
| `VMPTRLD`/`VMPTRST`/`VMCLEAR` | VMCS lifetime |
| `VMREAD`/`VMWRITE` | VMCS field access |
| `VMLAUNCH`/`VMRESUME` | Enter guest |
| `INVEPT`/`INVVPID` | TLB after EPT/VPID change |
| `VMCALL` | Hypercall — **digest cites** EAC interest [`13`](13_fortnite_eac_detections_digest.md) |
| `CPUID` | Often intercepted |

---

## 4. AMD SVM operation

`[ext]` AMD APM Vol. 2 — SVM.

| Intel | AMD |
|-------|-----|
| VMXON | `EFER.SVME` + `VMRUN` |
| VMCS | **VMCB** |
| EPT | **NPT** |
| #VMEXIT | Read VMCB `exitcode` |

Lab on Ryzen: same **detection story** at EAC layer (CPUID, MSRs, driver list); implementation differs [`20`](20_hypervisor_reference.md) §7.

---

## 5. CPUID & Microsoft TLFS

### 5.1 Standard discovery

| Input | Output | Meaning |
|-------|--------|---------|
| `CPUID.01H` | `ECX[31]` | Hypervisor **present** (if 1) |
| `CPUID.01H` | `ECX[5]` | VMX available (Intel) |
| `CPUID.40000000H` | EAX max leaf; EBX:EDX | **12-char vendor ID** |
| `CPUID.40000001H` | EAX | **Interface signature** (Microsoft: `Hv#1`) |

Microsoft recommends compatibility decisions on **0x40000001**, not vendor string alone `[ext]` [Hyper-V TLFS](https://learn.microsoft.com/en-us/virtualization/hyper-v-on-windows/tlfs/feature-discovery).

### 5.2 Microsoft vendor leaf `0x40000000`

| Register | Value (Microsoft) |
|----------|-------------------|
| EBX | `0x7263694D` ("Micr") |
| ECX | `0x666F736F` ("osof") |
| EDX | `0x76482074` ("t Hv") |
| EAX | Max hypervisor leaf (≥ `0x40000005` on MS hypervisors) |

`HviIsHypervisorVendorMicrosoft` in `ntoskrnl` compares vendor string `[ext]`.

### 5.3 Selected Microsoft leaves (nested / features)

| Leaf | Purpose `[ext]` |
|------|-----------------|
| `0x40000002` | Hypervisor system identity (build/version) |
| `0x40000003` | Feature identification (privilege-dependent) |
| `0x40000004` | Implementation recommendations |
| `0x40000005` | Implementation limits |
| `0x40000009` | **Nested hypervisor** features (guest L1 HV) |
| `0x4000000A` | Nested virt feature flags (`HV_HYPERVISOR_NESTED_VIRT_FEATURES`) |

Bit **12** on leaf `0x40000004` (per TLFS): partition may be **nested inside** another Hyper-V partition — critical for **L1/L2** interpretation [`69`](69_ring_minus1_hypervisor_tutorial.md) M6.

### 5.4 Common vendor strings (diagnostic `[ext]`)

| EBX:ECX:EDX chars | Platform |
|-------------------|----------|
| Microsoft Hv | Hyper-V |
| VMwareVMware | VMware |
| KVMKVMKVM | KVM |
| VBoxVBoxVBox | VirtualBox |
| XenVMMXenVMM | Xen |
| prl hyperv | Parallels |
| TCGTCGTCGTCG | QEMU (TCG) |

**EAC:** launcher **`error_virtual`** tied to **forbidden VM environment**, not merely seeing `Microsoft Hv` [`54`](54_launcher_game_error_compendium.md).

### 5.5 Leaf 7 (structured features)

`DriverEntry` cites **CPUID leaf 7** [`01`](01_driver_load_and_init.md) — sub-leaf 0 EBX/ECX/EDX feature bits (AVX512, SGX, etc.) for **environment fingerprint**, not only HV.

---

## 6. Nested virtualization

`[ext]` Microsoft nested virt terminology:

| Term | Meaning |
|------|---------|
| **L0** | Hyper-V on physical hardware |
| **L1 root** | Host Windows (when not in nested guest scenario) |
| **L1 hypervisor** | Nested HV inside a VM |
| **L2** | Guest of nested HV |

Nested virtualization is **not supported in the Windows root partition** as an L1 hypervisor host in the same sense as inside a VM — plan labs per [`66`](66_lab_vm_checklist.md).

**Enlightened VMCS** (TLFS bit on `0x40000004`) reduces overhead for **L1** hypervisors running on Hyper-V.

---

## 7. EPT / NPT reference

### 7.1 Walk

**GVA → (guest PT) → GPA → (EPT/NPT) → HPA**

### 7.2 EPT entry permissions (Intel, conceptual)

| Bit intent | Effect |
|------------|--------|
| Read | Guest read to GPA allowed |
| Write | Guest write allowed |
| Execute | Guest instruction fetch allowed |

**Page-split trick** ([`10`](10_cheat_architectures.md) §5.3): different **HPA** or permissions for read vs execute on **same GPA** — integrity scan vs execution.

### 7.3 Shootdown

After changing EPT entries: **`INVEPT`** (types 1/2 per SDM). With **VPID**: **`INVVPID`**. Missing shootdown → guest bugcheck, not AC signal.

### 7.4 EPT violation exit

Exit reason **48** — read `GUEST_PHYSICAL_ADDRESS`, `EXIT_QUALIFICATION` for read/write/execute fault direction [`69`](69_ring_minus1_hypervisor_tutorial.md) §6.

---

## 8. VM-exit reason tables

`[ext]` Intel Appendix C (abridged — see SDM for full list & VM-entry failures).

| Reason | Name | AC / lab relevance |
|--------|------|-------------------|
| 0 | Exception/NMI | Debug |
| 10 | CPUID | Launcher / driver |
| 12 | HLT | Rare |
| 13 | INVD | Dangerous in guest |
| 16 | RDTSC | Timing research |
| 18 | **VMCALL** | Digest driver row |
| 28 | CR access | CR0/CR4 virtualization |
| 30 | I/O | Device emulation |
| 31 | RDMSR | MSR latency |
| 32 | WRMSR | TSC adjust |
| 48 | **EPT violation** | Hooks / page split |
| 49 | EPT misconfig | Dev bug |
| 55 | XSETBV | AVX state |

**VM-exit information fields:** exit reason (32-bit), exit qualification, guest-linear address, guest-physical address (EPT) `[ext]` SDM §25.9.

---

## 9. MSR & timing observables

### 9.1 MSR list (research)

| MSR | Role |
|-----|------|
| `0x3A` | Feature control / VMX lock |
| `0x480–` | VMX capability MSRs |
| `0x10B` | DEBUGCTL (LBR) — leak discussions [`10`](10_cheat_architectures.md) |
| `0x10F` | Perf global (PT-related) |
| `0x3B` | TSC_ADJUST |
| `0x1B` | APIC_BASE |

### 9.2 Timing

| Technique | Corpus |
|-----------|--------|
| RDTSC before/after CPUID | Disputed solo signal [`10`](10_cheat_architectures.md) |
| MSR read latency | Still cited `[inf]` |
| APIC ID / x2APIC topology | Topology inconsistency |

Always log **distributions** on pinned hardware, not one sample [`69`](69_ring_minus1_hypervisor_tutorial.md) M11.

---

## 10. Windows Hyper-V + VBS stack

### 10.1 Ring-0 modules (examples `[inf]`)

`hvloader.sys`, `hvservice.sys`, `winhv.sys`, `vid.sys`, `vmbus.sys` — use:

```powershell
.\tools\Export-HypervisorDiscovery.ps1 -IncludeDriverNames
```

### 10.2 VBS / HVCI

- **Memory integrity** → kernel code integrity with hypervisor help  
- EAC **DriverEntry** reads VBS/HVCI [`01`](01_driver_load_and_init.md)  
- Launcher **`error_missing_secure_core_feature`** adjacent policy [`54`](54_launcher_game_error_compendium.md)

### 10.3 bcdedit

`hypervisorlaunchtype` — `Off` | `Auto` — affects whether Microsoft HV loads early (baseline script captures).

---

## 11. Fortnite EAC HV/VM pipeline

### 11.1 Layer table

| Phase | Component | HV/VM |
|-------|-----------|-------|
| Pre-game | Launcher | **`error_virtual`** — CPUID + MAC OUIs `[byte]` |
| Init | `.sys` DriverEntry | **CPUID 7, `0x40000000..3`**, VBS/HVCI `[byte]` |
| Session | Driver | **TSC, MSR latency, `vmcall`** digest `[byte/inf]` |
| Session | Agent | **`virtual` / `0x18`** `[byte/inf]` |
| Session | `env_worker` | MAC/SMBIOS drift |
| Backend | Server | ML `[inf]` [`56`](56_server_side_detection_inference.md) |

### 11.2 Error → flag map

| User-facing | Flag / family |
|-------------|---------------|
| `launcher_error.error_virtual` | pre-game block |
| `game_error.error_virtual` | in-game |
| Agent `virtual` | **`0x18`** [`57`](57_flag_family_workbook.md) |

### 11.3 What EAC is **not** (common confusion)

| Myth | Reality |
|------|---------|
| Local file says `banned` for VM | No — server-side [`36`](36_reports_bans_and_enforcement.md) |
| Microsoft HV = instant `error_virtual` | Not on digest reading |
| HV = DMA | Different digest rows [`13`](13_fortnite_eac_detections_digest.md) |

Full RE sprint: **[`72`](72_eac_hv_vm_detection_reversal.md)**.

---

## 12. Cheat hypervisor tiers

Summarized from [`10`](10_cheat_architectures.md) Part 5 — **detection economics**:

| Stage | Mechanism |
|-------|-----------|
| Install | Boot driver / BYOVD / UEFI |
| Stealth | EPT page split, CPUID filter, MSR emulate |
| EAC response | Driver list, vmcall, integrity, **suspicious** + server ML |

**Public learning code:** SimpleVisor, HyperDbg, DdiMon — offline only [`69`](69_ring_minus1_hypervisor_tutorial.md) M9.

**Install paths (§5.7):** boot-start (visible in driver list) vs BYOVD late VMXON vs UEFI (pre-OS).

---

## 13. DMA vs hypervisor

| | HV / VMX | DMA (FPGA) |
|---|----------|------------|
| Digest row | HV/VM | DMA/PCIe |
| Ring | -1 / 0 driver | Hardware device |
| Docs | **71**, `69`, `70` | [`02`](02_physical_memory_paths.md), [`25`](25_external_cheat_driver_matrix.md) |
| IOMMU | VT-d related to **blocking** DMA | `[inf]` |

Do not mix R15–R24 HV backlog with DMA RE.

---

## 14. DFIR & host artifacts

| Artifact | HV relevance |
|----------|--------------|
| `driverquery` / WDF | `hv_*`, unknown VMX driver |
| CodeIntegrity EVTX | HVCI load |
| `ErrRpt_*` | Last driver VA — not HV-specific [`48`](48_errrpt_registry_reference.md) |
| Prefetch | Launcher/service |
| No universal “cheat HV” registry | Timeline only [`60`](60_driver_load_traces_and_forensics.md) |

---

## 15. Lab & tooling

### 15.1 Scripts

```powershell
.\tools\Get-HvPostureBaseline.ps1 -OutFile notes\pins\<date>\hv_baseline.txt
.\tools\Export-HypervisorDiscovery.ps1 -IncludeDriverNames -OutFile notes\pins\<date>\hv_discovery.txt
.\tools\Export-UnicodeStrings.ps1 -Path <vault_EAC.sys> -OutFile notes\pins\<date>\eac_strings.txt
```

### 15.2 Lab IDs

| Set | IDs | Doc |
|-----|-----|-----|
| General HV | L01–L12 | [`69`](69_ring_minus1_hypervisor_tutorial.md) §10 |
| Ring 0 focus | R0-L01–R0-L06 | [`70`](70_ring0_hypervisor_bridge.md) |
| EAC dynamic | D01–D08 | [`72`](72_eac_hv_vm_detection_reversal.md) §4 |

### 15.3 Notes

`HvBaseline` row + optional `notes/eac_hv/` template [`72`](72_eac_hv_vm_detection_reversal.md) §8 · [`notes/README.md`](../../notes/README.md).

---

## 16. WinDbg & dynamic hints `[ext]`

Use on **offline** or **non-FN** VMs — kernel debug on FN host risks launcher fail [`51`](51_anti_debug_and_environment_catalog.md).

| Task | Hint |
|------|------|
| Break DriverEntry | `sxe ld EasyAntiCheat_EOS.sys` (when load policy allows) |
| Find CPUID | search debugger commands on nt or EAC module for `cpuid` pattern in disasm |
| VMX on CPU | `!pcr` per processor; hypervisor presence changes stack |

Document offsets only with pin — no universal RVAs here.

---

## 17. Research bibliography `[ext]`

| Resource | Topic |
|----------|--------|
| [Intel SDM Vol 3C](https://www.intel.com/content/www/us/en/content-details/825749/) | VMX, VMCS, EPT, exits |
| [AMD APM](https://www.amd.com/en/search?search=APM) | SVM, NPT |
| [Hyper-V TLFS](https://learn.microsoft.com/en-us/virtualization/hyper-v-on-windows/tlfs/) | CPUID leaves, nested virt |
| [Geoff Chappell — Hvi*](https://www.geoffchappell.com/studies/windows/km/ntoskrnl/api/hvilib/) | Windows HV interface usage |
| SimpleVisor / HyperDbg / DdiMon repos | Teaching implementations |
| [`10`](10_cheat_architectures.md) | EAC cheat tier + BYOVD |
| secret.club HV introspection (linked in `05`) | Research ethics |

---

## 18. Open research (R15–R24)

Tracked in [`41`](41_reversal_research_backlog.md) — summary:

| ID | Goal |
|----|------|
| R15 | DriverEntry CPUID block disasm |
| R16 | VMX instruction sites in `.sys` |
| R17 | `error_virtual` probe RVAs |
| R18 | Agent `virtual` → opcode |
| R19 | MAC OUI table location |
| R20 | Init vs periodic HV checks |
| R21 | Nested virt leaf usage |
| R22 | HV vs DMA disambiguation |
| R23 | pbrules VM tool rules |
| R24 | Telemetry event names |

---

## 19. FAQ

**Where do I start?**  
Read §11 → run §15 scripts → open [`72`](72_eac_hv_vm_detection_reversal.md) for your pin.

**Is this enough to bypass EAC HV checks?**  
No. This repo documents **surfaces and reversal** for research.

**Ring 0 vs ring -1 vs ring 1?**  
[`70`](70_ring0_hypervisor_bridge.md) + [`69`](69_ring_minus1_hypervisor_tutorial.md) §1.

**FN on Hyper-V host?**  
Common; baseline before lab conclusions §5.2.

**.vmware.cn guests?**  
Treat as Type-2 VM — expect launcher VM class §2.2.

**How big is VM-exit table?**  
Full Appendix C has 60+ basic reasons — §8 lists high-value subset; SDM is authoritative `[ext]`.

---

---

## Appendix A — Intel basic VM-exit reasons (extended) `[ext]`

Subset of Appendix C (Vol. 3C). Decimal **basic exit reason** = bits 15:0 of VMCS exit reason.

| # | Name |
|---|------|
| 0 | Exception or NMI |
| 1 | External interrupt |
| 2 | Triple fault |
| 3 | INIT |
| 4 | SIPI |
| 5 | I/O SMI |
| 6 | Other SMI |
| 7 | Interrupt window |
| 8 | NMI window |
| 9 | Task switch |
| 10 | CPUID |
| 11 | GETSEC |
| 12 | HLT |
| 13 | INVD |
| 14 | INVLPG |
| 15 | RDPMC |
| 16 | RDTSC |
| 17 | RSM |
| 18 | VMCALL |
| 19 | VMCLEAR |
| 20 | VMLAUNCH |
| 21 | VMPTRLD |
| 22 | VMPTRST |
| 23 | VMREAD |
| 24 | VMRESUME |
| 25 | VMWRITE |
| 26 | VMXOFF |
| 27 | VMXON |
| 28 | CR access |
| 29 | DR access |
| 30 | I/O instruction |
| 31 | RDMSR |
| 32 | WRMSR |
| 33 | VM-entry failure (guest state) |
| 34 | VM-entry failure (MSR load) |
| 36 | VM-entry failure (machine check) |
| 37 | MONITOR |
| 38 | MWAIT |
| 39 | MONITOR shutdown |
| 40 | MWAIT shutdown |
| 41 | PAUSE |
| 48 | EPT violation |
| 49 | EPT misconfiguration |
| 50 | INVEPT |
| 51 | RDTSCP |
| 52 | VMX-preemption timer |
| 53 | INVVPID |
| 55 | XSETBV |

## Appendix B — VM NIC OUIs (diagnostic `[ext]`)

Not exhaustive — launcher may use **updated** internal table.

| Prefix | Often associated with |
|--------|------------------------|
| `00:05:69` | VMware |
| `00:0C:29` | VMware |
| `00:1C:14` | VMware |
| `00:50:56` | VMware |
| `08:00:27` | VirtualBox |
| `00:15:5D` | Hyper-V (dynamic MAC pool) |
| `00:16:3E` | Xen |

Correlate with **permanent** vs **current** MAC in `env_worker` [`52`](52_hwid_collection_layer_map.md).

## Appendix C — Hyper-V hypercall sketch `[ext]`

Guest **VMCALL** with hypercall input value (RAX) and conventions per TLFS. Used by enlightened Windows guests — **unauthorized** `vmcall` patterns from cheat drivers are a separate detection axis from legitimate `Hv#1` traffic [`13`](13_fortnite_eac_detections_digest.md).

## Appendix D — EAC driver init checklist (from corpus `[byte]`)

From [`01`](01_driver_load_and_init.md) — environment query block includes:

- VBS / HVCI state  
- Test-signing boot flag  
- Kernel debugger (`KdDebuggerEnabled`, `KdDebuggerNotPresent`)  
- Secure Boot (UEFI variable read)  
- **CPUID leaf 7** and **leaves `0x40000000` through `0x40000003`**

Reversal goal **R15**: single function graph for items 3–5 on your pin.

## Appendix E — Reading order (multi-day)

| Day | Focus |
|-----|--------|
| 1 | §2–§5 + scripts §15 |
| 2 | [`69`](69_ring_minus1_hypervisor_tutorial.md) M0–M4 |
| 3 | [`70`](70_ring0_hypervisor_bridge.md) + §10 Windows stack |
| 4 | [`72`](72_eac_hv_vm_detection_reversal.md) static on vault |
| 5 | [`66`](66_lab_vm_checklist.md) D01–D03 only (throwaway) |
| 6 | [`10`](10_cheat_architectures.md) Part 5 economics |
| 7 | Close one R15–R20 row in `notes/` |

---

*Maintenance: new HV facts → one canonical doc (`71` or `72`), tag evidence, add R-row closure in `41`, link from [`63`](63_help_hub_everything.md) §1.*