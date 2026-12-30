# Fortnite EAC-EOS Reversal & Cheat Architecture Research

Knowledge base for reverse engineering Easy Anti-Cheat (EAC-EOS) as deployed with Fortnite, plus architecture notes for external cheats, internal cheats, emulation targets, and HWID spoofers.

The corpus is pinned mostly to the **Dec 2026 Fortnite EAC-EOS build** (`EasyAntiCheat_EOS.sys`, ~46 MiB; `EasyAntiCheat_EOS.exe`; CDN blob `easyanticheat_x64.eac`). Build-specific facts are tagged where the source docs tag them: `[byte]`, `[observed]`, `[inf]`, `[ext]`. Re-verify against the live binary before relying on any offset or handler.

## Start here

1. [`docs/eac/13_fortnite_eac_detections_digest.md`](docs/eac/13_fortnite_eac_detections_digest.md) — end-to-end mental model: launcher/service/driver/game pipeline, detection rings, enforcement, ban timing.
2. [`docs/eac/03_ioctl_surface.md`](docs/eac/03_ioctl_surface.md) — pinned IOCTL surface, device object, per-EPROCESS authorization, `0x22E0xx` handler bank.
3. [`docs/eac/06_ioctl_handlers_full_walk.md`](docs/eac/06_ioctl_handlers_full_walk.md) — handler-level walk.
4. [`docs/eac/01_driver_load_and_init.md`](docs/eac/01_driver_load_and_init.md) — service registration, `DriverEntry`, callback order, early self-checks.
5. [`docs/eac/10_cheat_architectures.md`](docs/eac/10_cheat_architectures.md) — kernel, hypervisor, SMM, UEFI, DMA, kmbox, GPU cheat tiers and EAC detection surface per layer.
6. [`docs/eac/08_hwid_fingerprinting.md`](docs/eac/08_hwid_fingerprinting.md) — HWID collection machinery, composite model, spoofer surface.
6b. [`docs/eac/23_spoofer_layers_fortnite_eac.md`](docs/eac/23_spoofer_layers_fortnite_eac.md) — Fortnite spoofer layer model, anchors, 26H2 notes.
6c. [`docs/eac/24_driver_stack_hwid_fortnite.md`](docs/eac/24_driver_stack_hwid_fortnite.md) — HWID driver hooks vs tool kicks.
6d. [`docs/eac/25_external_cheat_driver_matrix.md`](docs/eac/25_external_cheat_driver_matrix.md) — external cheat + driver research matrix.
6e. [`docs/eac/26_eac_overlay_detection_surfaces.md`](docs/eac/26_eac_overlay_detection_surfaces.md) — overlay HWND + frame capture detection.
6f. [`docs/eac/27_aim_input_integrity_and_detection.md`](docs/eac/27_aim_input_integrity_and_detection.md) — aim input integrity vs EAC (`input_worker`, `0x1A`).
6g. [`docs/eac/28_memory_aim_detection.md`](docs/eac/28_memory_aim_detection.md) — memory / internal aim and EAC detection.
7. [`docs/eac/30_detection_and_traces_index.md`](docs/eac/30_detection_and_traces_index.md) — **index** for aim, overlay, memory aim, and traces.
7a. [`docs/eac/29_fortnite_epic_eac_trace_catalog.md`](docs/eac/29_fortnite_epic_eac_trace_catalog.md) — full local trace catalog (Fortnite + Epic + EAC).
7b. [`docs/eac/09_cleaner_ban_traces.md`](docs/eac/09_cleaner_ban_traces.md) — on-disk, registry, service, and event-log traces (expanded notes).
8. [`docs/eac/16_eac_architecture_notes.md`](docs/eac/16_eac_architecture_notes.md) — general public-knowledge architecture notes.

## Repository map

```
docs/
  CONNECT_GITHUB.md                 repo connection and push auth notes
  eac/
    README.md                       index of the EAC research bundle
    01_driver_load_and_init.md
    02_physical_memory_paths.md
    03_ioctl_surface.md
    04_kernel_module_integrity.md
    05_historical_bypass_surface_kernel.md
    06_ioctl_handlers_full_walk.md
    07_ban_taxonomy.md
    08_hwid_fingerprinting.md
    09_cleaner_ban_traces.md
    10_cheat_architectures.md
    13_fortnite_eac_detections_digest.md
    14_kernel_refs_matrix.md
    16_eac_architecture_notes.md
    17_re_tooling_and_workflow.md
    18_kernel_driver_reference.md
    19_manual_mapper_reference.md
    20_hypervisor_reference.md
    21_external_aim_methods_reference.md
    22_source_cross_reference.md
  ARCHITECTURE.md                   external/internal/emulator/spoofer notes
  SPOOFING.md                       HWID spoofer design and detection surfaces
  OFFSETS.md                        offset pipeline overview
notes/
  README.md                         raw findings and experiment log format
```

## Research method

- **Static:** IDA/Ghidra on `EasyAntiCheat_EOS.sys`; start from imports, `DriverEntry`, device creation, dispatch table, callback registration, and hash-resolved `ntoskrnl` imports.
- **Dynamic:** WinDbg kernel debugging, WinObj, DeviceTree, Process Monitor, API Monitor, ETW, pool tags, and driver load/unload traces.
- **Differential:** compare pinned build hashes across Fortnite releases; track handler RVAs, IOCTL code ranges, and service/device names.
- **Behavioral:** inspect user-mode service/launcher binaries, named pipes (`EACP`), named sections (`Global\EasyAntiCheat_EOSBin`), TPM attestation, and telemetry.
- **Offset pipeline:** dump the target's IL2CPP metadata/script JSON, resolve field RVAs, normalize to a versioned table, and record the build identifier/hash alongside it.

## Status

- Remote: `https://github.com/RobbieAU111/fortnite-ac-reversal.git`
- Working tree: populated and pushed to `main`.
- Next research passes: validate current-build IOCTL/handler table and re-derive offsets against a pinned binary.
