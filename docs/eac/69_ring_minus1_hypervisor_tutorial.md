# Ring -1 hypervisor tutorial (research track)

Pedagogical path for **x86 virtualization** in the Fortnite EAC-EOS context: privilege rings, how Windows already uses a hypervisor, what **`error_virtual`** / flag **`0x18`** measure, and how to study HV without confusing **lab VMs** with **cheat hypervisors**. Implementation detail: companion [`20_hypervisor_reference.md`](20_hypervisor_reference.md). Detection economics: [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 5.

**Hub:** [`63_help_hub_everything.md`](63_help_hub_everything.md) · **Environment catalog:** [`51`](51_anti_debug_and_environment_catalog.md) · **Matrix:** [`31`](31_cheat_feature_detection_matrix.md) row **E4** / **VM / HV lab**

---

## 1. Ring terminology (fix “ring 1 hypervisor”)

On modern Windows x64 the **numeric rings 1–2 are not used** for normal kernel/user code. When forums say “ring 1 hypervisor” they usually mean one of:

| Term (colloquial) | Correct model | Who runs there |
|-------------------|---------------|----------------|
| **Ring 3** | User mode | Game, EAC agent DLL, launcher |
| **Ring 0** | Kernel mode | `EasyAntiCheat_EOS.sys`, `ntoskrnl.exe` |
| **Ring -1** | VMX root / SVM host | Hyper-V, KVM host, **thin cheat HV** `[inf]` |
| **Ring -2** | SMM (System Management Mode) | Firmware; see [`10`](10_cheat_architectures.md) Part 6 |
| **VTL1** | Secure kernel (HVCI path) | Not a “ring” — isolation via hypervisor | `[inf]` |

**Type-1 vs type-1.5 (cheat context):**

- **Type-1:** Hypervisor owns the hardware; OS is a guest (bare-metal ESXi, some bootkits).
- **Type-1.5 / blue pill:** OS **thought** it was on metal; a driver later enabled VMX and “virtualized” the running kernel — common in research and in commercial cheat HV narratives `[inf]`.
- **Type-2:** OS hosts a VM app (VMware Workstation, VirtualBox) — Fortnite launcher often blocks this outright via **`error_virtual`**.

This tutorial focuses on **Ring -1 concepts** and **detection/reversal**, not shipping a live-Fortnite bypass HV.

---

## 2. Learning outcomes

After the modules below you should be able to:

1. Draw **guest vs host** on a diagram including **EPT** (second-level translation).
2. Explain why **Hyper-V on** changes CPUID baseline before you accuse a machine of a “cheat HV”.
3. List **five** observables EAC/layers use for VM/HV (`51` §4, digest [`13`](13_fortnite_eac_detections_digest.md) HV row).
4. Separate **educational** projects (SimpleVisor, HyperDbg) from **EAC tier E4** in [`31`](31_cheat_feature_detection_matrix.md).
5. Log a **`HvBaseline`** row in `notes/` using [`Get-HvPostureBaseline.ps1`](../../tools/Get-HvPostureBaseline.ps1).

---

## 3. Module curriculum

### M0 — Prerequisites (1–2 days)

| Topic | Resource / action |
|-------|-------------------|
| Paging | [`18_kernel_driver_reference.md`](18_kernel_driver_reference.md) address-space section |
| Driver load | [`01`](01_driver_load_and_init.md) · [`59`](59_driver_session_lifecycle.md) |
| Intel SDM Vol. 3C | VMX chapter — VMCS field groups (read-only for now) |
| AMD APM Vol. 2 | SVM / VMCB skim if on Ryzen lab |

**Exercise:** In IDA on **your** pinned `.sys`, xref strings `virtual`, `hypervisor`, `cpuid` — tag `[byte]` in `notes/` only after SHA256 in manifest.

### M1 — CPU virtualization API (half day)

**Intel:** `CPUID.1:ECX[5]` VMX; `IA32_FEATURE_CONTROL` lock/enable; `VMXON` → VMCS → `VMLAUNCH` / `#VMEXIT` → `VMRESUME`.

**AMD:** `CPUID.80000001:ECX[2]` SVM; `EFER.SVME`; `VMRUN` / `#VMEXIT`.

Copy-paste checklist lives in [`20`](20_hypervisor_reference.md) §2. Do **not** skip **per-CPU** bring-up — single-core HV on a 8-core box is a common student bug.

### M2 — First exit handler (2–3 days)

Goal: one intercept you understand end-to-end (usually **CPUID** or **CR access**), everything else pass-through.

| Step | Success criterion |
|------|-------------------|
| Load driver on **lab** PC only | `DbgPrint` on exit reason |
| Guest still boots | No bugcheck 0x139 early |
| Count exits/sec at idle | Baseline for timing discussion |

**EAC link:** Launcher **`error_virtual`** includes **CPUID hypervisor bit** and vendor leaf `0x40000000` `[byte/inf]` — your teaching HV must **not** be the machine you use for legit Fortnite if you expose those leaves.

### M3 — EPT / NPT (1 week)

Concept: **GVA → GPA (guest tables) → HPA (EPT)**. Permissions R/W/X per GPA page. Violations → VM-exit.

| Primitive | Research use | AC angle |
|-----------|--------------|----------|
| Identity EPT map | Stability | Low signal if nested under Hyper-V |
| Split permissions | Teach **why** page-splitting exists | [`10`](10_cheat_architectures.md) §5.3 — detection is **not** “read the wrong bytes once” |
| `INVEPT` / shootdown | Correctness | Bugs = bugcheck, not ban |

Start with **EPT disabled** per [`20`](20_hypervisor_reference.md) §2; enable after exits stable.

### M4 — Windows as guest (2+ weeks) `[inf]`

Realistic Windows desktops often run **under Hyper-V** already:

| Feature | Effect on lab |
|---------|----------------|
| VBS / Memory integrity | HVCI, CI in VTL1 |
| Credential Guard | L2 nested complexity |
| **Core isolation** | “Hypervisor present” bit may be **Microsoft**, not your lab HV |

Read posture with:

```powershell
.\tools\Get-HvPostureBaseline.ps1 -OutFile notes\pins\<date>\hv_baseline.txt
```

**Fortnite:** [`61`](61_driver_loading_techniques.md) — EAC driver probes signing/VBS posture at init; unrelated HV tutorial code still **combines** with environment checks in [`51`](51_anti_debug_and_environment_catalog.md).

### M5 — Nested virtualization (optional)

Run your teaching HV **inside** Hyper-V enabled host. Needed to understand **L0/L1/L2** CPUID and why “hide HV bit” is a research ethics minefield on anti-cheat titles.

**Lab only.** [`66_lab_vm_checklist.md`](66_lab_vm_checklist.md) — use disposable snapshots.

### M6 — Observables vs EAC `[byte/inf]`

| Observable | Where documented | Launcher / flag |
|------------|------------------|-----------------|
| `CPUID.1` ECX bit 31 | [`51`](51_anti_debug_and_environment_catalog.md) §4 | `error_virtual` |
| Leaf `0x40000000` vendor string | [`20`](20_hypervisor_reference.md) §4 | VM brand strings in digest |
| TSC / `CPUID` latency | Historical; disputed as solo signal | [`10`](10_cheat_architectures.md) §5.5 |
| MSR leaks (`IA32_DEBUGCTL`, TSC adjust) | MSR research | agent/driver `[inf]` |
| MAC OUIs for VM NICs | `env_worker` | `error_virtual` |
| Unauthorized **second** HV | Driver rules `[inf]` | flag `0x18` workbook [`57`](57_flag_family_workbook.md) |

**Reversal task:** correlate **dynamic** CPUID path in launcher (`40`) with static strings `error_virtual` (`54`).

### M7 — Cheat architecture placement (read-only)

| Tier | Doc | Your job in this repo |
|------|-----|------------------------|
| E4 kernel / HV broker | [`31`](31_cheat_feature_detection_matrix.md) | Document surfaces; ladder test in [`ARCHITECTURE.md`](../ARCHITECTURE.md) §5 |
| External + DMA | [`25`](25_external_cheat_driver_matrix.md) §Hypervisor/DMA | Physical read — different HW path than VMX |
| HV + driver load | [`62`](62_driver_loading_for_external_internal_stacks.md) | Stack timelines |

Do **not** conflate **VMware for RE** with **EPT stealth** — different docs, different launcher outcomes.

### M8 — Public study projects (offline)

| Project | Teaches |
|---------|---------|
| **SimpleVisor** | Minimal VMX, commented |
| **HyperDbg** | VMX debugging UX |
| **DdiMon** | EPT hook monitor pattern |

Use **separate hardware** or VMs; respect each license. Corpus cites these in [`10`](10_cheat_architectures.md) §5.6 — not endorsements for online play.

### M9 — DFIR / “was HV involved?”

Not ring -1 RE, but often asked together:

- Boot driver list vs manual map [`60`](60_driver_load_traces_and_forensics.md)
- **HVCI** events in CodeIntegrity EVTX
- No universal “cheat HV registry key” — build a **timeline** from traces + baseline script

### M10 — Capstone (pinned lab)

1. `manifest.txt` with `.sys` SHA256  
2. `hv_baseline.txt` before/after **one** controlled change (e.g. enable Windows Sandbox, toggle Hyper-V feature)  
3. One-page `notes/` summary: which observables changed, tags `[observed]`  
4. Optional: compare launcher string set for `virtual` on two baselines (static only, no live ban account)

---

## 4. Decision tree (what to read next)

```text
Need implementation steps (VMCS, EPT)?
  → 20_hypervisor_reference.md

Need why EAC cares / launcher keys?
  → 51 §4 → 54 error_virtual → 13 digest HV row

Need cheat-tier economics (page split, ML)?
  → 10 Part 5

Need external DMA vs HV?
  → 25 §Hypervisor/DMA

Stuck in VM for Fortnite launch?
  → 66 lab VM — nested virt / bare-metal lane, not HV tutorial code

Building first HV driver?
  → M0–M3 here, offline machine only
```

Formal trees: [`65_decision_trees.md`](65_decision_trees.md).

---

## 5. Common pitfalls

| Pitfall | Why it hurts |
|---------|----------------|
| Calling ring -1 “ring 1” | Wrong mental model for IDT/GDT / seg rings |
| Testing HV on main FN account | `0x18`, deferred enforcement [`36`](36_reports_bans_and_enforcement.md) |
| Ignoring Hyper-V already on | False “stealth” conclusions |
| Timing only as proof | [`10`](10_cheat_architectures.md) — MSR/topology often matter more `[inf]` |
| Shipping EPT split recipe here | Out of scope — detection corpus, not delivery |
| Mixing unpinned SDM behavior with EAC build | Pin first [`68`](68_evidence_and_notes_standards.md) |

---

## 6. Glossary hooks

Additions feed [`50_master_glossary_and_taxonomy.md`](50_master_glossary_and_taxonomy.md): **VMCS**, **EPTP**, **VM-exit reason**, **nested virt**, **type-1.5**, **GPA/HPA**, **VTL0/VTL1** `[inf]`.

---

## 7. Cross-links

| Doc | Role |
|-----|------|
| [`20_hypervisor_reference.md`](20_hypervisor_reference.md) | Code-shaped reference |
| [`05_historical_bypass_surface_kernel.md`](05_historical_bypass_surface_kernel.md) §7 HV stealth history |
| [`14_kernel_refs_matrix.md`](14_kernel_refs_matrix.md) | HV row |
| [`tools/Get-HvPostureBaseline.ps1`](../../tools/Get-HvPostureBaseline.ps1) | Lab posture snapshot |

---

*Tag new lab rows `HvBaseline` in `notes/README.md`. If Intel/AMD behavior differs on your CPU, note stepping — SDM errata matter for VMX.*