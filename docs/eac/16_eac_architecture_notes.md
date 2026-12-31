# EAC-EOS architecture notes (general + Fortnite corpus map)

Public-knowledge **structure** plus **pointers** into byte-level docs. Layer tags: `[ext]` Epic/vendor · `[inf]` inference · pinned Fortnite claims link to `[byte]` docs.

**Read everything:** [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) · **Per-binary:** [`73_eac_binary_surface_encyclopedia.md`](73_eac_binary_surface_encyclopedia.md) · **All topics:** [`74_universal_topic_atlas.md`](74_universal_topic_atlas.md) · **Glossary:** [`50_master_glossary_and_taxonomy.md`](50_master_glossary_and_taxonomy.md)

---

## 1. Components (four-piece model)

| Piece | Binary | Role |
|-------|--------|------|
| Launcher / preflight | `*_EAC_EOS.exe` | CDN trust, 62+ `launcher_error.*`, start service |
| Service | `EasyAntiCheat_EOS.exe` | Pipe, TPM, telemetry, **only** IOCTL client |
| Agent | `EasyAntiCheat_EOS.dll` | Seven workers inside game PID |
| Driver | `EasyAntiCheat_EOS.sys` | Callbacks, minifilter, 15 IOCTLs |

Game integrates **EOSSDK** `EOS_AntiCheatClient_*` in shipping EXE [`43`](43_eos_anticheat_client_bridge.md).

Rules ship separately: **`pbrules.bin`** per deployment [`47`](47_pbrules_binary_layout.md).

---

## 2. Trust boundary `[ext]`

- Client **detects and reports**; permanent bans are **backend** [`36`](36_reports_bans_and_enforcement.md).
- Session crypto: AES-GCM pipe + RSA catalogue [`35`](35_service_agent_ipc_and_telemetry.md).
- **Rules CDN** can change without game patch — anti-feedback-loop.

---

## 3. Detection pipeline by ring

### Ring 3 (agent)

| Worker | Detection classes |
|--------|-------------------|
| scan | modules, windows, processes |
| integrity | `.text` hashes |
| env | HWID drift |
| input | pointer statistics |
| capture | frames |

[`39`](39_agent_workers_reversal.md)

### Ring 0 (driver)

Object/process/thread/image/registry callbacks; minifilter; IOCTL inspection [`37`](37_ring0_callbacks_minifilter.md).

### Service

Framing, TPM quote, WinHTTP batches [`44`](44_service_static_reversal.md) · [`53`](53_telemetry_event_dictionary.md).

### Launcher

Environment gate before agent exists [`40`](40_launcher_preflight_reversal.md) · [`51`](51_anti_debug_and_environment_catalog.md).

---

## 4. Kernel oddities (Fortnite pin) `[byte]`

| Property | Value |
|----------|-------|
| PE imports | **One** — `FltRegisterFilter` |
| API resolve | fmix64 ~1176 sites [`38`](38_fmix_dispatch_and_pbrules.md) |
| IOCTL encoding | VMProtect 3.x [`45`](45_vmprotect_ioctl_recovery_notes.md) |
| Session driver | **Transient** load [`59`](59_driver_session_lifecycle.md) |
| IOCTL auth | Per-`EPROCESS` service only [`03`](03_ioctl_surface.md) |

---

## 5. Identity & attestation

- **TPM** quotes via service — `EacQuoteKey` [`52`](52_hwid_collection_layer_map.md).
- **Composite HWID** from CPU, SMBIOS, disk, MAC, GPU, registry, Epic graph [`08`](08_hwid_fingerprinting.md).
- **Persistent** `ErrRpt_*` + attestation registry [`48`](48_errrpt_registry_reference.md).

---

## 6. Enforcement surfaces

| Surface | Outcome |
|---------|---------|
| Launcher error | Cannot start |
| Local kick | `ClientViolation` class [`07`](07_ban_taxonomy.md) |
| Deferred ban | Login / matchmaking days later |
| HWID ban | Alt accounts blocked on same machine `[ext]` |

Server model: [`56`](56_server_side_detection_inference.md).

---

## 7. Cheat architecture pressure (summary)

| Arch | Primary flags / layers |
|------|------------------------|
| External read + mouse | `0x1A`, `0x15`, broker |
| Internal memory aim | `0x10`, `0x14`, `0x1A` desync, server |
| Overlay HWND | `0x13`, `0x1B` |
| BYOVD | `0x15`, launcher driver errors |
| HV / DMA | `0x18`, PCIe path [`02`](02_physical_memory_paths.md) |

Full: [`10`](10_cheat_architectures.md) · [`31`](31_cheat_feature_detection_matrix.md).

---

## 8. System32 hook layer `[byte]`

`eac_usermode_*.dll` — 8× `Nt*VirtualMemory*` hooks [`55`](55_eac_usermode_system32_hooks.md).

---

## 9. Research discipline

1. **Pin** SHA256 manifest [`17`](17_re_tooling_and_workflow.md).  
2. Tag `[byte]`/`[observed]`/`[inf]`/`[ext]`.  
3. VM-only dynamic; separate notes per experiment [`notes/`](../../notes/README.md).  
4. Never mix RVAs across driver builds.  
5. Backlog [`41`](41_reversal_research_backlog.md).

---

## 10. Doc map (quick)

| Question | Doc |
|----------|-----|
| What are all error strings? | [`54`](54_launcher_game_error_compendium.md) |
| What does each flag family mean? | [`57`](57_flag_family_workbook.md) |
| IOCTL list? | [`03`](03_ioctl_surface.md), [`06`](06_ioctl_handlers_full_walk.md) |
| Full RE program? | [`34`](34_eac_reversal_master_playbook.md) |
| Traces everywhere? | [`29`](29_fortnite_epic_eac_trace_catalog.md) |

---

*General section stays valid across titles; Fortnite tables assume EAC-EOS December 2026 corpus unless re-pinned.*