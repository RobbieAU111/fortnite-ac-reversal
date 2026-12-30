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
