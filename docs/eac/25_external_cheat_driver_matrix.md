---
title: External cheat + driver matrix (Fortnite EAC)
layer: cheat-arch
last_updated: 2026-12-31
evidence: [inf] cross-walk to [byte] digest
---

# External cheat + driver matrix (Fortnite EAC)

Maps **external** Fortnite cheat tiers to kernel driver choices and **kick/refusal** triggers observed in the corpus ([`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md), [`10_cheat_architectures.md`](10_cheat_architectures.md)). Use as a research planning table — not a shopping list.

**Driver load techniques × external/internal stacks (X1–X3, I1–I2, H1):** [`62_driver_loading_for_external_internal_stacks.md`](62_driver_loading_for_external_internal_stacks.md) · [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md).

---

## Tier overview

| Tier | Memory access | Typical driver role | EAC ring0 focus |
|------|---------------|---------------------|-----------------|
| **A** User-mode only | `ReadProcessMemory` / driverless | None | Handle access, Ob callbacks |
| **B** Signed helper | Legit vendor IOCTL (diagnostic) | Physical/virtual read primitive | DRIVER_LIST + WDAC match |
| **C** BYOVD + mapper | Manual-mapped read driver | Map once per boot | Missing module + pool scan |
| **D** Custom signed (test) | SCM-loaded | `NtLoadDriver` path | Authenticode + path |
| **E** HV / DMA | Host or FPGA | No game-process driver | PCIe / VM / timing |

**HWID spoofer** is orthogonal: tier **S** (spoof-only mapped driver + user registry). Mixing **S + C** in one session doubles manual-map exposure.

---

## Tier C — external read (most common research row)

### Minimal driver surface (lower kick rate in lab)

- **One** mapped image; no `\\.\` symlink if possible (no usermode `CreateFile` to cheat device from game account).
- Read via **shared section** or **pipe** from a high-integrity broker process, not IOCTL from `FortniteClient` ACL.
- No write to game `.text` from driver (integrity_worker hashes).
- **CR3** walk or `MmCopyVirtualMemory` only from broker; rate-limit reads (scan_worker ~2s rotation).

### High kick rate (documented failure modes)

| Feature | Detection lane |
|---------|----------------|
| IOCTL `MAP_PHYSICAL` to usermode | DMA / physical path correlation ([`02_physical_memory_paths.md`](02_physical_memory_paths.md)) |
| RWX user-mode allocation + thread hijack | Module / thread integrity |
| Second mapped driver (spoofer + cheat) | Pool + callback enumeration |
| Hook EAC driver dispatch | Self-check / integrity |
| Fake signed PDB or mismatch timestamp | PE integrity |

---

## Tier S — HWID spoofer only

See [`24_driver_stack_hwid_fortnite.md`](24_driver_stack_hwid_fortnite.md). Summary:

- Hooks: `disk`, `storport`, `stornvme`, NDIS dispatch, SMBIOS RAM.
- No game memory APIs.
- User-mode registry + RSMB after map when `SKIP_KERNEL_REGISTRY`.

**Fortnite-specific:** env_worker compares disk/MAC/SMBIOS/`MachineGuid` — partial spoof reads as drift kick, not HWID ban immediately.

---

## Launcher vs in-match

| Stage | What fires | Driver implication |
|-------|------------|---------------------|
| Pre-game launcher | 62× `error_*`, CDN sig, process blocklist | BYOVD hash, HVCI, known tools |
| Service start | TPM / attestation setup | TPM lane separate from disk spoof |
| First 60s | scan_worker + integrity_worker | Cheat image presence |
| Steady state | env_worker 30s | HWID drift |
| Exit | `ErrRpt_*` registry | Cleaner before next account |

---

## Recommended research matrix (rows)

| Row ID | Spoof | Cheat tier | Reboot between | Metric |
|--------|-------|------------|----------------|--------|
| R0 | Off | Off | — | Baseline telemetry |
| R1 | S full | Off | After spoof | Launcher + WMI only |
| R2 | S full | C minimal read | Reboot after S | Time-to-kick |
| R3 | S full | C + bad BYOVD | — | Launcher refusal (expected) |
| R4 | Partial (disk only) | Off | — | env_worker drift timing |

Log `SessionId`, approximate kick delay, and whether scope is account vs HWID `[ext]`.

---

## Hypervisor / DMA (tiers E)

Digest §2.1 lists **HV/VM** and **DMA/PCIe** lanes. HWID spoof does not sanitize:

- FPGA bus-master presence
- CPUID `0x40000000` hypervisor brand
- IOMMU / VT-d policy

Document HV/DMA on separate rows from tier S.

---

## Cross-links

- [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md)
- [`20_hypervisor_reference.md`](20_hypervisor_reference.md)
- [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md)