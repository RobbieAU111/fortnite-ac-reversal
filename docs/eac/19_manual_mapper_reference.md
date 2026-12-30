# Manual mapper reference

Implementation-oriented reference for manual mapping (mapping a PE without the OS loader) and the artifacts it leaves. `[ext]`/`[inf]` — general technique knowledge, not build-specific EAC analysis.

## 1. What manual mapping is

The OS loader (`LdrLoadDll` / `NtLoadDriver`) normally maps a PE, resolves imports, applies relocations, calls TLS callbacks, and links the module into loader structures. A manual mapper does those steps by hand so the image runs without going through the loader — typically to avoid standard module registration.

## 2. User-mode manual mapping (reflective loading)

### PE mapping algorithm

1. **Validate** the file: `e_magic == IMAGE_DOS_SIGNATURE`, `e_lfanew` sane, `Signature == IMAGE_NT_SIGNATURE`, optional header `Magic` matches `0x20B` (PE32+) or `0x10B` (PE32).
2. **Compute image size:** `SizeOfImage` from the optional header. Align to page size.
3. **Allocate** in the target: `VirtualAllocEx` / `NtAllocateVirtualMemory` with `PAGE_READWRITE` first.
4. **Copy headers** (`SizeOfHeaders` bytes) to the base.
5. **Copy sections:** for each `IMAGE_SECTION_HEADER`, copy `PointerToRawData` → `VirtualAddress`; zero `SizeOfRawData` padding; handle `VirtualSize > SizeOfRawData`.
6. **Resolve imports:** walk `IMAGE_DIRECTORY_ENTRY_IMPORT`; for each `IMAGE_IMPORT_DESCRIPTOR`, read `OriginalFirstThunk` (or `FirstThunk`) names and fill `FirstThunk` (IAT) with resolved addresses (`GetProcAddress` / `LdrGetProcedureAddress`, or hash-based resolution).
7. **Relocate:** if actual base ≠ `ImageBase`, walk `IMAGE_DIRECTORY_ENTRY_BASERELOC`; for each `IMAGE_BASE_RELOCATION` block, apply `IMAGE_REL_BASED_DIR64` / `IMAGE_REL_BASED_HIGHLOW` to each entry.
8. **Protect sections:** set per-section protections (`VirtualProtectEx` / `NtProtectVirtualMemory`) matching `Characteristics` (`.text` = RX, `.data` = RW, `.rdata` = R).
9. **TLS:** walk `IMAGE_DIRECTORY_ENTRY_TLS`, allocate TLS data if needed, copy template, call `TLS Callbacks` (if executing in target).
10. **Entry:** create a thread at the entry point (`CreateRemoteThread` / `RtlCreateUserThread` / `NtQueueApcThread`), passing `DllMain` reason or exported init.

### Minimal pseudocode

Illustrative: `proc` is the target process handle and helper functions are
placeholders for the implementer to define.

```c
FARPROC ResolveImport(HMODULE mod, const char* dll, const char* name) {
    HMODULE h = GetModuleHandleA(dll);
    if (!h) h = LoadLibraryA(dll);
    return h ? GetProcAddress(h, name) : NULL;
}

BOOL MapImage(BYTE* raw, SIZE_T rawSize, PVOID target, PVOID* outBase) {
    IMAGE_DOS_HEADER* dos = (IMAGE_DOS_HEADER*)raw;
    if (dos->e_magic != IMAGE_DOS_SIGNATURE) return FALSE;
    IMAGE_NT_HEADERS* nt = (IMAGE_NT_HEADERS*)(raw + dos->e_lfanew);
    if (nt->Signature != IMAGE_NT_SIGNATURE) return FALSE;

    SIZE_T imageSize = nt->OptionalHeader.SizeOfImage;
    void* base = VirtualAllocEx(proc, NULL, imageSize,
                                MEM_COMMIT | MEM_RESERVE, PAGE_READWRITE);
    if (!base) return FALSE;

    WriteProcessMemory(proc, base, raw, nt->OptionalHeader.SizeOfHeaders, NULL);
    for (int i = 0; i < nt->FileHeader.NumberOfSections; i++) {
        IMAGE_SECTION_HEADER* s = IMAGE_FIRST_SECTION(nt) + i;
        if (s->SizeOfRawData)
            WriteProcessMemory(proc, (BYTE*)base + s->VirtualAddress,
                               raw + s->PointerToRawData, s->SizeOfRawData, NULL);
    }
    // relocations, imports, per-section protections, TLS, then entry
    *outBase = base;
    return TRUE;
}
```

### Variants

- **Section-backed mapping:** `NtCreateSection(SEC_IMAGE)` + `NtMapViewOfSection` in the target; imports still need resolving. Leaves cleaner VAD entries than private RWX.
- **Process hollowing:** create suspended process, unmap image, write replacement, set entry.
- **Doppelgänging / herpaderping:** use transacted file sections so the on-disk content differs from the mapped content.
- **Initial execution:** `CreateRemoteThread`, `RtlCreateUserThread`, `NtQueueApcThread`, thread hijack (`SuspendThread`/`GetThreadContext`/`SetThreadContext`/`ResumeThread`), `SetWindowsHookEx`, or `NtCreateThreadEx` with a start routine.

## 3. Kernel manual mapping

Kernel-space mapping runs without `NtLoadDriver`:

1. Allocate non-paged/pool memory for the image (`ExAllocatePool2` / `ExAllocatePoolWithTag`).
2. Copy headers/sections; resolve kernel imports (`MmGetSystemRoutineAddress` or export parsing of `ntoskrnl`/`hal`).
3. Apply relocations if base differs.
4. Optionally patch the image (fix up imports, section protections via `MmProtectMdlSystemAddress`).
5. Fabricate a `DRIVER_OBJECT` (set `DriverUnload`, `MajorFunction[]`, `Size`), allocate `DRIVER_OBJECT->DriverExtension` if needed.
6. Call `DriverEntry(DriverObject, RegistryPath)` directly.
7. Handle unload manually — there is no OS-managed unload for a mapped driver.

A kernel mapping is usually driven by an already-loaded vulnerable or BYOVD driver that does the pool allocation and entry call on the mapper's behalf.

### Common pitfalls

- Pool allocations can't be made executable directly on modern Windows (`NX`); use `MmProtectMdlSystemAddress` or an MDL to set execute protection.
- Kernel code referencing globals via relative addressing needs correct relocation + section layout.
- `DriverEntry` may call APIs that expect a properly registered `DriverObject`; a partially fabricated object can crash.
- No `DriverUnload` means no clean teardown — track everything you allocate yourself.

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
- Resolve imports via hash so no readable string table points at your targets; still, the resolved call sites differ from normal loader IAT writes.

## 7. Research note

The HOW of each technique is standard, documented Windows internals. The relevant research question for the corpus is the *detection surface* each step creates, which is what the EAC callback, module-list, VAD, and pool-data paths observe.

**EAC legitimate load vs A1/A2 cheat paths:** [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md).
