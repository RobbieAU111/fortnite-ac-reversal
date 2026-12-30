# Manual mapper reference

Conceptual reference for "manual mapping" (mapping a PE into another process or into kernel space without the OS loader) and the artifacts it leaves. `[ext]`/`[inf]` — general technique knowledge, not build-specific EAC analysis.

## 1. What manual mapping is

The OS loader (`LdrLoadDll` / `NtLoadDriver`) normally maps a PE, resolves imports, applies relocations, calls TLS callbacks, and links the module into loader structures. A manual mapper does those steps by hand so the image runs without going through the loader — typically to avoid standard module registration.

## 2. User-mode manual mapping (reflective loading)

Steps a mapper performs on a PE image:

1. Allocate memory in the target process (`VirtualAllocEx` / `NtAllocateVirtualMemory`) with appropriate protection.
2. Copy the image headers and sections into the allocation (or map a section with `NtCreateSection` + `NtMapViewOfSection`).
3. Allocate and resolve imports; patch the IAT.
4. Apply base relocations if the image is not at its preferred base.
5. Resolve API hashes or syscall numbers if imports are indirect.
6. Call TLS callbacks, then the entry point (`DllMain` or an exported init) via a created thread (`CreateRemoteThread` / `RtlCreateUserThread` / APC / `NtQueueApcThread`).

Variants: section-backed mapping (`SEC_IMAGE`), in-memory image mapping, process hollowing, doppelgänging, herpaderping, and APC/thread-hijack for the initial execution.

## 3. Kernel manual mapping

In kernel space the same idea runs without `NtLoadDriver`:

1. Allocate non-paged/pool memory for the image.
2. Copy headers/sections, resolve kernel imports (`MmGetSystemRoutineAddress` or export parsing), apply relocations.
3. Optionally patch the image (e.g., remove driver-signing checks, fix up `DriverObject`).
4. Call `DriverEntry` directly with a fabricated `DRIVER_OBJECT` and registry path.
5. Handle unload manually — there is no OS-managed unload for a mapped driver.

A kernel mapping is usually driven by an already-loaded vulnerable or BYOVD driver that does the pool allocation and entry call on the mapper's behalf.

## 4. Artifacts a mapper leaves behind

Manual mapping avoids *loader registration* but not *kernel accounting*:

| Artifact | Why it shows up |
|---|---|
| Unbacked executable pool | Allocation not backed by a mapped PE section |
| Missing loader entry | Module absent from `PsLoadedModuleList` / `Ldr` list yet has code |
| VAD permissions | Private executable memory in the target process |
| Thread start address | A new thread's start RIP outside any known image |
| Section/image mismatch | Header bytes disagree with the backing file |
| Pool tags | Non-paged pool from `ExAllocatePool*` with recognizable tags |
| Import resolution traces | API-hash resolution or syscall-stub patterns |

## 5. Mapping vs. loader load

| | OS loader load | Manual map |
|---|---|---|
| Module lists | Present | Absent |
| Unload support | `DriverUnload` / `FreeLibrary` | Manual only |
| Signature check | Enforced (DSE / kernel policy) | Bypassed by the mapper |
| Sections | Section-backed (`SEC_IMAGE`) | Often private/VAD-backed |
| Detection surface | Normal | Unbacked exec, list mismatch, pool |

## 6. Hardening notes

- Image mappings must be section-backed or page-protection-consistent to avoid obvious W^X anomalies.
- Serialize mapper work, validate all PE parsing bounds, and fail closed on malformed headers.
- Prefer on-disk/SCM loads where a normal driver load is acceptable; manual mapping trades one detection surface for another.

## 7. Research note

The HOW of each technique is standard, documented Windows internals. The relevant research question for the corpus is the *detection surface* each step creates, which is what the EAC callback, module-list, VAD, and pool-data paths observe.
