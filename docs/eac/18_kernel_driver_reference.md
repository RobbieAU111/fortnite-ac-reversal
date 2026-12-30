# Kernel driver reference

Architecture and implementation reference for Windows kernel drivers. `[ext]`/`[inf]` — general kernel-development knowledge, not a byte-verified analysis of any specific EAC build.

## 1. Driver anatomy

A WDM/KMDF driver is a PE loaded into kernel address space with a standard entry and dispatch table:

- `DriverEntry(DRIVER_OBJECT*, UNICODE_STRING*)` — the entry point. Sets `DriverUnload` (if unloadable), fills `MajorFunction[]` dispatch pointers, and registers device objects.
- `IoCreateDevice` / `IoCreateSymbolicLink` — creates a `\Device\…` object and a user-visible `\DosDevices\…` / `\??\…` symlink so user-mode can `CreateFile` it.
- `IRP_MJ_CREATE` / `IRP_MJ_CLOSE` / `IRP_MJ_DEVICE_CONTROL` — open/close/IOCTL dispatch.
- `IRP_MJ_DEVICE_CONTROL` handler — reads `IoControlCode`, method, and input/output buffers, switches on the code, returns a status.

### Minimal WDM skeleton

Illustrative skeleton: helper identifiers such as `IOCTL_PING`, `READ_REQ`,
`READ_RESP`, and `HandleRead` are placeholders for the implementer to define.

```c
#include <ntddk.h>

#define DEVICE_NAME L"\\Device\\MyDriver"
#define SYMLINK_NAME L"\\DosDevices\\MyDriver"

static NTSTATUS DispatchCreate(PDEVICE_OBJECT dev, PIRP irp) {
    UNREFERENCED_PARAMETER(dev);
    irp->IoStatus.Status = STATUS_SUCCESS;
    irp->IoStatus.Information = 0;
    IoCompleteRequest(irp, IO_NO_INCREMENT);
    return STATUS_SUCCESS;
}

static NTSTATUS DispatchControl(PDEVICE_OBJECT dev, PIRP irp) {
    PIO_STACK_LOCATION st = IoGetCurrentIrpStackLocation(irp);
    PVOID in = irp->AssociatedIrp.SystemBuffer;
    PVOID out = irp->AssociatedIrp.SystemBuffer;
    ULONG inLen = st->Parameters.DeviceIoControl.InputBufferLength;
    ULONG outLen = st->Parameters.DeviceIoControl.OutputBufferLength;
    ULONG code = st->Parameters.DeviceIoControl.IoControlCode;
    NTSTATUS status = STATUS_INVALID_DEVICE_REQUEST;
    ULONG info = 0;

    switch (code) {
    case IOCTL_PING:
        status = STATUS_SUCCESS;
        break;
    case IOCTL_READ:
        if (inLen < sizeof(READ_REQ) || outLen < sizeof(READ_RESP)) {
            status = STATUS_BUFFER_TOO_SMALL;
            break;
        }
        status = HandleRead((PREAD_REQ)in, (PREAD_RESP)out);
        info = sizeof(READ_RESP);
        break;
    default:
        break;
    }

    irp->IoStatus.Status = status;
    irp->IoStatus.Information = info;
    IoCompleteRequest(irp, IO_NO_INCREMENT);
    return status;
}

static VOID DriverUnload(PDRIVER_OBJECT drv) {
    UNICODE_STRING sym;
    RtlInitUnicodeString(&sym, SYMLINK_NAME);
    IoDeleteSymbolicLink(&sym);
    if (drv->DeviceObject) IoDeleteDevice(drv->DeviceObject);
}

NTSTATUS DriverEntry(PDRIVER_OBJECT drv, PUNICODE_STRING registryPath) {
    UNREFERENCED_PARAMETER(registryPath);
    UNICODE_STRING devName, symName;
    PDEVICE_OBJECT dev = NULL;
    NTSTATUS status;

    RtlInitUnicodeString(&devName, DEVICE_NAME);
    RtlInitUnicodeString(&symName, SYMLINK_NAME);

    status = IoCreateDevice(drv, 0, &devName,
                            FILE_DEVICE_UNKNOWN, 0, FALSE, &dev);
    if (!NT_SUCCESS(status)) return status;
    dev->Flags |= DO_BUFFERED_IO;

    status = IoCreateSymbolicLink(&symName, &devName);
    if (!NT_SUCCESS(status)) { IoDeleteDevice(dev); return status; }

    drv->MajorFunction[IRP_MJ_CREATE] = DispatchCreate;
    drv->MajorFunction[IRP_MJ_CLOSE]  = DispatchCreate;
    drv->MajorFunction[IRP_MJ_DEVICE_CONTROL] = DispatchControl;
    drv->DriverUnload = DriverUnload;
    return STATUS_SUCCESS;
}
```

## 2. IOCTL encoding and buffer methods

- `CTL_CODE(DeviceType, Function, Method, Access)` packs the 32-bit control code.
- Buffer methods: `METHOD_BUFFERED` (system copies I/O into a non-paged buffer — safest), `METHOD_IN_DIRECT`/`METHOD_OUT_DIRECT` (MDL-backed direct I/O), `METHOD_NEITHER` (raw user pointers passed through — must be probed/validated with `ProbeForRead`/`ProbeForWrite` and wrapped in `try/except`).
- Caller validation: capture the requesting process with `PsGetCurrentProcess` / `IoGetRequestorProcess`; compare against an allow-listed EPROCESS or a session token. Per-request checks matter because a device opened once can be used by any handle holder.

### Caller binding pattern

```c
static HANDLE g_client_pid = NULL;

static BOOLEAN CallerAllowed(VOID) {
    HANDLE pid = PsGetCurrentProcessId();
    if (g_client_pid == NULL) return FALSE;
    return pid == g_client_pid;   // first-opener binding
}
```

Bind on the first successful `IRP_MJ_CREATE` by storing `PsGetCurrentProcessId()`, then reject mismatched PIDs on every IOCTL with `STATUS_ACCESS_DENIED`. This is a cheap way to stop any other process that brute-forces the device symlink.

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

### Attach-based read

```c
static NTSTATUS ReadRemote(PEPROCESS target, PVOID addr, PVOID out, SIZE_T size) {
    KAPC_STATE apc;
    NTSTATUS status = STATUS_SUCCESS;

    if (!target || !addr || !out || size == 0 || size > 0x10000)
        return STATUS_INVALID_PARAMETER;

    KeStackAttachProcess(target, &apc);
    __try {
        ProbeForRead(addr, size, 1);
        RtlCopyMemory(out, addr, size);
    } __except (EXCEPTION_EXECUTE_HANDLER) {
        status = GetExceptionCode();
    }
    KeUnstackDetachProcess(&apc);
    return status;
}
```

## 5. Integrity, signing, and load

- Kernel drivers must be Authenticode-signed under the Windows driver signing policy; test signing and debug boot lower this bar but are detectable.
- DSE (`g_CiOptions`) and HVCI/VBS gate which images can load into the kernel.
- Load paths: service (`NtLoadDriver` with a `Services\…\ImagePath`), or manual mapping (bypasses the loader — leaves different artifacts in module lists, pool, and VAD). Full taxonomy: [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md).
- `DriverObject->DriverUnload` and a clean unload path matter for on-disk/SM service loads; manual-mapped images have no unload registration.

## 6. Hardening and failure modes

- Validate every buffer and length; fail closed on invalid input instead of trusting user pointers.
- Bound all reads/writes and loop counts; reject out-of-range addresses.
- Use `METHOD_BUFFERED` unless direct I/O is required, and never expose raw physical-memory, port I/O, or MSR access unless the design genuinely needs it.
- Release every reference (`ObDereferenceObject`) and unregister every callback on unload.
- Avoid RWX allocations and direct kernel text patching — both are integrity-scan targets.
- Use `PAGED_CODE()` where appropriate, and never block in a `>= DISPATCH_LEVEL` context.

## 7. Build profile

- **Toolchain:** WDK + MSVC (`cl.exe`, `link.exe`) or KMDF project in Visual Studio; `DriverEntry` linked as `/ENTRY:DriverEntry`.
- **Link libs:** `ntoskrnl.lib`, `fltMgr.lib` (minifilter), `wdmsec.lib` (security descriptors).
- **INF:** a `.inf` with `AddService` + `StartType=3` (demand start) for SCM-based loads.
- **Static checks:** `/W4 /WX`, Code Analysis, Driver Verifier (`verifier.exe`).

## 8. Detection surface summary

| Surface | What is observed |
|---|---|
| Device open | `\Device\…` symlink open, handle access rights |
| IOCTL traffic | control code ranges, method, sizes, caller identity |
| Module list | loaded driver base, image path, size, hash |
| Callbacks | registered callback table dump |
| Integrity | PE header walk, text hash, deleted-file driver check |
| Memory | physical-memory IOCTL usage, page-table access patterns |
