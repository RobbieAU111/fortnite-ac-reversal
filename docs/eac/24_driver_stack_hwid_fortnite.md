---
title: Driver stack guide — HWID spoofing vs EAC kicks
layer: kernel
last_updated: 2026-12-31
evidence: [inf] + corpus cross-refs [byte]
---

# Driver stack guide — HWID spoofing vs EAC kicks

How to build a **HWID-only** kernel module for Fortnite EAC research without blending in cheat-driver signals that trigger **immediate** `DRIVER_LIST`, integrity, or pool-scanner hits. Pair with [`23_spoofer_layers_fortnite_eac.md`](23_spoofer_layers_fortnite_eac.md).

---

## 1. Separation of concerns

| Image | Allowed in HWID driver | Belongs in cheat-read driver |
|-------|------------------------|------------------------------|
| IOCTL to user cheat | **No** | Yes (separate device) |
| `MmCopyVirtualMemory` / CR3 walk | **No** | Research target |
| RWX pool + trampolines in game process | **No** | High detection |
| Hook `disk` / `storport` / NDIS completion | Yes | Rarely |
| SMBIOS map patch | Yes | No |
| Inline hook `ntoskrnl` / `ndis` text | **Avoid** | N/A |

EAC correlates **unsigned modules + suspicious IOCTL surfaces + HWID hooks** in one PE. Keeping the spoofer minimal reduces cross-feature fingerprinting.

---

## 2. BYOVD / mapper hygiene (launch refusal vs in-game kick)

From [`10_cheat_architectures.md`](10_cheat_architectures.md) and digest §2.3:

| Mistake | EAC-facing outcome |
|---------|-------------------|
| Stock `iqvw64e.sys` + public kdmapper | Driver hash / device `\Device\Nal` — launcher or early session |
| Same BYOVD used daily | rules.bin `0x30`–`0x32` class hits |
| Mapper drops `.sys` to `Downloads` or temp | Path + deleted-file driver flags |
| Map **cheat** then map **spoofer** in one session | Two anonymous images; pool tags |

**Research practice:** rotate BYOVD only in labeled VMs; record hash + load time per test row; prefer one map per boot for the HWID image only.

---

## 3. Hook graph (Fortnite disk + WMI)

Install order (all on **existing** driver objects — no new `\Device\` for HWID if avoidable):

```
\Driver\Disk
  IRP_MJ_DEVICE_CONTROL  → storage IOCTL completions
  IRP_MJ_SYSTEM_CONTROL  → WMI output post-process (≥512 B identify buffers)

\Driver\storport
  IRP_MJ_DEVICE_CONTROL  → MSFT_PhysicalDisk path (NGUID strings)

\Driver\stornvme  (NVMe systems)
  IRP_MJ_DEVICE_CONTROL  → protocol / pass-through

\Driver\storahci  (SATA legacy)
  IRP_MJ_DEVICE_CONTROL  → same handler table
```

### 3.1 IOCTL completion rules

- Prefer **IO completion routines** over synchronous post-call unless IOCTL is known sync (`SMART_RCV_DRIVE_DATA`).
- Guard **reentrancy** (`g_HookDepth`); pass-through when depth > 1.
- `METHOD_NEITHER`: never touch `UserBuffer` at elevated IRQL — EAC also reasons about IOCTL methods ([`03_ioctl_surface.md`](03_ioctl_surface.md)).
- After structured spoof, run **formatted serial scan** for `####_####_####_####.` in the output buffer (fixes PhysicalDisk-only leaks).

### 3.2 Disk index

`DeviceExtension[147]` disk number (disk FDO) may be **wrong** on storport PDOs — use index `0` or derive from `IoGetDeviceProperty` when extension layout fails; inconsistent index is better than no hook.

---

## 4. SMBIOS driver path

1. Resolve `WmipSMBiosTablePhysicalAddress` + length via `WmipGetSMBiosTableData` scan ([`23`](23_spoofer_layers_fortnite_eac.md) §3.1).
2. `MmMapIoSpace` → walk types 1/2/3/17 → unmap.
3. Patch `WmipSysIdUuid` global if resolved.
4. On mapped load: **skip** `ZwSetValueKey` to `mssmbios` — user RSMB layer publishes instead.

**Do not** patch SMBIOS type 4 CPU strings for Fortnite rows unless testing CPU fingerprint — leaves readable CPU in UI, fewer integrity mismatches.

---

## 5. MAC driver path

| Approach | Win11 24H2–26H2 |
|----------|------------------|
| Registry `NetworkAddress` only | Works; may lag live stack |
| NDIS OID completion on dispatch list | Preferred live path |
| `ndis.sys` inline prologue hook | **Disable** — trap / KMODE |

Mapped flag: user-mode elevated MAC after kernel dispatch seed.

---

## 6. Dangerous hooks (tool kicks / bugcheck)

| Hook | Risk |
|------|------|
| `ntoskrnl` `ZwQuerySystemInformation` boot GUID inline | HVCI, 24H2+ trap |
| `ExSetFirmwareEnvironmentVariable` / EFI spoof | Boot brick + firmware scans |
| `monitor.sys` IOCTL on mapped load | EDID corruption / BSOD |
| `usbhub` hook without USB spoof need | Extra image scan surface |
| Patching `HardwareID` / `CompatibleIDs` | Device Manager + EAC shape checks |

---

## 7. Registry from kernel

On Win11 **mapped** images, bulk `ZwOpenKey` / `ZwSetValueKey` during spoof init can fault in **registry filter** callbacks (unsigned caller). Pattern:

- Kernel: hooks + SMBIOS RAM only.
- User Admin: registry + `mssmbios` + GPU/MAC/boot layers.

Service-loaded signed drivers (SCM path) may still use kernel registry — different threat model row.

---

## 8. Coexistence with cheat (research ordering)

To minimize **kick** false positives during HWID validation:

1. **Cleaner** run (`09_cleaner_ban_traces.md`) on disposable VM clone.
2. Spoof + **reboot**.
3. Verify WMI/disk/MAC/SMBIOS (doc 23 checklist).
4. Launch Fortnite **without** cheat — confirm no launcher `error_*`.
5. Only then enable cheat-read stack on a **separate** test matrix row.

Running mapper twice (cheat + spoofer) before reboot stacks manual-map indicators ([`04_kernel_module_integrity.md`](04_kernel_module_integrity.md)).

---

## 9. Observability (lab only)

- Debug print: which hooks installed / skipped per flag word.
- Counters per surface (`spoof_stats`) — not exposed to game process.
- Compare against EAC handler bank reads ([`06_ioctl_handlers_full_walk.md`](06_ioctl_handlers_full_walk.md)) in WinDbg on a **non-production** machine.

---

## 10. Related docs

- [`18_kernel_driver_reference.md`](18_kernel_driver_reference.md) — WDM skeleton
- [`19_manual_mapper_reference.md`](19_manual_mapper_reference.md) — mapping artifacts
- [`05_historical_bypass_surface_kernel.md`](05_historical_bypass_surface_kernel.md) — what EAC added over time
- [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) — env_worker + driver list