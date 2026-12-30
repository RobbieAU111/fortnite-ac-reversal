# RE tooling and workflow

Practical workflow for reversing an EAC-EOS build. Pairs with the pinned corpus; use it to reproduce findings on a fresh pin.

## 1. Build acquisition and pinning

- Record the Fortnite build identifier and hashes of `FortniteClient-Win64-Shipping.exe`, `GameAssembly.dll`, `EasyAntiCheat_EOS.sys`, `EasyAntiCheat_EOS.exe`, and the CDN module blob.
- Store the hashes in `notes/` before touching any disassembler so every claim is tied to a build.
- Copy binaries to a local vault; keep large dumps out of git.

## 2. Static analysis (driver)

- Load `EasyAntiCheat_EOS.sys` in IDA/Ghidra with the correct loader; apply symbols if available.
- Walk imports → `DriverEntry` → device creation (`IoCreateDevice` / `IoCreateSymbolicLink`) → `IRP_MJ_DEVICE_CONTROL` dispatch → callback registration (`ObRegisterCallbacks`, `PsSetLoadImageNotifyRoutine`, `PsSetCreateProcessNotifyRoutine`, minifilter registration).
- Map the IOCTL handler switch: decode the code range, note per-EPROCESS auth checks, and record handler shapes (read, enumerate, hash, self-check).
- Identify hash-resolved `ntoskrnl` imports and string tables (rules, error keys, blacklists).

## 3. Static analysis (user-mode)

- Inspect the service, launcher, and in-game module for named pipes, named sections, event names, and framing.
- Identify the EOS client interface exports (`EOS_AntiCheatClient_*`) and how the game calls the module.
- Note error-key string tables and preflight gates in the launcher.

## 4. Dynamic analysis

- Use a disposable VM with kernel debugging (WinDbg over network/pipe), WinObj, DeviceTree, Process Monitor, API Monitor, and ETW.
- Trace driver load/unload, device open, IOCTL traffic, named-pipe frames, and registry writes.
- Capture pool tags and allocation patterns; compare against static handler shapes.
- Never run captures on a daily-driver host; snapshot and roll back.

## 5. Differential analysis

- Diff consecutive build hashes; track handler RVAs, IOCTL code ranges, service/device names, and rule constants.
- Note which tables are structural (stable) vs rotated (per-CDN).
- Record signature/material constants separately from addresses.

## 6. Documentation rules

- Tag every claim: `[byte]` (carved from pinned PE), `[observed]` (live capture), `[inf]` (structure inference), `[ext]` (public contract).
- One finding per row in `notes/` with date, host/VM, Windows build, and binary hashes.
- Re-derive any table you intend to rely on; never copy values across builds.
