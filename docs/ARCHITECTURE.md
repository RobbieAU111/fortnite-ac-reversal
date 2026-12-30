# Cheat, emulator, and spoofer architecture notes

These notes map the EAC research bundle to concrete build surfaces. They are working design guidance for controlled research and testing, not a claim that any variant survives the current build.

## 1. External cheat

The external model keeps game memory access outside the Fortnite process.

```
[FortniteClient-Win64-Shipping.exe]
        ^  read/write via broker
        |
[user-mode client] --IOCTL--> [kernel memory broker .sys]
        |
        +--> DXGI/ImGui overlay (separate transparent window)
        +--> input path (SendInput / relative mouse / kernel mouse)
```

Key pieces:

- **Process discovery:** snapshot process list, match `FortniteClient-Win64-Shipping.exe`, PID + base.
- **Module base:** PEB `Ldr` walk or kernel module list; prefer read-only queries against target.
- **Memory broker:** bounded reads/writes; validate sizes and addresses; fail closed on invalid handles/pointers. Prefer `METHOD_BUFFERED` IOCTLs, custom code range, first-opener binding (see `03_ioctl_surface.md` and `14_kernel_refs_matrix.md`).
- **Schema/offsets:** versioned table keyed by game build. Never mix offsets across builds.
- **Overlay:** topmost layered window, DWM composition, stream-proof where needed; avoid hooks inside the game process. EAC surfaces: [`eac/26_eac_overlay_detection_surfaces.md`](eac/26_eac_overlay_detection_surfaces.md) (`scan_worker` / `0x13`, `capture_worker` / `0x1B`, rules `0x20`–`0x21`).
- **Input:** relative movement with per-tick smoothing; kernel mouse path writes `MOUSE_INPUT_DATA` into the mouclass path rather than injecting into the game. Integrity lens: [`eac/27_aim_input_integrity_and_detection.md`](eac/27_aim_input_integrity_and_detection.md); math/backends: [`eac/21_external_aim_methods_reference.md`](eac/21_external_aim_methods_reference.md).
- **Detection surface:** process handle access attempts, suspicious tool process names, unsigned kernel broker, manual-map artifacts, physical-memory IOCTLs, injected input flags.

## 2. Internal cheat

The internal model runs code inside the Fortnite process.

- **Injection:** manual mapping, thread hijack, APC, `SetWindowsHookEx`, or loader-based injection into the shipping executable. Each leaves different VAD/LDR/thread-start artifacts.
- **Framework:** IL2CPP runtime resolution: `GameAssembly.dll`, `il2cpp_*` exports, metadata registration, class/field lookup, static fields via `Il2CppClass.static_fields`.
- **Hooking:** inline/trampoline hooks on Unity/IL2CPP methods, engine functions, or renderer callbacks. Preserve prologue bytes, use trampolines, and avoid RWX pools.
- **Feature surface:** entity iteration, bone matrices, visibility, aim/trigger, loot, world-to-screen.
- **Memory aim:** writes to control/camera rotation or weapon trace path inside the process (includes silent-aim class behaviors). Detection: [`eac/28_memory_aim_detection.md`](eac/28_memory_aim_detection.md).
- **Detection surface:** module list deltas, VAD permissions (RWX/private exec), thread start address, memory scans, stack integrity, hook checks, manual-map indicators.

## 3. Emulator research

Two distinct meanings; keep them separate:

- **Android emulator target:** BlueStacks/LDPlayer/MuMu/Android Studio images. Document hypervisor indicators, GPU/CPU model strings, sensor sets, ADB/Magisk/root artifacts, and how EAC/EOS treats emulated Android devices if the title is mobile.
- **Execution emulation for analysis:** use a disposable VM or emulator to unpack/observe EAC user-mode components without touching the host. Record hypervisor/VM detection signals and avoid confusing analysis snapshots with live targets.

For desktop Fortnite, "emulator" is not a supported execution path; the practical equivalent is a research VM for static/dynamic analysis.

## 4. Spoofer

See [`SPOOFING.md`](SPOOFING.md) for the identifier inventory, kernel hooks, storage/NDIS/SMBIOS/TPM surfaces, and detection checks.

Fortnite-focused extensions:

- [`eac/23_spoofer_layers_fortnite_eac.md`](eac/23_spoofer_layers_fortnite_eac.md) — anchors, env_worker drift, Win11 26H2, WMI disk triage.
- [`eac/24_driver_stack_hwid_fortnite.md`](eac/24_driver_stack_hwid_fortnite.md) — HWID-only hook graph and kick avoidance.
- [`eac/25_external_cheat_driver_matrix.md`](eac/25_external_cheat_driver_matrix.md) — separating spoof tier **S** from read tier **C** on test rows.

## 5. Testing ladder

1. Static map of driver/service/launcher binaries.
2. User-mode only observations (services, registry, files, named objects).
3. Kernel debugging in a disposable VM.
4. External broker with no game running.
5. Single-player/offline or sandbox target where available.
6. Live title only after audit of detection surfaces and rollback plan.

Record build hash, driver hash, timestamp, and observed changes for every test row in `notes/`.
