# EAC kernel reference matrix

Cross-reference of the EAC-EOS kernel and driver research bundled under [`docs/eac/`](./). Each row maps an EAC surface to its research doc and the design implication for anyone building a test stack.

## Summary

| Doc | EAC / threat model highlight | Design implication |
|-----|------------------------------|--------------------|
| **01** | Load order, `\Device\…` bring-up, session before game | Driver must be up before the title; device object is created during init |
| **02** | Cross-check virtual reads vs physical/MMIO | EAC correlates virtual reads against physical/MMIO access routes |
| **03** | `METHOD_NEITHER`/buffered mix, `0x22E0xx`, per-EPROCESS auth | Caller identity is checked per request; IOCTL surface is the primary kernel entry |
| **04** | `DRIVER_LIST`, image path, unsigned modules | Loaded-module enumeration runs on a rescan; unsigned modules stand out |
| **05** | BYOVD staging, driver fingerprints | Vulnerable-driver drops are enumerated and hashed; deleted-file drivers flagged |
| **06** | Full handler bank shapes (VAD, module, hash) | Handler table exposes the read surface EAC uses to inspect targets |
| **23** | env_worker SMBIOS/MAC/disk/MachineGuid drift | Spoof all anchors from one seed; RSMB + storport on Win11 26H2 |
| **24** | DRIVER_LIST + manual-map on multi-map sessions | HWID-only image; disk+storport hooks; no game-memory IOCTL |
| **25** | scan_worker / integrity_worker vs driver surface | Separate research rows for tier S spoof vs tier C read |

## IOCTL contrast

| | EAC `EasyAntiCheat_EOS.sys` |
|---|----------------------------|
| Transfer | Often `METHOD_NEITHER`; some buffered |
| Codes | `0x22E007` … `0x22E06B` (build-rotated) |
| Caller auth | `SESSION_AUTH` → `AuthorizedEprocess` on every IOCTL |
| Session IOCTL state | Stateless `CREATE`; per-EPROCESS authentication state |

## Physical path (doc 02)

EAC can reason about who maps physical pages and whether user-mode can drive raw copies. Any design that exposes virtual-only access with CR3 translation avoids exporting `MAP_PHYSICAL`, port I/O, or MSR IOCTLs.

## Integrity / load (doc 04 / 05)

- On-disk SCM load gives a normal `Services` registry `ImagePath` and unload path.
- Manual-mapped modules raise module-list and pool-scanner exposure.
- Driver file paths and hashes are cross-checked against the rules feed.
