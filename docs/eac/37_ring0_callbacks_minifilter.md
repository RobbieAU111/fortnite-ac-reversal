# Ring 0 — callbacks, minifilter, and handle enforcement (reversal)

**Layer:** `EasyAntiCheat_EOS.sys` · **Companion:** [`01_driver_load_and_init.md`](01_driver_load_and_init.md) · [`04_kernel_module_integrity.md`](04_kernel_module_integrity.md) · playbook [`34`](34_eac_reversal_master_playbook.md)

Evidence mix: `[byte]` pinned corpus · `[inf]` from digest + public research · third-party `[ext]` in [`22_source_cross_reference.md`](22_source_cross_reference.md)

---

**HV context:** cheat **ring 0 HV drivers** vs **ring -1** root — [`70_ring0_hypervisor_bridge.md`](70_ring0_hypervisor_bridge.md). EAC `.sys` runs at ring 0 and registers the callbacks below.

## 1. Why ring 0 matters for reversal

User-mode agent workers see **snapshots** the driver already filtered. Many **hard kicks** and **driver-list** IOCTL paths originate here. Cheat tiers that avoid the game process (DMA, BYOVD) still intersect **image-load**, **pool**, and **PCIe** probes in this layer.

```
DriverEntry
  ├─ FltRegisterFilter (only static import) [byte]
  ├─ ObRegisterCallbacks (process/thread handles) [inf]
  ├─ PsSet*NotifyRoutine* (process/thread/image) [inf]
  ├─ CmRegisterCallbackEx (registry) [inf]
  └─ IOCTL bank 0x22E0xx (service-only, per-EPROCESS) [byte]
```

---

## 2. Object callbacks (handle strip) `[inf]`

**Purpose:** Restrict which **access rights** other processes receive when opening handles to the **protected game process** (and related targets).

| Research target | IDA / WinDbg approach |
|-----------------|------------------------|
| Registration | Xref `ObRegisterCallbacks` after hash-resolve |
| Pre/post op | `OB_OPERATION_HANDLE_CREATE` / `DUPLICATE` callbacks |
| Stripped rights | Compare desired access mask vs returned mask — typically strip `PROCESS_VM_READ`, `PROCESS_VM_WRITE`, `PROCESS_VM_OPERATION`, `PROCESS_CREATE_THREAD` class |
| Alt processes | Whether EAC protects only Fortnite PID or a set |

**User-mode symptom:** `OpenProcess` / `ReadProcessMemory` fail or return partial access → external cheats push reads to **kernel broker** or **DMA** [`02`](02_physical_memory_paths.md).

**IOCTL correlation:** `0x22E01B` `ENUM_HANDLES` shape — enumerate who holds suspicious rights [`03`](03_ioctl_surface.md).

**Flag family:** `0x12` handle · digest §2.4.

### 2.1 Reversal checklist

```text
[ ] Find ObRegisterCallbacks call site(s)
[ ] Dump callback struct registration version + altitude string if present
[ ] Log pre-op return STATUS when cheat tool opens game handle
[ ] Correlate with REPORT_CALLBACKS / REPORT_FLAG 0x12xx in lab
```

**Open:** exact access mask table per build — not byte-published in this git repo.

---

## 3. Process / thread / image notify (Ps) `[byte/inf]`

| Callback | Typical EAC use |
|----------|-----------------|
| **Process create/exit** | Parent chain (`0x16`), tool spawn, exit telemetry → `ErrRpt_*` |
| **Thread create** | Start address outside loaded modules → `0x11` |
| **Image load** | Every `.sys` / `.dll` → `kmod_entry` cache [`04`](04_kernel_module_integrity.md) |

### 3.1 Image-load → integrity cache

On each kernel load (`ProcessId == NULL`):

1. Parse PE — sections, cert directory.  
2. Baseline `.text` hash.  
3. Authenticode hash + signer DN fingerprint.  
4. Match vulnerable-driver list → `vulnerable_list_hit`.  
5. Append under pushlock.

**Rescan:** periodic compare live `.text` to baseline → hook detection.

**Manual map gap:** no notify for unlinked pool drivers — counters include `PsLoadedModuleList` walk, big-pool scan [`05`](05_historical_bypass_surface_kernel.md) §4.

### 3.2 Thread start address

Agent + kernel alignment: thread with **RIP/RIP start** not in any module image → shellcode / manual map thread [`10`](10_cheat_architectures.md) Part 2.

---

## 4. Registry callback (Cm) `[inf]`

**Purpose:** Detect **persistence** and **cheat prep** under keys EAC watches (BCD, SafeBoot, driver services, CLSID for COM hijack — digest §5 #10).

**RE:** xref `CmRegisterCallbackEx`; map notification class filters.

**Launcher overlap:** many checks duplicate preflight `error_*` keys before game start [`40_launcher_preflight_reversal.md`](40_launcher_preflight_reversal.md).

---

## 5. Minifilter (`FltRegisterFilter`) `[byte]`

Corpus claims:

- **Only** named PE import is `FLTMGR.SYS!FltRegisterFilter` [`01`](01_driver_load_and_init.md).
- Filters **file information classes** `{10, 11, 65, 72}` `[byte]`.
- **8 MiB** section-sync cap, **41-entry** extension table `[byte]`.

| RE step | Action |
|---------|--------|
| 1 | Locate `FLT_REGISTRATION` / callback table post-registration |
| 2 | Identify volume / path patterns (game dir, EAC dir, driver drops) |
| 3 | Note pre/post create/write/set-info handlers |

**Intent (inferred):** integrity of game files, blocking suspicious writes, staging detection for mapped drivers/DLLs [`22`](22_source_cross_reference.md) S2 TYP.

**Not the same as:** usermode `integrity_worker` hashing `.text` — minifilter is **file IRP** path.

---

## 6. Callback table walker (anti-tamper) `[inf]`

From [`05`](05_historical_bypass_surface_kernel.md): EAC walks `PspCreateProcessNotifyRoutine` (pattern-resolved) to detect **DKOM unlink** of its own callbacks.

**RE implication:** patching callback arrays is a **detection surface**, not just PatchGuard.

**IOCTL:** `0x22E053` `CALLBACK_DUMP` — lists registered Ps/Ob/Cm callbacks [`06`](06_ioctl_handlers_full_walk.md).

---

## 7. Correlation to agent reports

| Kernel event | Likely REPORT path |
|--------------|-------------------|
| BYOVD driver load | `REPORT_DRIVERS` + launcher block |
| Handle open with VM rights | `REPORT_FLAG` `0x12` |
| New RWX pool region | `REPORT_VAD` via IOCTL-fed inspection |
| `.text` driver hook | Driver list + integrity bit in telemetry |

See [`35`](35_service_agent_ipc_and_telemetry.md) · [`36`](36_reports_bans_and_enforcement.md).

---

## 8. WinDbg macros (lab)

```text
!object \Device\EasyAntiCheat_EOS
!devstack <filter device>
lm m EasyAntiCheat_EOS
bp EasyAntiCheat_EOS+<DriverEntry_rva>   ; after pin
```

On callback hit (if symbols / manual offsets):

```text
bp nt!ObRegisterCallbacks
bp nt!PsSetLoadImageNotifyRoutine
bp fltmgr!FltRegisterFilter
```

Record **return status** and **registration structures** to `notes/`.

---

## 9. Cross-links

| Topic | Doc |
|-------|-----|
| IOCTL ENUM_HANDLES / CALLBACK_DUMP | [`03`](03_ioctl_surface.md) · [`06`](06_ioctl_handlers_full_walk.md) |
| Module hashing | [`04`](04_kernel_module_integrity.md) |
| BYOVD / manual map | [`05`](05_historical_bypass_surface_kernel.md) · [`10`](10_cheat_architectures.md) |
| DMA / physical | [`02`](02_physical_memory_paths.md) |
| External read fallout | [`25`](25_external_cheat_driver_matrix.md) |

---

*Callback RVAs and minifilter altitude rotate — re-pin before citing addresses.*