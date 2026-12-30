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
| [11_egirl_live_eac_traces.md](11_egirl_live_eac_traces.md) | Live registry/filesystem/binary carve traces |
| [12_egirl_traces_complete.md](12_egirl_traces_complete.md) | Complete trace surface, tiers A-E |
| [13_fortnite_eac_detections_digest.md](13_fortnite_eac_detections_digest.md) | Full reversal digest and mental model |
| [14_kernel_refs_matrix.md](14_kernel_refs_matrix.md) | Research-to-driver compliance matrix |
| [15_vexora_stack.md](15_vexora_stack.md) | Concrete external + kernel-broker stack mapping |

## Evidence tags used in the corpus

- `[byte]` — carved from shipped PEs / byte-verified in the pinned binaries
- `[observed]` — live capture from a host running Fortnite/EAC
- `[inf]` — structure inference
- `[ext]` — public EOS/Epic contract or public documentation
