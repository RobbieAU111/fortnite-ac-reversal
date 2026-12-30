# Hypervisor reference

Architecture reference for hypervisors (Intel VT-x / AMD-V) as they relate to the EAC research corpus — virtualization concepts, how a hypervisor is built, and which timing/CPUID/feature signals a detector watches. `[ext]`/`[inf]` — general virtualization knowledge.

## 1. Hardware virtualization basics

- **Intel VT-x (VMX):**
  - `VMXON` enables VMX operation; `VMXOFF` leaves it.
  - A **VMCS** (Virtual Machine Control Structure) holds guest/host state and execution controls, accessed via `VMPTRLD`/`VMREAD`/`VMWRITE`.
  - `VMXON`/`VMLAUNCH`/`VMRESUME`/`VMEXIT` transitions between host and guest; exit reasons (e.g. CPUID, MSR, I/O, EPT violation) are read from the VMCS.
- **AMD SVM:**
  - `VMRUN` executes a guest; **VMCB** (Virtual Machine Control Block) holds state and intercepts.
  - `#VMEXIT` with an exit code; intercepts configurable per instruction/event.
- **EPT / NPT:** second-level address translation maps guest-physical to host-physical; enables memory hiding, access filtering, and hooking at the translation layer.

## 2. Building a hypervisor

A minimal Type-2 hypervisor (running under Windows) typically does:

1. Verify VT-x/SVM support (`CPUID`, MSR `IA32_FEATURE_CONTROL`).
2. Enable VMXON/SVM on each CPU and allocate a VMCS/VMCB per core.
3. Configure guest/host state, entry/exit controls, and intercepts.
4. Install the `#VMEXIT` handler; handle CPUID, MSR, and EPT-violation exits.
5. Support multi-core (per-CPU VMCS) and nested-guest behavior if needed.
6. Cleanly tear down on unload.

`Hyper-V`/`Windows Hypervisor Platform` and QEMU/KVM are the reference implementations to study.

## 3. Extended Page Tables

- EPT maps guest physical → host physical in 4 levels (PML4E → PDPTE → PDE → PTE), with per-entry read/write/execute permissions.
- Uses: memory hiding (remapping pages), access filtering (EPT violations on read/execute), and split-TLB/EPTP tricks.
- Correctness concerns: TLB invalidation (`INVEPT`/`INVVPID`), page-walk consistency, and handling EPT violations without crashing the guest.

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

## 7. Note on scope

The corpus treats hypervisor research as virtualization architecture study. Build-specific offsets and handler addresses are not reproduced here; those come only from a pinned binary and a real capture.
