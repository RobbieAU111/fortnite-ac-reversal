# Vexora ↔ EAC kernel reference compliance

This matrix maps the imported EAC research docs under [`docs/eac/`](./eac/) to **VexoraDrv** / **vex_mapper** choices. It is design intent for bring-up, not a guarantee against detection.

## Summary

| Doc | EAC / threat model highlight | Vexora stance |
|-----|------------------------------|---------------|
| **11** | Load order, `\Device\…` bring-up, session before game | SCM or manual map **before** Fortnite; salted `\Device\VX_*` symlink (`vexora_protocol.h`) |
| **20** | Cross-check virtual reads vs physical/MMIO IOCTL | **No** usermode IOCTL for physical RAM/MSR; CR3 walk uses internal `MmCopyMemory` / attach only (`vx_memory.c`) |
| **21** | `METHOD_NEITHER`, `0x22E0xx`, per-EPROCESS auth | **`METHOD_BUFFERED` only**, custom `0x8650` IOCTL base; **first opener PID** bound (`VX_CAP_CLIENT_BOUND`) |
| **22** | `DRIVER_LIST`, image path, unsigned broker | Prefer **SCM + on-disk** `.sys` (`VX_CAP_ON_DISK_SCM`); manual map flagged (`VX_CAP_MANUAL_MAP`); no fake LDR story |
| **23** | BYOVD staging, iqvw64e/kdmapper fingerprints | BYOVD **only** for DSE window in mapper; preflight blocks forbidden tool **process names** (`preflight.cpp`) |
| **27** | Full handler bank shapes (VAD, module, hash) | **Minimal** IOCTL set: ping, session, attach, buffered R/W — no VAD dump / module enum IOCTLs |

## IOCTL contrast (doc 21 / 27)

| | EAC `EasyAntiCheat_EOS.sys` | Vexora `VexoraDrv.sys` |
|---|---------------------------|------------------------|
| Transfer | Often `METHOD_NEITHER` | `METHOD_BUFFERED` (`DO_BUFFERED_IO`) |
| Codes | `0x22E007` … `0x22E06B` | `CTL_CODE(0x8650, …)` — see `shared/vexora_protocol.h` |
| Caller auth | `SESSION_AUTH` → `AuthorizedEprocess` on every IOCTL | First successful `IRP_MJ_CREATE` PID; others get `STATUS_ACCESS_DENIED` on open and IOCTL |
| Session IOCTL state | Stateless `CREATE` | Same; binding lives in device extension |

## Physical path (doc 20)

EAC can reason about **who** maps physical pages and whether usermode can drive raw copies. Vexora:

- Exposes only **virtual** R/W with attach + CR3 translation.
- Does **not** export `MAP_PHYSICAL`, port I/O, or MSR IOCTLs (BYOVD-style surface from doc 59 Part 1).

## Integrity / load (doc 22 / 23)

- **On-disk SCM** path gives a normal `Services` registry `ImagePath` and unload path (`DriverUnload` set).
- **Manual map** clears unload, sets `VX_CAP_MANUAL_MAP`, and relies on mapper salt patch — higher exposure to module-list and pool scanners discussed in doc 22.
- Mapper `--check` mirrors doc **1.5**-style launcher tool deny lists (see `mapper/src/preflight.cpp`).

## Verify

```text
tools\bin\vx_probe.exe   → protocol v3, caps: buffered cr3 nocb scm|mmap [bound after open]
```

After opening the device from `vexora-fn.exe`, ping should include **`bound`** (`VX_CAP_CLIENT_BOUND`).