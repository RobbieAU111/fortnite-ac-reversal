# Help hub — use this corpus for anything

**One page** to route any question to the right doc, tool, and `notes/` action. Corpus is **research / reversal / DFIR** on Fortnite EAC-EOS — not operational cheat delivery on live titles.

**Mega index:** [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) · **Terms:** [`50_master_glossary_and_taxonomy.md`](50_master_glossary_and_taxonomy.md) · **Entry:** [`00_START_HERE.md`](00_START_HERE.md)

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
| **VM / debug / launcher block** | [`51`](51_anti_debug_and_environment_catalog.md) | [`54`](54_launcher_game_error_compendium.md) | — |
| **Server-side** (inference) | [`56`](56_server_side_detection_inference.md) | [`53`](53_telemetry_event_dictionary.md) | — |
| **Game ↔ EOS SDK** | [`43`](43_eos_anticheat_client_bridge.md) | — | — |
| **Open RE tasks** | [`41`](41_reversal_research_backlog.md) | close in `notes/pins/` | manifest |
| **Stuck / pitfalls** | [`64`](64_faq_and_reversal_pitfalls.md) | [`65`](65_decision_trees.md) | — |
| **Lab setup** | [`66`](66_lab_vm_checklist.md) | [`17`](17_re_tooling_and_workflow.md) | snapshot VM |
| **Evidence / notes rules** | [`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md) | [`../../notes/README.md`](../../notes/README.md) | — |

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

---

## 3. Tools (repo)

| Script | Purpose |
|--------|---------|
| [`tools/Count-FmixSites.ps1`](../../tools/Count-FmixSites.ps1) | fmix site count on vaulted `.sys` |
| [`tools/Export-UnicodeStrings.ps1`](../../tools/Export-UnicodeStrings.ps1) | String harvest for IDA xrefs |
| [`tools/Audit-DriverLoadTraces.ps1`](../../tools/Audit-DriverLoadTraces.ps1) | Driver load DFIR snapshot |

Details: [`tools/README.md`](../../tools/README.md).

---

## 4. What this repo does **not** do

| Request | Response |
|---------|----------|
| Live Fortnite offsets / injectors | Use [`32`](32_internal_cheat_research_guide.md) structure only; [`../OFFSETS.md`](../OFFSETS.md) |
| Evasion / “UD” config | Detection surfaces only |
| Replace pinned IDA work | [`06`](06_ioctl_handlers_full_walk.md) RVAs are hypotheses until your SHA256 |
| Legal advice on bans | [`36`](36_reports_bans_and_enforcement.md) technical map only |

---

## 5. Suggested first week (mixed goals)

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

## 6. Keep corpus honest

- Tag claims when you add findings: `[byte]` `[observed]` `[inf]` [`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md)  
- Link new facts to **one** canonical doc; update `58` roster if you add `67+`  
- Off-repo dossiers: [`22`](22_source_cross_reference.md) — resolve conflicts per pin

---

## 7. Cross-links

| Doc | Role |
|-----|------|
| [`67_document_dependency_map.md`](67_document_dependency_map.md) | Visual prereqs |
| [`64_faq_and_reversal_pitfalls.md`](64_faq_and_reversal_pitfalls.md) | FAQ |
| [`65_decision_trees.md`](65_decision_trees.md) | Branching choices |

---

*If a row is missing, add it here in the same table format and link from [`58`](58_expanded_corpus_index.md).*