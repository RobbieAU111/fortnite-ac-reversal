# FAQ & reversal pitfalls

Quick answers and **common mistakes** when using the Fortnite EAC-EOS corpus. Hub: [`63_help_hub_everything.md`](63_help_hub_everything.md).

---

## 1. General

### Is there a local “banned” file?

**No.** Ban state is server-side; locally you have telemetry caches, `ErrRpt_*`, and DFIR history [`36`](36_reports_bans_and_enforcement.md) §8 · [`13`](13_fortnite_eac_detections_digest.md) §7.5.

### Does cleaning logs unban?

**No** for account/HWID backend; may only affect local DFIR story [`09`](09_cleaner_ban_traces.md).

### Launcher error vs in-game ban?

Launcher **`launcher_error.*`** blocks start — not the same as deferred account ban [`54`](54_launcher_game_error_compendium.md) · [`36`](36_reports_bans_and_enforcement.md) §9.

### Is internal safer than external?

**Different** detection lanes — not strictly “safer” [`62`](62_driver_loading_for_external_internal_stacks.md) · [`28`](28_memory_aim_detection.md).

---

## 2. Pinning & RVAs

### RVAs in `06` do not match my IDA

**Expected** if SHA256 differs. Re-pin; use [`45`](45_vmprotect_ioctl_recovery_notes.md) dynamic log; never mix builds [`22`](22_source_cross_reference.md).

### I have no Fortnite installed

Use someone else’s vaulted PEs **only** with license/permission; static RE still works. Traces doc [`29`](29_fortnite_epic_eac_trace_catalog.md) needs a host with installs for live audit.

### fmix count not ~1176

Re-document on your `.sys`; driver rebuild changed layout [`38`](38_fmix_dispatch_and_pbrules.md) · `Count-FmixSites.ps1`.

---

## 3. Driver loading

### Persistent `Services\EasyAntiCheat_EOSSys`?

**Should be absent at rest** on current EOS Fortnite [`09`](09_cleaner_ban_traces.md). Hunt **`ErrRpt_LastInit*`** instead [`60`](60_driver_load_traces_and_forensics.md).

### Two drivers = spoofer + cheat?

**High risk** — double enumeration [`62`](62_driver_loading_for_external_internal_stacks.md) **H1**.

### EAC driver vs cheat driver?

Epic **L2** always loads in session; cheat driver is **optional** **A1** etc. [`61`](61_driver_loading_techniques.md).

---

## 4. IOCTL & VMProtect

### Cannot find IOCTL constants in `.text`

**By design** — VM bytecode [`06`](06_ioctl_handlers_full_walk.md) · [`45`](45_vmprotect_ioctl_recovery_notes.md).

### Game process IOCTL to EAC device?

**Should not happen** — service only [`03`](03_ioctl_surface.md) · [`42`](42_ioctl_to_agent_correlation.md).

---

## 5. Workers & flags

### Which worker fires first?

Depends on feature — scan ~2s, input continuous [`39`](39_agent_workers_reversal.md). Log with instrumented lab, not guesses.

### Full list of `REPORT_FLAG` subcodes?

**Not in repo** until pinned lab closes **R03** [`41`](41_reversal_research_backlog.md) · workbook [`57`](57_flag_family_workbook.md).

---

## 6. Aim / overlay

### Memory aim avoids `0x1A`?

**No** — desync path often **worse** [`28`](28_memory_aim_detection.md) §5 · [`27`](27_aim_input_integrity_and_detection.md).

### HWND overlay without cheat driver?

Possible **X1** — still `0x13` [`26`](26_eac_overlay_detection_surfaces.md).

### `pbrules` `0x80` for internals?

**HID / mouse drivers** — external class [`49`](49_internal_aim_methods_catalog.md) §1.

---

## 7. HWID / TPM

### TPM clear = unban?

**Unlikely alone**; may destroy BitLocker [`08`](08_hwid_fingerprinting.md) · [`09`](09_cleaner_ban_traces.md).

### What does `ErrRpt_LastInitInfo1` mean?

Last **kernel VA** of mapped EAC driver — not HWID [`48`](48_errrpt_registry_reference.md).

### Which single doc should I open first?

**[`63_help_hub_everything.md`](63_help_hub_everything.md)** — use §1 “I want to…” or §4 symptom table. Panorama without routing: [`58`](58_expanded_corpus_index.md).

### Too many docs — where is the “short” version?

[`13`](13_fortnite_eac_detections_digest.md) digest (~one sitting). Deep dives are intentionally split by binary and feature; [`67`](67_document_dependency_map.md) shows what depends on what.

### How do I log lab results so they help the next person?

[`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md) + copy [`notes/pins/manifest.template.txt`](../../notes/pins/manifest.template.txt). One **TestId** per ladder step in [`notes/README.md`](../../notes/README.md).

### Can this repo tell me if a specific cheat is detected?

Only **surfaces and methodology** — pick the feature in [`31`](31_cheat_feature_detection_matrix.md), your stack in [`62`](62_driver_loading_for_external_internal_stacks.md), then run your own pinned tests. No vendor verdicts without evidence tags.

### Where is the full HV/VM write-up?

**[`71_hypervisor_master_compendium.md`](71_hypervisor_master_compendium.md)** (TLFS, VM-exits, EAC pipeline, appendices). EAC-specific reversal sprint: **[`72`](72_eac_hv_vm_detection_reversal.md)** + backlog **R15–R24** in [`41`](41_reversal_research_backlog.md).

### “Ring 0 hypervisor” — ring 0 or ring -1?

The **driver `.sys`** is **ring 0**; **VMX root** on exits is **ring -1**. [`70_ring0_hypervisor_bridge.md`](70_ring0_hypervisor_bridge.md). EAC **`EasyAntiCheat_EOS.sys`** is ring 0 and **probes** other HV — it is not the platform hypervisor.

### “Ring 1 hypervisor” — which doc?

**Ring -1** (VMX root), not legacy ring 1. Start [`69_ring_minus1_hypervisor_tutorial.md`](69_ring_minus1_hypervisor_tutorial.md) (modules M0–M12, CPUID/MSR tables, EAC layer map, lab L01–L12); code snippets in [`20`](20_hypervisor_reference.md).

### Driver loading vs injection — different docs?

**Yes.** Load path: `59`–`62` + `60` forensics. Inject/map: [`46`](46_injection_detection_reversal_map.md) + internal track [`32`](32_internal_cheat_research_guide.md). Both can matter for stack **H1** in `62`.

---

## 8. Pitfalls (do not)

| Pitfall | Why |
|---------|-----|
| Mix S1 kernel base with S3 user bases | Wrong conclusions [`22`](22_source_cross_reference.md) |
| Public main-account Fortnite testing | Deferred bans, HWID |
| WinDbg attached during match | `0x17` / `error_debugger` [`51`](51_anti_debug_and_environment_catalog.md) |
| Commit `prod-fn` / dumps to git | Policy + size |
| Trust vendor “UD” without `31` row | Unproven |
| Skip testing ladder step 1–4 | Noise in live rows [`ARCHITECTURE`](../ARCHITECTURE.md) §5 |
| Duplicate long tables in new docs | Link [`58`](58_expanded_corpus_index.md) instead |

---

## 9. Navigation & “everything”

### Too many markdown files — where is the master list?

[`74_universal_topic_atlas.md`](74_universal_topic_atlas.md) (topics) · [`73_eac_binary_surface_encyclopedia.md`](73_eac_binary_surface_encyclopedia.md) (each PE) · [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) (numbers 00–75).

### Which binary do I open in IDA first?

Depends on goal — [`73`](73_eac_binary_surface_encyclopedia.md) §10 order: usually **manifest all** → strings on **service + agent** → **driver** disasm → **launcher** errors.

### How do I run a live test without wasting accounts?

[`75_observation_ladder_and_session_playbook.md`](75_observation_ladder_and_session_playbook.md) — stay L1–L4 until `notes/` row exists; L5+ throwaway only.

### What's the difference between 63 and 74?

**63** = routes one question to one doc. **74** = dense tables for every lane with backlog/tools columns.

### IOCTL vs worker vs flag?

**Driver IOCTL** [`06`] feeds **service** [`35`] feeds **agent workers** [`39`] emit **flags** [`57`] and kicks — timeline [`42`].

### pbrules vs in-driver rules?

Both matter: CDN **`pbrules.bin`** [`47`] + driver fmix compare [`38`]; overlap backlog **R13**.

### Is DMA the same doc cluster as hypervisor?

**No.** DMA [`02`, `25`] vs HV [`71`–`72`]. Digest separates rows [`13`].

### Manual map vs signed driver load?

[`19`](19_manual_mapper_reference.md) + launcher `error_deleted_driver` [`54`]. EAC L2 still loads separately [`61`].

### Where are all 62 launcher errors?

[`54`](54_launcher_game_error_compendium.md) §1 — re-export strings each pin **R08**.

### env_worker vs launcher HWID?

Launcher gates at start; **env_worker** drifts during match [`52`] → `0x1C`.

---

## 10. Still blocked?

1. Name **goal** (driver / ban / external / …)  
2. Open [`63`](63_help_hub_everything.md) §1 or §4 symptom row  
3. If RE blocked: check [`41`](41_reversal_research_backlog.md) — might be **open by design** until pin  
4. Record blocker in `notes/` with SHA256 + symptom  
5. Scan [`74`](74_universal_topic_atlas.md) § for your lane

---

*Add FAQ entries when the same question repeats in your lab.*