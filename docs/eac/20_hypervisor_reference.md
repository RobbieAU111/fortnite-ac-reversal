# Hypervisor reference

Implementation-oriented reference for hypervisors (Intel VT-x / AMD-V): virtualization concepts, the VMX/SVM lifecycle, EPT, and detection signals. `[ext]`/`[inf]` — general virtualization knowledge.

**Tutorial track (rings, modules, EAC mapping):** [`69_ring_minus1_hypervisor_tutorial.md`](69_ring_minus1_hypervisor_tutorial.md) · **Ring 0 HV bridge:** [`70_ring0_hypervisor_bridge.md`](70_ring0_hypervisor_bridge.md) · **Lab snapshot:** [`Get-HvPostureBaseline.ps1`](../../tools/Get-HvPostureBaseline.ps1)

## 1. Hardware virtualization basics

- **Intel VT-x (VMX):**
  - `VMXON` enables VMX operation; `VMXOFF` leaves it.
  - A **VMCS** (Virtual Machine Control Structure) holds guest/host state and execution controls, accessed via `VMPTRLD`/`VMREAD`/`VMWRITE`/`VMCLEAR`.
  - `VMLAUNCH`/`VMRESUME` enter the guest; `#VMEXIT` returns to host; exit reasons (CPUID, MSR, I/O, EPT violation) are read from the VMCS.
- **AMD SVM:**
  - `VMRUN` executes a guest; **VMCB** holds state and intercepts.
  - `#VMEXIT` with an exit code; intercepts configurable per instruction/event.
- **EPT / NPT:** second-level address translation maps guest-physical to host-physical; enables memory hiding, access filtering, and hooking at the translation layer.

## 2. Building a minimal Intel hypervisor

### VMX capability checks

```c
// CPUID.1:ECX.VMX[bit 5], IA32_FEATURE_CONTROL MSR[0x3A]
if (!(cpuid(1).ecx & (1 << 5))) return "no VMX";
UINT64 fctl = __readmsr(0x3A);
if (!(fctl & 1)) { /* VMX disabled in BIOS */ return "VMX off"; }
if (!(fctl & 4) && ring0) { __writemsr(0x3A, fctl | 4); } // enable VMXON outside SMX
```

### Per-CPU VMX region setup

1. Allocate a 4 KiB-aligned `VMXON` region per CPU.
2. Allocate a 4 KiB-aligned VMCS per CPU and `VMPTRLD` it.
3. `VMCLEAR` + `VMPTRLD` before first launch.
4. Write host state (CR0/CR3/CR4, segment selectors, GDTR/IDTR, RSP, RIP) via `VMWRITE`.
5. Configure execution controls:
   - `CPU_BASED_*` — intercept CPUID, MSR, `INVD`, etc.
   - `VM_EXIT_*` — 64-bit host, save/restore state.
   - `PIN_BASED_*` — external interrupt handling if desired.
6. Set `EPTP` (extended-page-table pointer) for EPT-based operation, or disable EPT (`EPT disabled` + identity `PROCBASED` controls) for a simpler first version.
7. `VMLAUNCH` on the first entry, `VMRESUME` thereafter.

### VM-exit handler

```c
VOID VmExitHandler(VOID) {
    UINT64 reason = VmRead(VMCS_EXIT_REASON) & 0xFFFF;
    switch (reason) {
    case EXIT_REASON_CPUID:
        HandleCpuid();            // passthrough or filter leaves
        break;
    case EXIT_REASON_MSR_READ:
    case EXIT_REASON_MSR_WRITE:
        HandleMsr();
        break;
    case EXIT_REASON_EPT_VIOLATION:
        HandleEptViolation();
        break;
    default:
        break;
    }
    __vmx_vmresume(); // or VMRESUME asm
}
```

### Multi-core

- Per-CPU: VMXON region, VMCS, EPT root, host stack, exit stack.
- Initialize via `KeSetSystemAffinityThread` / `KeIpiGenericCall` so each core executes VMXON on itself.
- Keep per-CPU state in an indexed array (`KeGetCurrentProcessorNumberEx`).

### Teardown

- `VMXOFF` per core, free VMCS/VMXON/EPT pages, restore any patched MSRs/callbacks.
- Order matters: detach hooks before disabling VMX, and unload only after all cores are off.

## 3. Extended Page Tables

- EPT maps guest physical → host physical in 4 levels (PML4E → PDPTE → PDE → PTE), with per-entry read/write/execute permissions.
- Uses: memory hiding (remapping pages), access filtering (EPT violations on read/execute), and split-TLB/EPTP tricks.
- Correctness concerns: TLB invalidation (`INVEPT`/`INVVPID`), page-walk consistency, and handling EPT violations without crashing the guest.

### Minimal EPT setup

1. Allocate 4 EPT page tables (PML4, PDPT, PD, PT), 4 KiB aligned, zeroed.
2. Fill entries with the `EPT_PRESENT|EPT_RW|EPT_EXEC` bits for each guest-physical range you map.
3. Set the VMCS `EPTP` field to `(PML4_phys | (EPT_WALK_LENGTH - 1) << 3 | WB)`, with `EPTP` memory type = write-back.
4. On `EPT_VIOLATION`, read `GUEST_PHYSICAL_ADDRESS` from the VMCS, decide whether to remap, then `INVEPT`.

For a first working hypervisor, start with **EPT disabled** and identity `PROCBASED` mapping; add EPT once exits and re-entry are stable.

## 4. Detection signals a detector watches

| Signal | What it observes |
|---|---|
| CPUID leaf `0x40000000` | Hypervisor-vendor string (KVM, VMware, Hyper-V, etc.) |
| `CPUID` leaf `0x1` ECX bit 31 | "hypervisor present" bit |
| MSR `IA32_FEATURE_CONTROL` | VMX lock/enable state |
| Timing (RDTSC, `CPUID` latency) | VM-exit overhead / TSC skew between cores |
| `VMX` capability MSRs | Differences in reported VMX features |
| Nested virtualization | L1/L2 flags, VMCS shadowing behavior |
| MSR access latency | Intercept overhead |
| `CR3`/`EPTP` behavior | EPT/translation anomalies |
| Machine-check / performance counters | Intercept side effects |

## 5. Intercept and hiding considerations

- Minimizing VM exits (pass-through CPUID/MSR where safe) reduces timing signal.
- Nested virtualization must coexist with Hyper-V/VBS/HVCI — Windows itself may be running under a hypervisor, which changes baseline signals.
- EPT-based memory access changes execution behavior; page-walk and TLB consistency must hold.
- Any hypervisor interacts with Windows security features (HVCI, Credential Guard, Memory Integrity) that depend on virtualization.

## 6. Research approach

- Study open-source hypervisors (KVM, Xen, QEMU TCG/HVF, SimpleVisor) for the minimal VMCS/VMCB lifecycle.
- Characterize the *baseline* of the target machine (Hyper-V/VBS on vs off) before interpreting any hypervisor signal.
- Record which CPUID leaves and MSRs differ from bare metal in a clean VM before touching the target.

## 7. AMD SVM (parallel track)

- Enable **`EFER.SVME`**; allocate **VMCB** (4 KiB aligned); set `intercept` bits for events (CPUID, MSR, `#NPF` for NPT faults).
- **`VMRUN`** enters guest; on `#VMEXIT`, read **`exitcode`** and **`exitinfo`** fields from VMCB.
- **NPT** is configured via nested CR3 analog in VMCB — same GPA→HPA story as EPT ([`69`](69_ring_minus1_hypervisor_tutorial.md) §3).
- **`CLGI` / `STGI`** for global interrupt flag management around world switches.

## 8. EAC / Fortnite pointer

Full layer map, lab book, CPUID/MSR tables: [`69_ring_minus1_hypervisor_tutorial.md`](69_ring_minus1_hypervisor_tutorial.md). Launcher **`error_virtual`**: [`54`](54_launcher_game_error_compendium.md). Driver digest HV row: [`13`](13_fortnite_eac_detections_digest.md) §2.1.

## 9. VM-exit reasons (Intel, common)

| Code | Event |
|------|--------|
| 10 | CPUID |
| 12 / 13 | RDMSR / WRMSR |
| 18 | VMCALL |
| 28 | CR access |
| 48 | EPT violation |

Extended table: [`69`](69_ring_minus1_hypervisor_tutorial.md) §6.

## 10. Note on scope

The corpus treats hypervisor research as virtualization architecture study. Build-specific offsets and handler addresses are not reproduced here; those come only from a pinned binary and a real capture.
