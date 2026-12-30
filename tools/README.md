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

## Pin manifest

Use template in [`../notes/README.md`](../notes/README.md) under `notes/pins/<date>/manifest.txt`.