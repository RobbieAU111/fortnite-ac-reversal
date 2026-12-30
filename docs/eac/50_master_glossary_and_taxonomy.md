# Master glossary & taxonomy

Single lookup for **terms**, **IDs**, and **boundaries** used across the Fortnite EAC-EOS corpus. Pin-specific RVAs live in `notes/pins/` — not here.

**Hub:** [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md)

---

## A. Evidence tags

| Tag | Use |
|-----|-----|
| `[byte]` | Carved or reproduced from vaulted PE / registry on a named SHA256 |
| `[observed]` | Your lab capture (sanitize tokens) |
| `[inf]` | Structure inferred; re-prove on pin |
| `[ext]` | Epic/EOS public API or policy |

---

## B. Binaries & paths

| Name | File | Ring | Role |
|------|------|------|------|
| Driver | `EasyAntiCheat_EOS.sys` | 0 | Callbacks, minifilter, IOCTL bank |
| Service | `EasyAntiCheat_EOS.exe` | 3 (SYSTEM) | Pipe, TPM, telemetry, IOCTL client |
| Agent | `EasyAntiCheat_EOS.dll` | 3 (in game) | Seven workers, `REPORT_*` |
| Launcher | `FortniteClient-Win64-Shipping_EAC_EOS.exe` | 3 | Preflight, CDN, service start |
| Game | `FortniteClient-Win64-Shipping.exe` | 3 | UE + EOS AC client |
| Rules | `pbrules.bin` | — | CDN blacklist container |
| IL2CPP | `GameAssembly.dll` | 3 | Fortnite gameplay metadata |

Install paths: [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) §2–3.

---

## C. IPC & memory names

| Symbol | Meaning |
|--------|---------|
| **EACP** | Framed AES-GCM messages on named pipe agent ↔ service |
| **`Global\EasyAntiCheat_EOSBin`** | ~64 KiB section; driver staging + shared state `[byte]` |
| **`\\.\EasyAntiCheat_EOS`** | Device for IOCTLs (service only) |
| **`\Device\EasyAntiCheat_EOS`** | Kernel device object |

Detail: [`35`](35_service_agent_ipc_and_telemetry.md) · [`42`](42_ioctl_to_agent_correlation.md).

---

## D. Seven workers

| Worker | Period | Primary outputs |
|--------|--------|-----------------|
| `scan_worker` | ~2s, `tick&7` | Modules, windows, processes |
| `integrity_worker` | ~2s jitter | `.text` hashes |
| `env_worker` | ~30s | HWID drift |
| `input_worker` | continuous | `REPORT_INPUT_STATS` |
| `capture_worker` | gated | Screenshots / DXGI |
| `pipe_worker` | blocking | EACP I/O |
| `telemetry_worker` | batch | Zstd + HTTP |

Deep dive: [`39_agent_workers_reversal.md`](39_agent_workers_reversal.md).

---

## E. Agent → service opcodes `[byte]`

`HEARTBEAT` · `REPORT_FLAG` · `REPORT_MODULE_LIST` · `REPORT_VAD` · `REPORT_DRIVERS` · `REPORT_CALLBACKS` · `REPORT_SCREENSHOT` · `REPORT_INPUT_STATS` · `REPORT_ENV_DRIFT` · `PIPE_LOG` · `BAIL`

Service → agent: `RULES_UPDATE` · `REQUEST_SCAN` · `REQUEST_SCREENSHOT` · `KICK` · `HARD_KILL` · `REMOTE_MODULE_LOAD`

---

## F. `REPORT_FLAG` high-byte families `[byte]`

| Byte | Topic | Cheat examples |
|------|-------|----------------|
| `0x10` | Module / VAD / inject | DLL, manual map |
| `0x11` | Thread | hijack, APC |
| `0x12` | Handle | OpenProcess strip fallout |
| `0x13` | Window / overlay | ESP HWND |
| `0x14` | Hook / integrity | inline hook |
| `0x15` | Driver / sign | BYOVD |
| `0x16` | Parent process | launcher chain |
| `0x17` | Debug | WinDbg attached |
| `0x18` | VM / HV | virtual machine |
| `0x19` | Registry / BCD | SafeBoot tamper |
| `0x1A` | Input | aim, macro |
| `0x1B` | Capture | screenshot |
| `0x1C` | Env drift | spoofer inconsistency |
| `0x1D` | Remote module | service push |

Workbook: [`57_flag_family_workbook.md`](57_flag_family_workbook.md) · matrix [`31`](31_cheat_feature_detection_matrix.md).

---

## G. Severity `[byte]`

| Val | Name | Typical effect |
|-----|------|----------------|
| 0 | info | telemetry |
| 1 | soft | batch |
| 2 | hard | kick / deferred |
| 3 | fatal | kill |

[`36`](36_reports_bans_and_enforcement.md) §2.2.

---

## H. IOCTL bank (pinned model) `[byte]`

All `METHOD_NEITHER`, device type `0x22`, range **`0x22E007`–`0x22E06B`** (15 handlers).

| IOCTL | Inferred role | Confidence |
|-------|---------------|------------|
| `0x22E043` | Ping / small inline | low |
| `0x22E04B` | Session auth (VM) | arithmetic only |
| `0x22E00F` | Memory read class | low |
| `0x22E01F` | VAD / safe callback | medium shape |
| `0x22E047` | **PE section resolver** | **high parser** |
| `0x22E06B` | Module list iterator | low |
| `0x22E063`/`0x22E067` | Signature scan | low |
| `0x22E053` | Callback dump | low |
| `0x22E01B` | Enum handles | low |

Full table: [`03`](03_ioctl_surface.md) · bytes [`06`](06_ioctl_handlers_full_walk.md) · VMP [`45`](45_vmprotect_ioctl_recovery_notes.md).

---

## I. `pbrules` section types `[byte]`

`0x01` process · `0x02` path · `0x03` mod hash · `0x04` PE sig · `0x10`–`0x11` driver · `0x20`–`0x21` window · `0x30`–`0x32` driver pattern · `0x40` strings · `0x50` byte sig · `0x60` signer allow · `0x70`–`0x71` SMBIOS · `0x80` aim HID

[`47`](47_pbrules_binary_layout.md) · [`38`](38_fmix_dispatch_and_pbrules.md).

---

## J. Error namespaces

| Prefix | When |
|--------|------|
| `launcher_error.*` | Before game main |
| `setup_error.*` | Install |
| `game_error.*` | In-process / agent |
| Integrity strings | `corrupted_memory`, `module_forbidden`, … |

Compendium: [`54_launcher_game_error_compendium.md`](54_launcher_game_error_compendium.md).

---

## K. EOS action reasons `[ext]`

`ClientViolation` (6) · `BackendViolation` (7) · `TemporaryBanned` (9) · `PermanentBanned` (10) — full enum [`07`](07_ban_taxonomy.md).

---

## L. Kernel crypto / dispatch

| Term | Meaning |
|------|---------|
| **fmix64 M1** | `0xFF51AFD7ED558CCD` — API resolve sites ~1176 `[byte]` |
| **FltRegisterFilter** | Only PE import `[byte]` |
| **VMProtect 3.x** | IOCTL discriminator bytecode [`45`](45_vmprotect_ioctl_recovery_notes.md) |

---

## M. Cheat tiers (research)

| Tier | Read | Write | Docs |
|------|------|-------|------|
| E0 | None | Input only | rare |
| E1 | User broker | Input | [`33`](33_external_cheat_research_guide.md) |
| E3 | In-process | Memory | [`32`](32_internal_cheat_research_guide.md) |
| E5 | Kernel/DMA | Input/memory | [`25`](25_external_cheat_driver_matrix.md) |

---

## N. Driver loading

| Doc | Content |
|-----|---------|
| [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md) | L1/L2/A1–A5 technique taxonomy |
| [`62_driver_loading_for_external_internal_stacks.md`](62_driver_loading_for_external_internal_stacks.md) | External/internal hybrid stacks |
| [`60_driver_load_traces_and_forensics.md`](60_driver_load_traces_and_forensics.md) | Traces, EVTX, ErrRpt, audit script |

---

## O. Related acronyms

| Acronym | Expansion |
|---------|-----------|
| BYOVD | Bring your own vulnerable driver |
| WDAC | Windows Defender Application Control |
| TPM | Trusted Platform Module — quotes in **service** |
| IL2CPP | Unity AOT — `GameAssembly.dll` |
| LOS | Line-of-sight (server) |
| DFIR | Digital forensics — [`29`](29_fortnite_epic_eac_trace_catalog.md) |

---

*Glossary grows with corpus — propose additions via `notes/` + PR to this file.*