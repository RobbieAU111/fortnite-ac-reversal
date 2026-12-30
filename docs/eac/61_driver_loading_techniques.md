# Driver loading techniques (EAC + Windows + detection)

**Purpose:** Catalog **how kernel drivers get into memory** — the **legitimate Easy Anti-Cheat EOS path**, standard Windows mechanisms, and **alternate techniques** cheats use — mapped to **what EAC observes**. Reversal / DFIR focus, not load instructions for third-party kernel code on live Fortnite.

**Traces:** [`60_driver_load_traces_and_forensics.md`](60_driver_load_traces_and_forensics.md) · **Init:** [`01_driver_load_and_init.md`](01_driver_load_and_init.md) · **Manual map:** [`19_manual_mapper_reference.md`](19_manual_mapper_reference.md) · **BYOVD:** [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 1.

---

## 1. Technique taxonomy

| ID | Technique | Goes through CI / `NtLoadDriver`? | On-disk `.sys` at load? | In `PsLoadedModuleList`? |
|----|-----------|-----------------------------------|-------------------------|---------------------------|
| **L1** | SCM + `NtLoadDriver` (signed) | Yes | Yes | Yes |
| **L2** | EAC EOS staged load (L1 variant) | Yes | Usually | Yes (transient) |
| **L3** | Section-backed image map (`SEC_IMAGE`) | Partial / context-dependent | Optional | Often yes if via loader |
| **A1** | BYOVD primitive → kernel manual map | No (payload) | Payload often **no** | Payload **no** |
| **A2** | kdmapper-class (vulnerable driver + mapper) | Mapper driver may be L1 briefly | Mapper `.sys` may delete | Mapper may unlink |
| **A3** | Test signing / DSE-off boot | Weak CI | Yes if signed/test | Yes |
| **A4** | Hook / patch existing **signed** driver | N/A | Yes (host file) | Yes (tampered `.text`) |
| **A5** | Boot / ELAM / firmware persistence | Boot policy | Yes | Yes |

EAC **blocks A3** at launcher (`error_kernel_dse`, `error_kernel_debug`) and enumerates **A1/A2** via driver list + callbacks [`51`](51_anti_debug_and_environment_catalog.md).

---

## 2. Legitimate: EAC `EasyAntiCheat_EOS.sys` (technique **L2**)

Fortnite EOS uses a **session-scoped** kernel driver, not a permanent kernel SCM entry at rest `[observed]` [`09`](09_cleaner_ban_traces.md).

### 2.1 Stages (conceptual) `[byte/inf]`

```text
1. Launcher validates host (launcher_error.*) — no driver yet
2. Start user-mode SCM service EasyAntiCheat_EOS.exe (Everyone SERVICE_START)
3. Service ensures install copy + CDN modules (prod-fn) match hashes (error_patched)
4. Stage image:
     a) Write / refresh %SystemRoot%\System32\drivers\EasyAntiCheat_EOS.sys
     b) Map Global\EasyAntiCheat_EOSBin — section layout, magic at +0x1C [byte]
5. Register kernel service (demand) OR direct NtLoadDriver from service [inf — re-pin]
6. DriverEntry:
     - fmix API resolve (~1176 sites)
     - Device \Device\EasyAntiCheat_EOS + symlink
     - FltRegisterFilter (only PE import)
     - Ob/Ps/Cm callbacks, scan worker thread
7. Service IOCTL 0x22E04B-class session bind (R01)
8. ErrRpt_LastInitInfo1/2 written
9. On clean exit: DriverUnload, refcount teardown, ErrRpt_LastUnloadDuration
```

Corpus also documents **CreateServiceW** `SERVICE_KERNEL_DRIVER` with `ImagePath` `\SystemRoot\System32\drivers\EasyAntiCheat_EOS.sys` during install [`01`](01_driver_load_and_init.md) — reconcile with **no kernel key at rest** by treating registration as **transient** or **session-only** on current pins.

### 2.2 Why EAC uses L2 instead of “always loaded”

| Design | Effect |
|--------|--------|
| Transient kernel image | Smaller persistent attack surface on disk/registry |
| Service-mediated IOCTL | Game/agent never hold driver handle |
| Hash + CDN pin | `error_patched` on tamper |
| Posture in DriverEntry | VBS/HVCI/debug/test-sign probes before IOCTL [`01`](01_driver_load_and_init.md) |

### 2.3 RE anchors

| Question | Where to look |
|----------|----------------|
| Who calls load? | Service EXE — xref `NtLoadDriver`, `ZwLoadDriver`, SCM APIs [`44`](44_service_static_reversal.md) |
| Staging buffer | `OpenFileMapping` / `Global\EasyAntiCheat_EOSBin` |
| Success registry | `ErrRpt_LastInit*` [`48`](48_errrpt_registry_reference.md) |
| First IOCTL | Procmon on service [`60`](60_driver_load_traces_and_forensics.md) |

---

## 3. Legitimate: generic Windows **L1** (reference)

Standard signed driver load for comparison in RE:

```text
CreateService(ImagePath = \SystemRoot\System32\drivers\Foo.sys)
  → StartService
  → IopLoadDriver / NtLoadDriver
  → CiValidateImageHeader (DSE/HVCI)
  → MmLoadSystemImage
  → DriverEntry
```

| Artifact | Present |
|----------|---------|
| `Services\Foo` registry key | Usually yes (unless removed) |
| Code Integrity operational log | Success/fail |
| `PsSetLoadImageNotifyRoutine` fires | Yes — EAC caches module [`04`](04_kernel_module_integrity.md) |

EAC’s own driver is **L1-shaped** during the match even if the SCM key is ephemeral.

---

## 4. Section-backed mapping (**L3**)

Uses `NtCreateSection` with `SEC_IMAGE` or mapped views of a file:

| Use | Notes |
|-----|-------|
| User-mode inject | Cleaner VAD than raw RWX [`19`](19_manual_mapper_reference.md) |
| Some driver delivery | Still subject to CI when loader participates |

**Detection:** VAD type, `SEC_IMAGE` vs private exec, section name; agent `REPORT_VAD` [`46`](46_injection_detection_reversal_map.md).

---

## 5. Adversarial: BYOVD + kernel manual map (**A1** / **A2**)

### 5.1 BYOVD (bring your own vulnerable driver)

1. Load **signed** vulnerable driver via **L1** (RTCore, DBUtil, iqvw64e, …).  
2. Use IOCTL primitive (MSR, physical memory, arbitrary write) to allocate kernel memory and copy cheat driver.  
3. Resolve imports + call `DriverEntry` **without** registering in `PsLoadedModuleList`.

**EAC:**

- Launcher: `error_forbidden_driver`, `error_unsigned_driver`, rules `0x30`–`0x32` [`54`](54_launcher_game_error_compendium.md)  
- Kernel: image-load notify on **vulnerable** L1 driver; `REPORT_DRIVERS`; WDAC bit on enumeration [`10`](10_cheat_architectures.md)  
- User strings: “loaded but file is missing” [`60`](60_driver_load_traces_and_forensics.md) §10  

### 5.2 kdmapper-class (**A2**)

Public pattern: Intel `iqvw64e.sys` + mapper tool — fingerprints (`\Device\Nal`, IOCTL `0x80862007`) [`10`](10_cheat_architectures.md). Stock bundle **blocked** on current Fortnite consensus `[unverified]`.

**Detection order:** vulnerable driver load → mapper behavior → unlinked cheat image → session flag `0x15`.

### 5.3 Kernel manual map steps (detection per step) `[inf]`

| Step | Technique | Observable |
|------|-----------|------------|
| 1 | Pool alloc for image | Big pool / non-paged exec regions |
| 2 | Copy PE sections | No file backing |
| 3 | Resolve imports | Unusual call sites into `ntoskrnl` |
| 4 | Call `DriverEntry` | No matching `PsLoadedModuleList` node |
| 5 | No `DriverUnload` | Leak on reboot only |

Deep artifact table: [`19`](19_manual_mapper_reference.md) §4 · kernel ref [`18`](18_kernel_driver_reference.md) §5.

---

## 6. Policy / boot attacks (**A3**)

| Technique | Launcher key | Driver load effect |
|-----------|--------------|-------------------|
| Test signing ON | `error_kernel_dse` | L1 with test cert |
| Debug boot | `error_kernel_debug` | CI relaxed / blocked |
| HVCI off + patch ntos | `error_kernel_modified` | integrity fail |

EAC checks **before** game — not only at runtime.

---

## 7. Tamper signed driver (**A4**)

Load legitimate driver, patch `.text` for hook or ioctl expansion:

| Detection | Mechanism |
|-----------|-----------|
| Rescan | Live `.text` ≠ baseline [`04`](04_kernel_module_integrity.md) |
| Integrity worker | Selected system images |
| IOCTL signature scan | `0x22E063`/`0x22E067` [`06`](06_ioctl_handlers_full_walk.md) |

---

## 8. Persistence tier (**A5**)

UEFI / bootkit / ELAM — outside Fortnite session load [`10`](10_cheat_architectures.md) HV/UEFI sections. Launcher: `error_patched_boot_loader`, TPM PCR [`52`](52_hwid_collection_layer_map.md).

---

## 9. Technique × EAC subsystem matrix

| Technique | Launcher | Driver callbacks | Agent | IOCTL / service |
|-----------|----------|------------------|-------|-----------------|
| **L2 EAC** | CDN hash | self-init | indirect | normal session |
| **L1 legit tool** | if forbidden name | image load | `REPORT_DRIVERS` | — |
| **A1/A2 map** | forbidden driver | notify + list walk | `0x15`, `0x10` | — |
| **A3 policy** | hard fail | — | — | — |
| **A4 patch** | — | `.text` rescan | `0x14` | CALLBACK_DUMP |

---

## 10. Choosing analysis path (DFIR / RE)

| Observation | Likely technique |
|---------------|------------------|
| `ErrRpt_LastInit*` + `EasyAntiCheat_EOS.sys` hash matches Epic | **L2** success |
| CI log failure + `error_unsigned_driver` | **L1** blocked |
| `error_deleted_driver` / missing file prose | **A1/A2** ghost |
| `error_forbidden_driver` + BYOVD name in telemetry | **A1** |
| `error_kernel_dse` | **A3** boot |
| Extra driver in `driverquery` during game, not EAC | investigate **A1**–**A4** |

Audit: [`tools/Audit-DriverLoadTraces.ps1`](../../tools/Audit-DriverLoadTraces.ps1).

---

## 11. Dynamic reversal exercises (lab VM)

| Exercise | Goal |
|----------|------|
| Trace service → `NtLoadDriver` once | Confirm **L2** stack |
| Load known-vulnerable driver in VM **without** Fortnite | Image-notify + list IOCTL baseline |
| Compare module list IOCTL before/after cheat map | **A1** gap |

Do **not** use live Fortnite accounts for BYOVD experiments.

---

## 12. Historical surface (corpus pointer)

Public bypass **claims** vs pinned IOCTL reality: [`05_historical_bypass_surface_kernel.md`](05_historical_bypass_surface_kernel.md). Pre-EOS `EasyAntiCheat.sys` naming in older traces [`09`](09_cleaner_ban_traces.md).

---

## 13. External vs internal — which technique for which stack?

Cheat **model** (external broker vs in-process inject) decides **whether** a non-EAC driver is loaded and **which** A1/L1 variant is typical.

| Stack | Cheat driver | Doc |
|-------|--------------|-----|
| External read broker / DMA / no driver | Tiers A–E, stacks **X1–X3** | [`62_driver_loading_for_external_internal_stacks.md`](62_driver_loading_for_external_internal_stacks.md) |
| Internal inject / kernel inject | **I1–I2**, delivery table | same |
| Spoofer + cheat | **H1–H2** double load | [`25`](25_external_cheat_driver_matrix.md) |

---

## 14. Cross-links

| Topic | Doc |
|-------|-----|
| External / internal stacks | [`62`](62_driver_loading_for_external_internal_stacks.md) |
| External broker drivers | [`25`](25_external_cheat_driver_matrix.md) |
| Physical memory path | [`02`](02_physical_memory_paths.md) |
| IOCTL module list | [`03`](03_ioctl_surface.md) |
| Lifecycle timeline | [`59`](59_driver_session_lifecycle.md) |

---

*Technique IDs (L1–L3, A1–A5) are corpus-local labels for notes — not industry standard names.*