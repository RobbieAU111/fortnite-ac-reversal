# EAC-EOS research bundle

Pinned reference corpus for Fortnite's Easy Anti-Cheat EOS deployment. Read the digest first, then jump to the layer you are reversing.

| File | Topic |
|------|-------|
| [01_driver_load_and_init.md](01_driver_load_and_init.md) | Driver load, `DriverEntry`, service registration, device creation, callback order |
| [02_physical_memory_paths.md](02_physical_memory_paths.md) | Physical/MMIO access routes and how EAC correlates them |
| [03_ioctl_surface.md](03_ioctl_surface.md) | `\Device\EasyAntiCheat_EOS`, per-EPROCESS auth, `0x22E0xx` bank |
| [04_kernel_module_integrity.md](04_kernel_module_integrity.md) | Load-image callback, image hashing, integrity rescan |
| [05_historical_bypass_surface_kernel.md](05_historical_bypass_surface_kernel.md) | Historical kernel bypass categories and EAC counters |
| [06_ioctl_handlers_full_walk.md](06_ioctl_handlers_full_walk.md) | Full handler-level IOCTL walk |
| [07_ban_taxonomy.md](07_ban_taxonomy.md) | EOS action reasons, scopes, enforcement timing |
| [08_hwid_fingerprinting.md](08_hwid_fingerprinting.md) | HWID collection machinery, composite model, spoofing surface |
| [09_cleaner_ban_traces.md](09_cleaner_ban_traces.md) | On-disk, registry, service, and event-log traces |
| [10_cheat_architectures.md](10_cheat_architectures.md) | Cheat tiers (kernel, HV, SMM, UEFI, DMA, kmbox, GPU) and detection surface |
| [13_fortnite_eac_detections_digest.md](13_fortnite_eac_detections_digest.md) | Full reversal digest and mental model |
| [14_kernel_refs_matrix.md](14_kernel_refs_matrix.md) | Research-to-driver compliance matrix |
| [16_eac_architecture_notes.md](16_eac_architecture_notes.md) | General public-knowledge EAC-EOS architecture notes |
| [17_re_tooling_and_workflow.md](17_re_tooling_and_workflow.md) | Research method and tooling workflow |
| [18_kernel_driver_reference.md](18_kernel_driver_reference.md) | Windows kernel driver architecture, IOCTLs, callbacks, integrity |
| [19_manual_mapper_reference.md](19_manual_mapper_reference.md) | Manual mapping concepts, steps, and detection artifacts |
| [20_hypervisor_reference.md](20_hypervisor_reference.md) | VT-x/SVM hypervisor architecture, EPT, detection signals |
| [21_external_aim_methods_reference.md](21_external_aim_methods_reference.md) | External aim-assist architecture, math, input paths, features |
| [22_source_cross_reference.md](22_source_cross_reference.md) | Consolidated notes from two public EAC reversal write-ups (provenance + conflicts) |
| [23_spoofer_layers_fortnite_eac.md](23_spoofer_layers_fortnite_eac.md) | HWID spoofer layers, anchors, Win11 26H2, WMI disk triage, env_worker drift |
| [24_driver_stack_hwid_fortnite.md](24_driver_stack_hwid_fortnite.md) | HWID-only driver hook graph, BYOVD hygiene, hooks that cause kicks/BSOD |
| [25_external_cheat_driver_matrix.md](25_external_cheat_driver_matrix.md) | External cheat tiers + driver surface vs EAC launcher/kick lanes |
| [26_eac_overlay_detection_surfaces.md](26_eac_overlay_detection_surfaces.md) | HWND/overlay rules (`0x13`), DXGI/WGC capture (`0x1B`), research methodology |
| [27_aim_input_integrity_and_detection.md](27_aim_input_integrity_and_detection.md) | `input_worker`, `0x1A` / rules `0x80`, why “UD aim” is a compound claim |
| [28_memory_aim_detection.md](28_memory_aim_detection.md) | Internal/memory aim, silent aim class, `0x10`/`0x14`/integrity vs server |
| [29_fortnite_epic_eac_trace_catalog.md](29_fortnite_epic_eac_trace_catalog.md) | Master Fortnite + Epic + EAC filesystem/registry/IPC/network/DFIR catalog |
| [30_detection_and_traces_index.md](30_detection_and_traces_index.md) | Master index: aim + overlay + memory + traces reading order |

## Evidence tags used in the corpus

- `[byte]` — carved from shipped PEs / byte-verified in the pinned binaries
- `[observed]` — live capture from a host running Fortnite/EAC
- `[inf]` — structure inference
- `[ext]` — public EOS/Epic contract or public documentation

## Provenance note

Some docs cite external source-corpus files by name (for example
`ARCHITECTURAL_FACTS.md`, `EAC_MASTER_DOSSIER.md`, `CORRECTIONS.md`). Those
files belong to the original research workspace and are not part of this
repository; they are listed for provenance only. Treat per-doc facts as
sourced from that workspace and re-verify against a pinned binary before
relying on them.
