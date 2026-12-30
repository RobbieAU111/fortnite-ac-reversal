---
title: Spoofer layers for Fortnite EAC-EOS
layer: hwid
last_updated: 2026-12-31
evidence: mix of [byte] corpus + [inf] stack engineering
---

# Spoofer layers for Fortnite EAC-EOS

Companion to [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) and [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md). Describes **which identifiers EAC ingests**, how to layer kernel vs user-mode spoofing, and why partial coverage reads as “SMBIOS dead” or one WMI disk class still red.

This is **research documentation** for the reversal project. Re-verify every claim against the pinned EAC build before treating it as operational fact.

---

## 1. Where Fortnite EAC reads HWID

### 1.1 Ring 0 — `EasyAntiCheat_EOS.sys` `[byte]` summary from digest §2.1

| Input | Typical API path | Spoofer must answer |
|-------|------------------|---------------------|
| Disk / NVMe | SMART, storage query IOCTLs, WMI-fed buffers | `disk_spoof`-class hooks |
| MAC | NDIS permanent / current address | Registry + optional OID path |
| SMBIOS | Physical memory / firmware tables / WMI | Table patch + `mssmbios` mirror |
| PCI / DMA | ECAM, bus-master | Not fixed by serial spoof alone |
| Loaded drivers | `DRIVER_LIST`, image integrity | BYOVD + manual-map fingerprints |

### 1.2 Service + agent — drift worker `[byte]`

`b.dll` **env_worker** (~30s) compares **SMBIOS / MAC / disk / `MachineGuid`** against prior samples in-session. A spoofer that only patches one surface shows up as **intra-session drift** even if launch passed.

### 1.3 Backend composite `[ext]`

Server-side HWID is **fuzzy**: one swapped GPU often does not clear a machine ban; rotating **most anchors coherently** after a ban is the publicly documented economics. Spoofing without **trace cleanup** (`09_cleaner_ban_traces.md`) re-links `ErrRpt_*` and launcher telemetry to the same machine story.

---

## 2. Layer model (recommended stack)

```
┌─────────────────────────────────────────────────────────────┐
│  Epic backend (HWID store, waves 7–30d)                      │
└───────────────────────────▲─────────────────────────────────┘
                            │ telemetry + TPM quotes
┌───────────────────────────┴─────────────────────────────────┐
│  User-mode layers (elevated, after mapper)                   │
│  • Registry: MachineGuid, BootIdentifier, Cryptography       │
│  • BIOS mirror: HKLM\HARDWARE\DESCRIPTION\System\BIOS      │
│  • GPU UUID / monitor EDID cache (DXGI-aligned)              │
│  • RSMB read → patch → mssmbios\Data\SMBiosData            │
│  • MAC NetworkAddress (class {4d36e972…})                    │
└───────────────────────────▲─────────────────────────────────┘
                            │ must match
┌───────────────────────────┴─────────────────────────────────┐
│  Mapped HWID driver (single seed, one boot)                  │
│  • SMBIOS physical table map + Wmip cached UUID              │
│  • disk.sys / storport / stornvme IRP_MJ_DEVICE_CONTROL      │
│  • disk.sys IRP_MJ_SYSTEM_CONTROL (WMI buffers)              │
│  • MAC: NIC dispatch OID (avoid NDIS .text inline on Win11)  │
│  • Skip: bulk ZwSetValueKey on mapped image (26H2 filters)   │
└─────────────────────────────────────────────────────────────┘
```

**Rule:** one **20-byte seed** drives every anchor so env_worker does not see SMBIOS serial A + disk serial B + `MachineGuid` C from three independent generators.

---

## 3. Identifier playbook (Fortnite-relevant)

### 3.1 SMBIOS / DMI

| Field | Type | Notes |
|-------|------|-------|
| System / board / chassis serial | 1 / 2 / 3 | Matched-length serials; skip OEM placeholders |
| System UUID | 1 | RFC4122 variant bits |
| Memory serial (type 17) | 17 | Empty-slot DIMMs: patch part serial or skip |
| BIOS version string | 0 / registry mirror | Keep vendor shape |

**Win11 26H2 (build 26300+):** ntos `WmipGetSMBiosTableData` global resolution often fails if signatures rot. Fallbacks:

1. BIOS ROM anchor (`_SM3_` / `_SM_`) for physical address.
2. User-mode `GetSystemFirmwareTable('RSMB')` → patch → write `mssmbios\Data\SMBiosData` (WMI readers).
3. Broader pattern scan inside `WmipGetSMBiosTableData` (multiple RIP-relative globals).

Kernel **registry** publish of `SMBiosData` may be skipped on **mapped** loads when registry filters fault on unsigned `ZwSetValueKey` bursts; user-mode publish replaces it.

### 3.2 Storage — three WMI faces, one NVMe serial shape

Checkers often show:

| WMI class | Typical source | Common failure mode |
|-----------|----------------|---------------------|
| `Win32_PhysicalMedia` | Storage query / SMART | Green when `disk.sys` IOCTL hooked |
| `MSFT_Disk` | Storage management stack | Green when device ID path hooked |
| `MSFT_PhysicalDisk` | **storport** + formatted **NGUID** string `XXXX_XXXX_XXXX_XXXX.` | **Red** if only `disk.sys` hooked |

**Driver implication:** hook **`\Driver\storport`** `IRP_MJ_DEVICE_CONTROL` with the same completion logic as `disk` / `stornvme`, and scan IOCTL/WMI output for underscore-separated 16-byte hex tokens (ASCII and UTF-16).

Properties to patch on IOCTL path (not an exhaustive IOCTL list):

- `StorageDeviceProperty` / `StorageDeviceIdProperty` / `StorageDeviceUniqueIdProperty`
- `StorageDeviceProtocolSpecificProperty` (NVMe Identify CNS 0/1)
- `SMART_RCV_DRIVE_DATA` / ATA IDENTIFY
- SCSI VPD page 0x80

**Do not** randomize `VEN_&DEV_` PNP IDs or model strings unless testing detection — shape anomalies are env_worker fodder.

### 3.3 MAC

- Registry: `NetworkAddress` under class `{4d36e972-e325-11ce-bfc1-08002be10318}`.
- Kernel: per-miniport **OID** completion (dispatch list), not `ndis.sys` prologue inline on Win11+ (KMODE / relocation failures).
- Skip VPN/virtual miniports; match **live adapter count** to seed slots.

### 3.4 OS registry anchors

| Value | Key area | Coherence |
|-------|----------|-----------|
| `MachineGuid` | `Cryptography` | Must match telemetry `Ident` class |
| `ComputerHardwareId`, `BootIdentifier`, `BuildGUID`, `HwProfileGuid` | SystemInformation / NTCurrentVersion | env_worker drift |
| `ProductId`, SQM `MachineId` | NT / SQM | Secondary anchors |
| SCSI DEVICEMAP `Identifier` | per-port | Disk fuzzy match |

**Boot disk caution (24H2+):** writing `BootId` in kernel or registry bricks boot identity on some installs — **only** `BootIdentifier` in user-mode is the safe anchor.

### 3.5 GPU / monitor

- GPU: DXGI `AdapterLuid` → display class subkey; patch **UUID-shaped** values (`GPU-` prefix vs braced `ClientUUID`), not PCI hardware IDs.
- Monitor: registry EDID cache + optional `monitor.sys` IOCTL hook; mapped loads often **skip** monitor IOCTL hook (panel flash / bugcheck risk).

### 3.6 TPM (separate lane)

EAC svc drives **TPM2_EvictControl**, `EacQuoteKey`, attestation under `EasyAntiCheat_EOS\Attestation`. SMBIOS/disk spoof **does not** reset TPM-derived identity. Treat TPM as optional scope with different ban timing (see `08` §TPM).

---

## 4. Mapped load policy (Fortnite test rigs)

Flags mental model for a **HWID-only** mapped driver (no game-memory driver in the same image):

| Policy | Why |
|--------|-----|
| `SKIP_KERNEL_REGISTRY` | Registry filter exceptions / KMODE on Win11 mapped images |
| `MAC_USERMODE` + NIC dispatch OID | Avoid NDIS inline; user MAC layer after elevate |
| `SKIP_MONITOR_HOOK` | Stability |
| No `EFI_NVRAM` | Firmware brick risk |
| No `ZWQUERY_INLINE` on 24H2+ | ntos patch vs HVCI |
| No USB hook unless needed | Extra callback noise |

User-mode **elevated registry pass** must run **Admin** after mapper so BIOS mirror + RSMB + GPU/MAC layers apply when kernel registry is skipped.

---

## 5. Kick vs ban — what spoofer fixes

| Symptom | Likely layer | Spoofer helps? |
|---------|--------------|----------------|
| Launcher `error_*` before game | Environment / driver blocklist | Partial — traces + BYOVD choice |
| Immediate “client violation” kick | Cheat signature / integrity worker | **No** — spoofer is not cheat |
| In-match kick after minutes | Drift / hook timing / unsigned module | Partial — coherence + driver hygiene |
| “Permanent” days later | Backend HWID wave | Only if composite + traces rotated |

Spoofer quality **does not** replace cheat architecture hygiene ([`10_cheat_architectures.md`](10_cheat_architectures.md), [`24_driver_stack_hwid_fortnite.md`](24_driver_stack_hwid_fortnite.md)).

---

## 6. Test checklist (VM row)

1. Record **pre** WMI: `Win32_BaseBoard`, `Win32_BIOS`, `Win32_PhysicalMedia`, `MSFT_PhysicalDisk`, `MSFT_Disk`, MAC, `MachineGuid`.
2. Apply seed; reboot (SMBIOS + hooks are boot-scoped).
3. Re-record; all disk rows should show **same** spoofed underscore serial.
4. Run env_worker window: idle 2+ minutes, re-query — no drift.
5. Only then attach cheat-read stack under separate research row (see doc 24).

---

## 7. Cross-links

- [`docs/SPOOFING.md`](../SPOOFING.md) — project spoofer file layout
- [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) — local traces
- [`19_manual_mapper_reference.md`](19_manual_mapper_reference.md) — mapper artifacts
- [`14_kernel_refs_matrix.md`](14_kernel_refs_matrix.md) — compliance matrix