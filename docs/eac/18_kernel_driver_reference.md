# Kernel driver reference

Architecture reference for Windows kernel drivers as they relate to the EAC research corpus. `[ext]`/`[inf]` — this is general kernel-development knowledge, not a byte-verified analysis of any specific EAC build.

## 1. Driver anatomy

A WDM/KMDF driver is a PE loaded into kernel address space with a standard entry and dispatch table:

- `DriverEntry(DRIVER_OBJECT*, UNICODE_STRING*)` — the entry point. Sets `DriverUnload` (if unloadable), fills `MajorFunction[]` dispatch pointers, and registers device objects.
- `IoCreateDevice` / `IoCreateSymbolicLink` — creates a `\Device\…` object and a user-visible `\DosDevices\…` / `\??\…` symlink so user-mode can `CreateFile` it.
- `IRP_MJ_CREATE` / `IRP_MJ_CLOSE` / `IRP_MJ_DEVICE_CONTROL` — open/close/IOCTL dispatch.
- `IRP_MJ_DEVICE_CONTROL` handler — reads `IoControlCode`, method, and input/output buffers, switches on the code, returns a status.

## 2. IOCTL encoding and buffer methods

- `CTL_CODE(DeviceType, Function, Method, Access)` packs the 32-bit control code.
- Buffer methods: `METHOD_BUFFERED` (system copies I/O into a non-paged buffer — safest), `METHOD_IN_DIRECT`/`METHOD_OUT_DIRECT` (MDL-backed direct I/O), `METHOD_NEITHER` (raw user pointers passed through — must be probed/validated with `ProbeForRead`/`ProbeForWrite` and wrapped in `try/except`).
- Caller validation: capture the requesting process with `PsGetCurrentProcess` / `IoGetRequestorProcess`; compare against an allow-listed EPROCESS or a session token. Per-request checks matter because a device opened once can be used by any handle holder.

## 3. Callback registration surfaces

- `ObRegisterCallbacks` — process/thread/handle operation callbacks (can strip handle rights).
- `PsSetCreateProcessNotifyRoutineEx` — process create/exit notifications.
- `PsSetLoadImageNotifyRoutine` — image load notifications (module enumeration, integrity).
- `PsSetCreateThreadNotifyRoutine` — thread create/exit.
- `FltRegisterFilter` — file-system minifilter (file IRP interception, path policy).
- `CmRegisterCallbackEx` — registry callbacks.
- `KeRegisterBugCheckCallback`, shutdown/notify callbacks — lifecycle hooks.

## 4. Memory and process primitives

- Address spaces: `EPROCESS` → `KPROCESS` → `PCID`/CR3; walking page tables (PML4 → PDPT → PD → PT) translates virtual to physical.
- `MmCopyVirtualMemory` — copies between two processes' address spaces; requires the source process reference and target process.
- `KeStackAttachProcess` / `KeUnstackDetachProcess` — attach to a target address space for local access.
- `MmGetSystemRoutineAddress`, `MmCopyMemory` — resolve/copy kernel memory.
- IRQL discipline: touching paged memory at `>= DISPATCH_LEVEL` faults; keep heavy work at `PASSIVE_LEVEL`.

## 5. Integrity, signing, and load

- Kernel drivers must be Authenticode-signed under the Windows driver signing policy; test signing and debug boot lower this bar but are detectable.
- DSE (`g_CiOptions`) and HVCI/VBS gate which images can load into the kernel.
- Load paths: service (`NtLoadDriver` with a `Services\…\ImagePath`), or manual mapping (bypasses the loader — leaves different artifacts in module lists, pool, and VAD).
- `DriverObject->DriverUnload` and a clean unload path matter for on-disk/SM service loads; manual-mapped images have no unload registration.

## 6. Hardening and failure modes

- Validate every buffer and length; fail closed on invalid input instead of trusting user pointers.
- Bound all reads/writes and loop counts; reject out-of-range addresses.
- Use `METHOD_BUFFERED` unless direct I/O is required, and never expose raw physical-memory, port I/O, or MSR access unless the design genuinely needs it.
- Release every reference (`ObDereferenceObject`, `PsGetProcessExitStatus` paths) and unregister every callback on unload.
- Avoid RWX allocations and direct kernel text patching — both are integrity-scan targets.

## 7. Detection surface summary

| Surface | What is observed |
|---|---|
| Device open | `\Device\…` symlink open, handle access rights |
| IOCTL traffic | control code ranges, method, sizes, caller identity |
| Module list | loaded driver base, image path, size, hash |
| Callbacks | registered callback table dump |
| Integrity | PE header walk, text hash, deleted-file driver check |
| Memory | physical-memory IOCTL usage, page-table access patterns |
