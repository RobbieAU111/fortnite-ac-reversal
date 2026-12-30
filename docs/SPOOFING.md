# HWID spoofer architecture notes

Derived from `docs/eac/08_hwid_fingerprinting.md` and the prior spoofer-driver workspace. Verify every identifier against the current EAC build.

## Identifier inventory

| Class | Sources | Hook / read path |
|-------|---------|------------------|
| SMBIOS / DMI | BIOS vendor, version, UUID, board serial, chassis serial | `\Device\PhysicalMemory` / firmware table reads, `GetSystemFirmwareTable` |
| Disk serial | `IOCTL_STORAGE_QUERY_PROPERTY`, `SMART_RCV_DRIVE_DATA` | Storage class / disk driver dispatch |
| Volume serial | `GetVolumeInformation`, NTFS volume serial | I/O manager / file-system path |
| MAC | `GetAdaptersInfo`, `IOCTL_NDIS_QUERY_GLOBAL_STATS` | NDIS / miniport |
| CPUID | vendor, family/model/stepping, feature leaves, serial leaf | inline hook / MSR / hypervisor |
| MachineGuid | `HKLM\SOFTWARE\Microsoft\Cryptography\MachineGuid` | registry callback or patch |
| Windows ProductId | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProductId` | registry |
| GPU / monitor | GPU UUID, monitor EDID, device instance IDs | DXGI / display stack |
| TPM / attestation | EK cert, AIK, quote keys | TBS / NCrypt / TPM command path |
| EFI variables | Secure Boot / system UUID | `ExGetFirmwareEnvironmentVariable` / NVRAM |

## Kernel spoofer layout

```
src/
  driver_entry.cpp        load, init seed, install hooks
  hw_spoof.cpp            CPUID / board / BIOS values
  smbios_spoof.cpp        SMBIOS table overwrite/filter
  disk_spoof.cpp          ATA/NVMe identify + storage query responses
  mac_spoof.cpp           NDIS miniport address + query handling
  registry_spoof.cpp      MachineGuid / ProductId / EAC telemetry keys
  tpm_spoof.cpp           TPM2 / quote-key surface
  usb_spoof.cpp           USB device descriptors / serials
  hooks.cpp               inline hook install/remove
  seed.cpp                deterministic per-machine fake identity
  stats.cpp               hit counters / health
```

## Design rules

- **Stable per boot:** generate all fake values from one seed so cross-checks between SMBIOS, disk, MAC, and registry stay coherent.
- **Preserve formats:** SMBIOS UUID v4 layout, serial lengths, LBA/identify widths, NDIS MAC length; malformed values are a detection signal.
- **Hook at the narrowest layer:** storage driver dispatch for disk serials; NDIS for MAC; registry callback for keys; CPUID hook for CPU leaves. Avoid global inline patches where a targeted hook works.
- **Cache consistency:** return the same value to user mode and kernel queries; EAC cross-checks both.
- **TPM is separate:** the EAC service uses TPM attestation (`TPM2_EvictControl`, `EacQuoteKey`, AIK). Decide explicitly whether TPM spoofing is in scope; it carries different failure modes than SMBIOS/storage spoofing.
- **Log hit counters:** `spoof_stats` exposed over a read-only IOCTL for debugging, not for game visibility.

## Detection surface

- Cross-check between firmware tables, WMI, registry, and driver IOCTLs.
- Anomalous serial shapes, duplicate identifiers across machines, impossible USB/PCI topology.
- Driver loads by unsigned/unknown modules; image-integrity and callback scans.
- Timing anomalies in hooked dispatch paths.
- TPM quote mismatch or attestation status changes.
- EAC telemetry fields such as `ErrRpt_*` and `Ident` records correlate sessions to the same machine.

## Local trace surface

The spoofer should not mutate ban evidence blindly. Read `09_cleaner_ban_traces.md` first: the authoritative ban/HWID store is server-side; local artifacts only re-link the machine. Any cleanup must be reversible in a disposable VM and tracked per test row.

---

## Fortnite EAC bundle (extended)

| Doc | Contents |
|-----|----------|
| [`eac/23_spoofer_layers_fortnite_eac.md`](eac/23_spoofer_layers_fortnite_eac.md) | Layer model, per-anchor playbook, Win11 26H2 SMBIOS, `MSFT_PhysicalDisk` vs other WMI, mapped-load flags |
| [`eac/24_driver_stack_hwid_fortnite.md`](eac/24_driver_stack_hwid_fortnite.md) | Hook graph (`disk` / `storport` / `stornvme`), IOCTL completion rules, hooks to avoid |
| [`eac/25_external_cheat_driver_matrix.md`](eac/25_external_cheat_driver_matrix.md) | External cheat tiers vs driver surface; spoof+cheat ordering; research matrix rows |

---

## Seed and coherence (implementation)

```
seed[20] ─┬─► SMBIOS matched serials (types 1/2/3/17)
          ├─► Disk serial / NGUID formatted strings (disk index + field id)
          ├─► MAC bytes per physical adapter slot
          ├─► MachineGuid / ComputerHardwareId / BootIdentifier (registry)
          ├─► GPU UUID strings (prefix rules per value name)
          └─► Monitor EDID serial descriptor (optional)
```

**Matched serial algorithm:** preserve prefix letters and separator characters; only roll alphanumerics after the prefix — raw random serials fail env_worker shape checks.

---

## Win11 servicing branch (24H2 / 25H2 / 26H2)

| Issue | Mitigation |
|-------|------------|
| `Wmip` globals not found | Extra `WmipGetSMBiosTableData` sig; scan size 0xF8–0x340; BIOS anchor |
| Registry filter fault on mapped `ZwSetValueKey` | `SKIP_KERNEL_REGISTRY`; user elevated pass |
| `MSFT_PhysicalDisk` unchanged | `storport` hook + `####_####_####_####.` scan |
| Boot UUID kernel write | User-mode `BootIdentifier` only |
| NDIS inline hook | NIC dispatch OID + registry MAC |

---

## WMI disk checker triage

When a checker shows **two green, one red** disk rows with the same underlying NVMe:

1. Confirm **storport** hook loaded ( Dbg / boot log ).
2. Confirm formatted-id scan runs on **SystemControl** WMI buffers.
3. Reboot after spoof (not only remap).
4. Flush WMI (`winmgmt` restart) before re-check.

---

## File layout (reference implementation)

The reference tree in this repo’s prior spoofer workspace maps cleanly to surfaces above:

| Module | Surface |
|--------|---------|
| `smbios_spoof.cpp` | RAM table + optional mssmbios publish |
| `disk_spoof.cpp` | IOCTL + WMI + formatted NVMe id |
| `mac_spoof.cpp` / `mac_nic_dispatch.cpp` | Registry + OID |
| `hw_spoof.cpp` | GPU / monitor registry |
| `registry_patch.cpp` | BIOS + OS anchors (kernel SCM path) |
| `os_compat.cpp` | Build-gated flags |
| User `smbios_firmware` + `bios_registry` layers | Mapped-load registry replacement |

---

## Detection reminders (EAC)

- **env_worker** (≈30s): SMBIOS/MAC/disk/`MachineGuid` **drift** in one session.
- **Ring0**: `DRIVER_LIST`, PE integrity on loaded images, DMA/PCIe where applicable.
- **TPM**: attestation in **svc**, not fixed by storage spoof alone.
- **Backend**: HWID ban waves — local spoof without cleaner may re-link `ErrRpt_*` telemetry.

Always pair spoof experiments with [`eac/09_cleaner_ban_traces.md`](eac/09_cleaner_ban_traces.md) on disposable VMs.
