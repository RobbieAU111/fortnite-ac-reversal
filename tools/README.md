# Reversal utilities

Small helpers for **your pinned vault** — not run in CI. Requires local `EasyAntiCheat_EOS.sys` copy.

## `Count-FmixSites.ps1`

Counts little-endian occurrences of the fmix64 M1 immediate `0xFF51AFD7ED558CCD` in the driver image (corpus expects ~1176 on Dec pin — **verify on your SHA256**).

```powershell
.\tools\Count-FmixSites.ps1 -Path "D:\vault\EasyAntiCheat_EOS.sys"
```

If count diverges sharply from prior pin, redo IOCTL/handler analysis in [`../docs/eac/06_ioctl_handlers_full_walk.md`](../docs/eac/06_ioctl_handlers_full_walk.md).

## `Export-UnicodeStrings.ps1`

ASCII + UTF-16LE string harvest for agent/service/launcher RE (worker names, `REPORT_*`, `launcher_error.*`):

```powershell
.\tools\Export-UnicodeStrings.ps1 -Path "D:\vault\EasyAntiCheat_EOS.dll" -OutFile "notes\pins\2026-12-31\agent_strings.txt"
```

## `Audit-DriverLoadTraces.ps1`

Read-only **driver load / unload** audit: `.sys` on disk, `driverquery`, SCM, `ErrRpt_LastInit*`, `prod-fn`, Prefetch, `fltmc`, Code Integrity events (admin).

```powershell
# Elevated PowerShell recommended
.\tools\Audit-DriverLoadTraces.ps1
.\tools\Audit-DriverLoadTraces.ps1 -NoAdminOk   # skip EVTX if non-admin
```

Reference: [`../docs/eac/60_driver_load_traces_and_forensics.md`](../docs/eac/60_driver_load_traces_and_forensics.md).

## `Export-HypervisorDiscovery.ps1`

WMI **`Get-ComputerInfo`** Hyper-V/VBS fields, selected **DeviceGuard** registry keys, optional **driver name** filter (`hv`, `vid`, `vmbus`). Pairs with CPUID notes in [`../docs/eac/71_hypervisor_master_compendium.md`](../docs/eac/71_hypervisor_master_compendium.md).

```powershell
.\tools\Export-HypervisorDiscovery.ps1 -IncludeDriverNames
.\tools\Export-HypervisorDiscovery.ps1 -OutFile notes\pins\2026-12-31\hv_discovery.txt
```

## `Get-HvPostureBaseline.ps1`

Read-only **Hyper-V / VBS / firmware virt** snapshot for lab diffs (before/after toggling features). No CPUID from kernel — pairs with manual SDM exercises in [`../docs/eac/69_ring_minus1_hypervisor_tutorial.md`](../docs/eac/69_ring_minus1_hypervisor_tutorial.md).

```powershell
.\tools\Get-HvPostureBaseline.ps1
.\tools\Get-HvPostureBaseline.ps1 -OutFile notes\pins\2026-12-31\hv_baseline.txt
```

## Pin manifest

Use template in [`../notes/README.md`](../notes/README.md) under `notes/pins/<date>/manifest.txt`.