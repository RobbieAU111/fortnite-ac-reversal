# Ring 0 and the hypervisor — bridge layer

How **kernel-mode (ring 0)** code relates to **VMX root / SVM host (ring -1)** on Windows, why forums say **“ring 0 hypervisor”**, and how **`EasyAntiCheat_EOS.sys`** (ring 0) probes **unauthorized HV** while **Microsoft Hyper-V** uses its own ring-0 + ring-1 stack. Companion: [`71_hypervisor_master_compendium.md`](71_hypervisor_master_compendium.md) · [`72_eac_hv_vm_detection_reversal.md`](72_eac_hv_vm_detection_reversal.md) · [`69_ring_minus1_hypervisor_tutorial.md`](69_ring_minus1_hypervisor_tutorial.md) · [`20_hypervisor_reference.md`](20_hypervisor_reference.md).

**Hub:** [`63_help_hub_everything.md`](63_help_hub_everything.md) · **EAC ring 0 callbacks:** [`37_ring0_callbacks_minifilter.md`](37_ring0_callbacks_minifilter.md) · **Cheat driver load:** [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md)

---

## 1. What “ring 0 hypervisor” usually means

Three different things get lumped under one phrase:

| Meaning | Accurate? | Explanation |
|---------|-----------|-------------|
| **A — The hypervisor itself** | **No** (privilege) | When active, the **host** runs in **VMX root / SVM host = ring -1**, not ring 0. |
| **B — The HV driver in kernel** | **Yes (colloquial)** | A **`.sys`** that calls `VMXON`, owns VMCS/EPT, and runs the **exit handler** — still a **PE in kernel space**, but hardware root is -1. |
| **C — “Kernel-grade” HV cheat** | **Marketing** | Same as B: cheat broker is a **ring 0 driver** + optional ring -1 logic; not “more stealthy than ring -1” by name alone. |

**Rule for this corpus:** say **ring 0 HV driver / loader** vs **ring -1 host / root** — never treat them as the same privilege level.

```text
  [Ring 3]  Game, EAC agent, cheat usermode
      │
      ▼
  [Ring 0]  ntoskrnl.exe, EasyAntiCheat_EOS.sys, hv-related .sys, cheat HV driver
      │      ▲ guest kernel when Windows is virtualized (type-1.5 / Hyper-V guest)
      │      │ setup: DriverEntry, VMXON, VMCS fill — still ring 0 instructions
      ▼
  [Ring -1] VM-exit handler RIP (host state), EPT walks, vmcall emulation
```

---

## 2. Execution modes on one CPU (Intel)

| Mode | CPL / role | Who |
|------|------------|-----|
| **Non-root** | Ring 0–3 guest | Windows kernel + usermode under VMX |
| **VMX root** | Ring -1 host | Your exit handler + Hyper-V host |

**CR4.VMXE** (bit 13): VMX enable. When set, kernel may execute `VMXON` (if `IA32_FEATURE_CONTROL` allows). **EAC-relevant:** unexpected **VMXE** + foreign **VMXON** regions on a machine that should be a “simple” gaming host `[inf]`.

**Lifecycle on a type-1.5 lab driver:**

1. **Ring 0** — `DriverEntry`: check VMX, allocate VMXON/VMCS/EPT per CPU.  
2. **Ring 0** — `VMXON` / `VMLAUNCH`: CPU enters guest; **guest** RIP is still Windows kernel.  
3. **Ring -1** — #VMEXIT: host RIP → handler in same `.sys` (host state loaded from VMCS).  
4. **Ring -1** — `VMRESUME`: back to guest.  
5. **Ring 0** — `DriverUnload`: `VMXOFF` each core, clear VMXE if you own it.

Most **source lines** of a “hypervisor” project sit in a **ring 0 driver**; time spent in **root** is event-driven (exits).

---

## 3. Microsoft stack: ring 0 helpers vs hypervisor partition

Legitimate Windows virtualization is **not** only ring -1:

| Component (typical) | Approx. layer | Role `[inf]` |
|---------------------|---------------|--------------|
| `hvax64.dll` / `hvix64.dll` | User / loader interfaces | Boot orchestration |
| `hvloader.sys`, `hvservice.sys`, `vid.dll`, `winhv.sys` | **Ring 0** | Launch/stop hypervisor, partition plumbing |
| Hypervisor image (`hv.exe` / merged image) | **Ring -1** | Schedules guests, EPT for VTL0/VTL1 |
| `securekernel.exe` | VTL1 guest kernel | HVCI enforcement |

**Fortnite baseline:** Hyper-V **on** ⇒ CPUID may show **Microsoft Hv** — that is **not** automatically a ban signal [`54`](54_launcher_game_error_compendium.md). A **second**, cheat-owned **ring 0 HV driver** is a different story [`13`](13_fortnite_eac_detections_digest.md) HV/VM row.

**Lab:** `driverquery` / `Get-HvPostureBaseline.ps1` — document **Microsoft** HV modules vs any unknown `.sys` with VMX strings.

---

## 4. EAC at ring 0 vs cheat HV at ring 0 / -1

| Actor | Privilege | HV-related job (corpus) |
|-------|-----------|-------------------------|
| **`EasyAntiCheat_EOS.sys`** | **Ring 0** | Digest: CPUID `0x40000000`, TSC/MSR latency, **`vmcall`**, nested virt `[byte/inf]` [`13`](13_fortnite_eac_detections_digest.md) §2.1 |
| **EAC agent `.dll`** | Ring 3 | `virtual` / `0x18` after launcher passed [`57`](57_flag_family_workbook.md) |
| **Launcher** | Ring 3 | `error_virtual` pre-game [`54`](54_launcher_game_error_compendium.md) |
| **Cheat HV driver** | Ring 0 + root on exit | **Target** of driver probes; may manual-map [`61`](61_driver_loading_techniques.md) |
| **Cheat usermode** | Ring 3 | IOCTL/shared mem to ring 0 HV driver — not ring -1 direct |

**Important:** EAC **does not** replace Windows; it **runs inside** the guest kernel (or VTL0 guest) and uses **kernel APIs + its own VMX-aware checks** to detect **other** virtualizers [`37`](37_ring0_callbacks_minifilter.md).

**Agent vs driver:** workers consume **IOCTL-fed** snapshots [`39`](39_agent_workers_reversal.md); HV signals may be **raised in driver** first, then surfaced to agent/telemetry [`42`](42_ioctl_to_agent_correlation.md).

---

## 5. Ring 0 HV cheat architecture (research shape) `[inf]`

Not an implementation guide — structural map for reversal and detection docs.

```text
  usermode cheat (ring 3)
        │ IOCTL / shared section
        ▼
  hv_driver.sys (ring 0) ──VMXON──► ring -1 exit handler (same image)
        │                              │
        │                              ├── EPT: hide/read/exec views [10 §5.3]
        │                              └── optional: broker for second cheat .sys
        ▼
  optional: mapped kernel cheat driver (ring 0 guest)
```

| Pattern | Ring 0 | Ring -1 | Corpus stacks |
|---------|--------|---------|----------------|
| **HV-only read** | HV driver | EPT read of game GPA | E4 [`31`](31_cheat_feature_detection_matrix.md) |
| **HV + mapped driver** | HV + cheat `.sys` | EPT or pass-through | [`62`](62_driver_loading_for_external_internal_stacks.md) H1 class |
| **BYOVD → then HV** | vuln driver then HV | late `VMXON` | [`61`](61_driver_loading_techniques.md) A* + [`10`](10_cheat_architectures.md) §5.7 |

**EAC L2** (`EasyAntiCheat_EOS.sys`) loads every FN session [`59`](59_driver_session_lifecycle.md) — independent of cheat HV load order; **two** ring-0 drivers with VMX intent ⇒ **DRIVER_LIST**, integrity, IOCTL narratives [`06`](06_ioctl_handlers_full_walk.md).

---

## 6. What detectors look for in **ring 0** (not only CPUID)

| Class | Example signal | Where studied |
|-------|----------------|---------------|
| **Module inventory** | Unknown `.sys` with `VMXON` path | Driver list IOCTL [`13`](13_fortnite_eac_detections_digest.md) |
| **CR / MSR** | `CR4.VMXE`, feature control MSR | [`69`](69_ring_minus1_hypervisor_tutorial.md) §8 |
| **Instructions** | `vmcall`, `invept` in non-HV modules | Static RE on pinned `.sys` |
| **Callbacks** | Foreign drivers on thread/image | [`37`](37_ring0_callbacks_minifilter.md) |
| **Integrity** | PE headers of loaded drivers | Digest integrity row |
| **Hardware** | DMA vs VMX (different bucket) | [`25`](25_external_cheat_driver_matrix.md) |

**Ring 0 HV “stealth”** that leaves **no** LDR entry still hits **integrity**, **DMA**, and **behavioral** lanes [`10`](10_cheat_architectures.md) Part 5.5.

---

## 7. Reversal playbook — ring 0 HV on a pinned build

### 7.1 Find cheat-side VMX (vault or lab sample only)

1. Strings: `VMXON`, `VMRESUME`, `VMX error`, `EPT` in unknown `.sys`.  
2. Imports / inline: `__vmx_vmoff`, `__vmx_vmptrld` (CRT or asm).  
3. `DriverEntry` → MSR `0x3A`, `0x480`, `CR4` read/modify write.  
4. Per-CPU init via `KeIpiGenericCall` pattern.

### 7.2 Find EAC anti-HV in `EasyAntiCheat_EOS.sys`

1. Same string/leaf refs: `0x40000000`, hypervisor bit.  
2. Xref from IOCTL handler cluster [`06`](06_ioctl_handlers_full_walk.md) — timing of checks vs `SESSION_AUTH` [`41`](41_reversal_research_backlog.md) R01.  
3. Correlate with fmix-dispatched helpers [`38`](38_fmix_dispatch_and_pbrules.md) if obfuscated.  
4. Dynamic: kernel debugger **on FN box** risks `error_kernel_debug` [`51`](51_anti_debug_and_environment_catalog.md) — use offline disasm or private VM without EAC.

### 7.3 Diff Microsoft vs cheat

| Question | Method |
|----------|--------|
| Is VMX for Hyper-V only? | Baseline script + known HV driver list |
| Second VMCS region? | Physical memory / crash dump forensics `[ext]` |
| vmcall from usermode? | Illegal on bare metal; caught in kernel |

---

## 8. Ring 0 HV vs ring -1-only mental model errors

| Error | Correction |
|-------|------------|
| “HV cheats are ring 0 like any driver” | **Loader** is ring 0; **active host** is -1 on exits. |
| “EAC is ring 0 so it can’t see HV” | EAC **is** ring 0 **in the guest**; HV checks are designed for **host** presence from guest angle. |
| “Disable Hyper-V = no HV” | May remove Microsoft stack; cheat HV can still `VMXON` if policy allows `[inf]`. |
| “Ring 0 HV = safer than external” | Different matrix row — not lower tier [`62`](62_driver_loading_for_external_internal_stacks.md). |

---

## 9. Lab exercises (ring 0 focus)

| ID | Task | Log tag |
|----|------|---------|
| R0-L01 | `driverquery /v` on Hyper-V on vs off | `HvBaseline` |
| R0-L02 | List loaded **Microsoft** HV-related drivers vs third-party | `[observed]` |
| R0-L03 | Static scan **lab** HV `.sys` for VMX opcodes (no FN) | `notes/` |
| R0-L04 | String scan pinned **EAC** `.sys` for `vmcall`, `cpuid`, `hypervisor` | `[byte]` if pinned |
| R0-L05 | Compare [`Audit-DriverLoadTraces.ps1`](../../tools/Audit-DriverLoadTraces.ps1) before/after loading **lab** HV driver on **offline** OS | [`60`](60_driver_load_traces_and_forensics.md) |
| R0-L06 | Read [`37`](37_ring0_callbacks_minifilter.md) — list which callbacks run without agent | reversal note |

---

## 10. AMD note (ring 0 bridge)

- **`EFER.SVME`** set from ring 0 driver.  
- **VMCB** allocation in pool / contiguous memory — still ring 0 VA.  
- **`VMRUN`** enters guest; `#VMEXIT` to host handler — same ring 0 / “host” split as Intel.

See [`20`](20_hypervisor_reference.md) §7.

---

## 11. Cross-links

| Doc | Topic |
|-----|--------|
| [`69_ring_minus1_hypervisor_tutorial.md`](69_ring_minus1_hypervisor_tutorial.md) | Ring -1 modules, CPUID, EPT |
| [`18_kernel_driver_reference.md`](18_kernel_driver_reference.md) | Kernel driver anatomy |
| [`01_driver_load_and_init.md`](01_driver_load_and_init.md) | EAC driver init / posture |
| [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md) | Cheat ring 0 load paths |
| [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 5 | HV install paths §5.7 |
| [`16_eac_architecture_notes.md`](16_eac_architecture_notes.md) | EAC ring 0 summary |

---

## 12. FAQ

**Q: Is EasyAntiCheat a hypervisor?**  
A: **Ring 0 driver** in the Windows guest. It **detects** HV/VM; it is not the platform hypervisor.

**Q: Can a ring 0 driver hide from EAC without ring -1?**  
A: That is **kernel cheat** tier (hooks, MANUAL_MAP), not HV — see [`61`](61_driver_loading_techniques.md), not this doc.

**Q: “Ring 0 hypervisor source” on GitHub?**  
A: Usually means **WDM + VMX** — study offline; see §5 economics and [`36`](36_reports_bans_and_enforcement.md) before any FN test.

---

*Add ring-0 HV findings to `notes/` with `stack_id` and whether observation was **Microsoft**, **lab**, or **unknown third-party**.*