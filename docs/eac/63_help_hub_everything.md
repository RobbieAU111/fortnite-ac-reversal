# Help hub — use this corpus for anything

**One page** to route any question to the right doc, tool, and `notes/` action. Corpus is **research / reversal / DFIR** on Fortnite EAC-EOS — not operational cheat delivery on live titles.

**Mega index:** [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) · **Topic atlas (everything):** [`74_universal_topic_atlas.md`](74_universal_topic_atlas.md) · **Per-binary surfaces:** [`73_eac_binary_surface_encyclopedia.md`](73_eac_binary_surface_encyclopedia.md) · **Ladder/sessions:** [`75_observation_ladder_and_session_playbook.md`](75_observation_ladder_and_session_playbook.md) · **Terms:** [`50`](50_master_glossary_and_taxonomy.md) · **Entry:** [`00`](00_START_HERE.md)

---

## 1. “I want to…” routing table

| Goal | Read first | Then | Tool / notes |
|------|------------|------|----------------|
| Understand EAC end-to-end | [`13`](13_fortnite_eac_detections_digest.md) | [`36`](36_reports_bans_and_enforcement.md) | — |
| Reverse the **driver** | [`34`](34_eac_reversal_master_playbook.md) §4 | [`01`](01_driver_load_and_init.md) → [`06`](06_ioctl_handlers_full_walk.md) → [`37`](37_ring0_callbacks_minifilter.md) | `Count-FmixSites.ps1` |
| Reverse **service** | [`44`](44_service_static_reversal.md) | [`35`](35_service_agent_ipc_and_telemetry.md) | `Export-UnicodeStrings.ps1` on `.exe` |
| Reverse **agent** workers | [`39`](39_agent_workers_reversal.md) | [`57`](57_flag_family_workbook.md) | strings on `.dll` |
| Reverse **launcher** errors | [`54`](54_launcher_game_error_compendium.md) | [`40`](40_launcher_preflight_reversal.md) | Procmon |
| **IOCTL** vs reports timeline | [`42`](42_ioctl_to_agent_correlation.md) | [`03`](03_ioctl_surface.md) | Procmon + `Audit-DriverLoadTraces.ps1` |
| **Driver load** techniques | [`61`](61_driver_loading_techniques.md) | [`62`](62_driver_loading_for_external_internal_stacks.md) | [`60`](60_driver_load_traces_and_forensics.md) |
| **External** cheat architecture | [`33`](33_external_cheat_research_guide.md) | [`25`](25_external_cheat_driver_matrix.md) · [`21`](21_external_aim_methods_reference.md) | notes external row |
| **Internal** cheat architecture | [`32`](32_internal_cheat_research_guide.md) | [`49`](49_internal_aim_methods_catalog.md) · [`28`](28_memory_aim_detection.md) | notes internal row |
| **Aim** (all types) | [`30`](30_detection_and_traces_index.md) | [`27`](27_aim_input_integrity_and_detection.md) | — |
| **Overlay / ESP** | [`26`](26_eac_overlay_detection_surfaces.md) | [`31`](31_cheat_feature_detection_matrix.md) | — |
| **Injection** techniques × detection | [`46`](46_injection_detection_reversal_map.md) | digest §5 in [`13`](13_fortnite_eac_detections_digest.md) | — |
| **Bans / kicks** | [`36`](36_reports_bans_and_enforcement.md) | [`07`](07_ban_taxonomy.md) | not local ban file |
| **HWID / spoof** | [`08`](08_hwid_fingerprinting.md) | [`52`](52_hwid_collection_layer_map.md) · [`23`](23_spoofer_layers_fortnite_eac.md) | — |
| **All file/registry traces** | [`29`](29_fortnite_epic_eac_trace_catalog.md) | [`09`](09_cleaner_ban_traces.md) | audit §25 in 29 |
| **ErrRpt** registry | [`48`](48_errrpt_registry_reference.md) | [`60`](60_driver_load_traces_and_forensics.md) | registry script in 48 |
| **pbrules** CDN | [`47`](47_pbrules_binary_layout.md) | [`38`](38_fmix_dispatch_and_pbrules.md) | diff `prod-fn` |
| **HV / VM — everything** | [`71`](71_hypervisor_master_compendium.md) | [`72`](72_eac_hv_vm_detection_reversal.md) · [`69`](69_ring_minus1_hypervisor_tutorial.md) · [`70`](70_ring0_hypervisor_bridge.md) | `Export-HypervisorDiscovery.ps1` |
| **Learn hypervisor (ring -1)** | [`69`](69_ring_minus1_hypervisor_tutorial.md) | [`71`](71_hypervisor_master_compendium.md) §3–8 · [`20`](20_hypervisor_reference.md) | `Get-HvPostureBaseline.ps1` |
| **Ring 0 HV driver vs root** | [`70`](70_ring0_hypervisor_bridge.md) | [`71`](71_hypervisor_master_compendium.md) §10–12 · [`37`](37_ring0_callbacks_minifilter.md) | `driverquery` / audit script |
| **Reverse EAC HV checks** | [`72`](72_eac_hv_vm_detection_reversal.md) | [`01`](01_driver_load_and_init.md) §DriverEntry · [`41`](41_reversal_research_backlog.md) R15–R24 | strings + Procmon |
| **VM / debug / launcher block** | [`51`](51_anti_debug_and_environment_catalog.md) | [`54`](54_launcher_game_error_compendium.md) | — |
| **Server-side** (inference) | [`56`](56_server_side_detection_inference.md) | [`53`](53_telemetry_event_dictionary.md) | — |
| **Game ↔ EOS SDK** | [`43`](43_eos_anticheat_client_bridge.md) | — | — |
| **Open RE tasks** | [`41`](41_reversal_research_backlog.md) | close in `notes/pins/` | manifest |
| **Stuck / pitfalls** | [`64`](64_faq_and_reversal_pitfalls.md) | [`65`](65_decision_trees.md) | — |
| **Lab setup** | [`66`](66_lab_vm_checklist.md) | [`17`](17_re_tooling_and_workflow.md) | snapshot VM |
| **Evidence / notes rules** | [`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md) | [`../../notes/README.md`](../../notes/README.md) | — |
| **Which doc for topic X (deep)** | [`74`](74_universal_topic_atlas.md) | §15 four-doc exam sets | — |
| **Every binary what to RE** | [`73`](73_eac_binary_surface_encyclopedia.md) | [`16`](16_eac_architecture_notes.md) | manifest template |
| **Testing ladder + session** | [`75`](75_observation_ladder_and_session_playbook.md) | [`../ARCHITECTURE.md`](../ARCHITECTURE.md) §5 | TestId row |
| **Architecture four-piece** | [`16`](16_eac_architecture_notes.md) | [`13`](13_fortnite_eac_detections_digest.md) | — |
| **fmix / pbrules / rules CDN** | [`38`](38_fmix_dispatch_and_pbrules.md) | [`47`](47_pbrules_binary_layout.md) | diff prod-fn |
| **Minifilter / callbacks** | [`37`](37_ring0_callbacks_minifilter.md) | [`04`](04_kernel_module_integrity.md) | fltmc |
| **DMA / physical read** | [`02`](02_physical_memory_paths.md) | [`25`](25_external_cheat_driver_matrix.md) §DMA | not `71` HV |
| **Manual map / mapper** | [`19`](19_manual_mapper_reference.md) | [`10`](10_cheat_architectures.md) BYOVD | `error_deleted_driver` |
| **EOS / game bridge** | [`43`](43_eos_anticheat_client_bridge.md) | `OFFSETS.md` pipeline only | — |
| **Spoofer-only research** | [`23`](23_spoofer_layers_fortnite_eac.md) | [`24`](24_driver_stack_hwid_fortnite.md) | stack S/H1 |
| **kmbox / input** | [`27`](27_aim_input_integrity_and_detection.md) | flag `0x1A` [`57`](57_flag_family_workbook.md) | — |
| **Screenshot / overlay** | [`26`](26_eac_overlay_detection_surfaces.md) | `0x1B` / `0x13` | — |
| **Source dossier conflicts** | [`22`](22_source_cross_reference.md) | pin wins | — |
| **Historical kernel surface** | [`05`](05_historical_bypass_surface_kernel.md) | not current recipe book | — |

---

## 2. Personas (pick a lane)

### A — EAC binary reverser

1. Pin PEs → [`34`](34_eac_reversal_master_playbook.md) §2  
2. Driver → [`45`](45_vmprotect_ioctl_recovery_notes.md) if IOCTL confusing  
3. Close backlog [`41`](41_reversal_research_backlog.md) one item at a time  
4. Never cite RVAs without SHA256 in `notes/pins/`

### B — Detection / cheat-surface researcher

1. Pick feature in [`31`](31_cheat_feature_detection_matrix.md)  
2. Pick stack **X1/I1** in [`62`](62_driver_loading_for_external_internal_stacks.md)  
3. Run testing ladder [`../ARCHITECTURE.md`](../ARCHITECTURE.md) §5  
4. Log standard row in [`notes/README.md`](../../notes/README.md)

### C — DFIR / “did this PC run FN+EAC?”

1. [`29`](29_fortnite_epic_eac_trace_catalog.md) §25 audit  
2. [`60`](60_driver_load_traces_and_forensics.md) + `Audit-DriverLoadTraces.ps1`  
3. [`48`](48_errrpt_registry_reference.md)  
4. Prefetch / Amcache in [`09`](09_cleaner_ban_traces.md)

### D — Ban / enforcement analyst

1. [`36`](36_reports_bans_and_enforcement.md) full map  
2. [`07`](07_ban_taxonomy.md) EOS enums `[ext]`  
3. No `banned=true` file — [`13`](13_fortnite_eac_detections_digest.md) §7.5

### E — Telemetry / backend inference

1. [`53`](53_telemetry_event_dictionary.md) event names  
2. [`35`](35_service_agent_ipc_and_telemetry.md) assembly path  
3. [`56`](56_server_side_detection_inference.md) — tag `[inf]`  
4. Never confuse Party kick string with full AC event [`07`](07_ban_taxonomy.md)

### F — HWID / spoofer / env drift

1. [`08`](08_hwid_fingerprinting.md) + [`52`](52_hwid_collection_layer_map.md)  
2. [`23`](23_spoofer_layers_fortnite_eac.md) layers  
3. Flag `0x1C` [`57`](57_flag_family_workbook.md)  
4. Cleaner **≠** unban [`09`](09_cleaner_ban_traces.md)

### G — “Read everything” contributor

1. [`58`](58_expanded_corpus_index.md) week plan  
2. [`74`](74_universal_topic_atlas.md) cover to cover  
3. Close one [`41`](41_reversal_research_backlog.md) row per week  
4. [`68`](68_evidence_and_notes_standards.md) on every commit to `notes/`

---

## 3. Tools (repo)

| Script | Purpose |
|--------|---------|
| [`tools/Count-FmixSites.ps1`](../../tools/Count-FmixSites.ps1) | fmix site count on vaulted `.sys` |
| [`tools/Export-UnicodeStrings.ps1`](../../tools/Export-UnicodeStrings.ps1) | String harvest for IDA xrefs |
| [`tools/Audit-DriverLoadTraces.ps1`](../../tools/Audit-DriverLoadTraces.ps1) | Driver load DFIR snapshot |
| [`tools/Get-HvPostureBaseline.ps1`](../../tools/Get-HvPostureBaseline.ps1) | Hyper-V / VBS lab baseline |
| [`tools/Export-HypervisorDiscovery.ps1`](../../tools/Export-HypervisorDiscovery.ps1) | WMI/registry HV discovery export |

Details: [`tools/README.md`](../../tools/README.md).

---

## 4. Symptom → doc (fast triage)

Use when you have an **observation** but not a goal label.

| What you see | Likely layer | Read |
|--------------|--------------|------|
| Blocked before game window / `Launcher.exe` dialog | Launcher preflight | [`40`](40_launcher_preflight_reversal.md) → [`54`](54_launcher_game_error_compendium.md) |
| Immediate kick seconds after lobby | Session auth / agent handshake | [`41`](41_reversal_research_backlog.md) R01 · [`35`](35_service_agent_ipc_and_telemetry.md) |
| Delayed ban hours later | Server scoring + telemetry batch | [`56`](56_server_side_detection_inference.md) · [`53`](53_telemetry_event_dictionary.md) |
| `EasyAntiCheat_EOS.sys` in Procmon then gone | Transient driver session | [`59`](59_driver_session_lifecycle.md) · [`60`](60_driver_load_traces_and_forensics.md) |
| New `ErrRpt_*` keys after one match | Kernel or agent report path | [`48`](48_errrpt_registry_reference.md) · [`42`](42_ioctl_to_agent_correlation.md) |
| Overlay visible but game “feels” watched | Usermode hooks / present chain | [`26`](26_eac_overlay_detection_surfaces.md) · [`55`](55_system32_usermode_hooks.md) |
| Aim snaps but no obvious inject | Input / memory integrity | [`27`](27_aim_input_integrity_and_detection.md) · [`28`](28_memory_aim_detection.md) |
| Debugger attach fails on service | Anti-analysis | [`51`](51_anti_debug_and_environment_catalog.md) |
| IOCTL in Procmon, no idea which handler | VMProtect recovery | [`45`](45_vmprotect_ioctl_recovery_notes.md) · [`06`](06_ioctl_handlers_full_walk.md) |
| “Invalid client” / EOS anti-cheat API errors | Game bridge | [`43`](43_eos_anticheat_client_bridge.md) |
| Wiped logs but account still banned | Enforcement model | [`36`](36_reports_bans_and_enforcement.md) — not [`09`](09_cleaner_ban_traces.md) alone |
| Third-party driver on same machine | Stack cross-talk | [`62`](62_driver_loading_for_external_internal_stacks.md) · [`61`](61_driver_loading_techniques.md) |
| `module_forbidden` / unknown DLL | scan_worker | [`39`](39_agent_workers_reversal.md) · [`46`](46_injection_detection_reversal_map.md) |
| `corrupted_memory` kick | integrity_worker | [`28`](28_memory_aim_detection.md) · flag `0x14` |
| `tool_forbidden` at launch | Launcher deny | [`10`](10_cheat_architectures.md) §1.5 · [`54`](54_launcher_game_error_compendium.md) |
| `error_forbidden_driver` | Driver rules | [`10`](10_cheat_architectures.md) · `pbrules` [`47`](47_pbrules_binary_layout.md) |
| `error_deleted_driver` / missing file | Manual map | [`19`](19_manual_mapper_reference.md) · [`60`](60_driver_load_traces_and_forensics.md) |
| TPM / secure boot narrative | Attestation | [`44`](44_service_static_reversal.md) · launcher secure-core keys |
| Spoof works one game then drift kick | env_worker | [`23`](23_spoofer_layers_fortnite_eac.md) · `0x1C` |
| Party “cheating” but no local flag | Telemetry ≠ full event | [`07`](07_ban_taxonomy.md) · [`56`](56_server_side_detection_inference.md) |
| Don’t know which PE to open first | Binary map | [`73`](73_eac_binary_surface_encyclopedia.md) |
| Lost in 70+ docs | Topic atlas | [`74`](74_universal_topic_atlas.md) §15 |

Still stuck → [`64`](64_faq_and_reversal_pitfalls.md) §pitfalls · print a tree from [`65`](65_decision_trees.md).

---

## 5. Doc number bands (where to skim)

Mnemonic from [`67_document_dependency_map.md`](67_document_dependency_map.md):

| Range | Theme | Anchor |
|-------|--------|--------|
| **00–09** | Core driver load, IOCTL surface, bans/HWID/traces primer | [`00`](00_START_HERE.md) · [`01`](01_driver_load_and_init.md) |
| **10–19** | Tooling, workflow, cheat-context indices | [`17`](17_re_tooling_and_workflow.md) |
| **20–29** | External matrix, aim, traces mega-catalog | [`29`](29_fortnite_epic_eac_trace_catalog.md) |
| **30–39** | Feature detection, ioctl/service/agent reversal | [`34`](34_eac_reversal_master_playbook.md) |
| **40–49** | Launcher, backlog, layouts, internal aim catalog | [`41`](41_reversal_research_backlog.md) |
| **50–59** | Glossary, anti-debug, HWID/telemetry, driver lifecycle | [`50`](50_master_glossary_and_taxonomy.md) |
| **60–75** | Forensics, help/meta, HV, **encyclopedia** | **`73`** binaries · **`74`** atlas · **`75`** ladder |

---

## 6. Ask for help (humans or AI) without noise

Copy into Discord / issue / chat with an assistant:

```text
Goal: [reversal | detection test | DFIR | ban analysis]
Persona: [A/B/C/D from §2]
Pin: notes/pins/<date>/manifest.txt attached? [y/n]
Stack: stack_id from doc 62: [X1|X2|I1|I2|H1|n/a]
Observation: [one paragraph, no live offsets]
Evidence tags: [byte|observed|inf] per claim
Docs already read: [e.g. 13, 60, 62]
TestId (if ladder): from notes/README row ___
Blocker: [specific question]
```

**Good question:** “After pin SHA256 X, IOCTL 0x22E047 fires before agent Start; which consumer in `06` is still hypothesis?”  
**Weak question:** “How do I UD external?” — out of scope §8; use detection docs [`33`](33_external_cheat_research_guide.md).

When using **Cursor / Copilot** on this repo: point at [`58`](58_expanded_corpus_index.md) + one feature doc; demand citations to **file paths** and refuse answers that mix unpinned RVAs.

---

## 7. Combine docs (common stacks)

| Workflow | Read in order |
|----------|----------------|
| **Full reversal sprint** | `00` → `34` → `01` → `06` → `37` → `35` → `39` → `41` |
| **One cheat feature deep-dive** | `31` row → `30` → feature doc (`21`/`28`/`26`) → `62` for stack |
| **Post-match forensics** | `29` §25 → `60` → `48` → `09` (understand limits) |
| **Driver load + cheat driver** | `59` → `61` → `62` → `60` + script audit |
| **Telemetry-only** | `53` → `35` → `56` (label outputs `[inf]` until wired) |
| **New contributor onboarding** | `63` → `74` §15 → `66` → `68` → `17` → persona §2 |
| **Binary-by-binary RE sprint** | `73` → `34` → `41` one row per PE |
| **Live test discipline** | `75` L1–L6 → `31` row → `62` stack |

---

## 8. What this repo does **not** do

| Request | Response |
|---------|----------|
| Live Fortnite offsets / injectors | Use [`32`](32_internal_cheat_research_guide.md) structure only; [`../OFFSETS.md`](../OFFSETS.md) |
| Evasion / “UD” config | Detection surfaces only |
| Replace pinned IDA work | [`06`](06_ioctl_handlers_full_walk.md) RVAs are hypotheses until your SHA256 |
| Legal advice on bans | [`36`](36_reports_bans_and_enforcement.md) technical map only |

---

## 9. Suggested first week (mixed goals)

| Day | Focus | Output in `notes/` |
|-----|-------|---------------------|
| 1 | Read `13` + `50` + `63` | — |
| 2 | Install FN or vault PEs; `manifest.txt` | pin SHA256 |
| 3 | Static strings on service+agent | `telemetry_events.txt` partial |
| 4 | `Audit-DriverLoadTraces` before/after one session | ErrRpt diff |
| 5 | Pick **one** feature from `31`; read linked docs | one TestId row |
| 6 | Read `61`–`62` + your stack id | stack_id documented |
| 7 | Pick one backlog **R0x** from `41` | partial close |

---

## 10. Keep corpus honest

- Tag claims when you add findings: `[byte]` `[observed]` `[inf]` [`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md)  
- Link new facts to **one** canonical doc; update `58` roster if you add `67+`  
- Off-repo dossiers: [`22`](22_source_cross_reference.md) — resolve conflicts per pin

---

## 11. Maintenance checklist (corpus editors)

| When | Action |
|------|--------|
| New `docs/eac/NN_*.md` | Add row to [`58`](58_expanded_corpus_index.md) §2, [`README.md`](README.md) table, optional edge in **§1** here |
| New IOCTL / flag name proven on pin | Update **one** canonical doc; tag `[byte]`; mention TestId |
| Hypothesis disproven | Strike-through in source doc; do not delete history — note in [`64`](64_faq_and_reversal_pitfalls.md) if common trap |
| Tool added under `tools/` | [`tools/README.md`](../../tools/README.md) + §3 table above |
| README still says old doc range | Bump to current max (now **75**) |

---

## 13. Corpus “everything” files (meta)

| Doc | You get |
|-----|---------|
| [`74_universal_topic_atlas.md`](74_universal_topic_atlas.md) | 16 topic lanes, backlog/tools columns, 4-doc exam sets |
| [`73_eac_binary_surface_encyclopedia.md`](73_eac_binary_surface_encyclopedia.md) | Driver/service/agent/launcher/rules/game — grep + backlog per PE |
| [`75_observation_ladder_and_session_playbook.md`](75_observation_ladder_and_session_playbook.md) | L1–L6, Procmon, pre/post session checks |
| [`71_hypervisor_master_compendium.md`](71_hypervisor_master_compendium.md) | HV/VM deepest technical layer |
| [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) | Full numbered roster + week plans |

---

## 12. Cross-links

| Doc | Role |
|-----|------|
| [`67_document_dependency_map.md`](67_document_dependency_map.md) | Visual prereqs |
| [`64_faq_and_reversal_pitfalls.md`](64_faq_and_reversal_pitfalls.md) | FAQ |
| [`65_decision_trees.md`](65_decision_trees.md) | Branching choices |

---

*If a row is missing, add it here in the same table format and link from [`58`](58_expanded_corpus_index.md).*