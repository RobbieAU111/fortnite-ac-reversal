# Husk sample artifacts (threat intel)

Research-only notes for the third-party **Husk** loader/spoofer ecosystem. No license bypass or unpacking instructions.

## Files in this folder

| File | Source |
|------|--------|
| `husk-pre-spoof-prep-decoded.ps1` | Base64 payload from `husk-prep.bat` (batch **68.9.92** header; companion bat may cite **68.9.95+**) |

## `husk (2).exe` static scan (Dec 2026)

| Field | Value |
|-------|--------|
| Path | `C:\Users\taswe\Downloads\husk (2).exe` |
| Size | 965,120 bytes |
| SHA256 | `46FF419C84C9C88F3879D2C0029C9055E9C363CB3F989B73096230444ECF5851` |

**ASCII/UTF-16 substring pass** (husk, VMProtect, keyauth, EAC, mapper strings, etc.): **no hits** — consistent with packing/encryption on the main binary.

**Embedded `MZ` signatures:** 6 total

| Offset | Note |
|--------|------|
| `0x0` | Primary PE |
| `0x9D7E5` | Possible embedded PE or packer artifact — verify with PE header parse at offset |
| `0xA081F` | same |
| `0xA13A4` | same |
| `0xA889F` | same |
| `0xB4573` | same |

Treat non-zero offsets as **candidates** until `e_lfanew` validates a second image.

**Imports (from prior pass):** anti-debug, SCM, registry, Credential Manager, `CryptGenRandom`; GUI via User32/GDI; no static WinHTTP.

## EAC / Fortnite linkage

Prep script IOCs and layer mapping: see corpus spoofer docs (`docs/eac/23_spoofer_layers_fortnite_eac.md`, `docs/eac/09_cleaner_ban_traces.md`). Prep disables HVCI/VDB and third-party NDIS filters; adds Defender exclusions for `%LOCALAPPDATA%\Husk` and processes `Husk.exe` / `temp.exe`.