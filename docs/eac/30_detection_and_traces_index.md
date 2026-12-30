# Master index — aim, overlay, cheat guides, traces

**Full corpus (50–59 reference layer):** [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) · [`50_master_glossary_and_taxonomy.md`](50_master_glossary_and_taxonomy.md)

**One hub.** Deep content stays in linked files — do not duplicate long tables here.

| Entry | Doc |
|-------|-----|
| First visit | [`00_START_HERE.md`](00_START_HERE.md) |
| **Reverse EAC** | [`34`](34_eac_reversal_master_playbook.md) · [`37`–`48`](README.md) index · [`41`](41_reversal_research_backlog.md) |
| **Inject / map detections** | [`46_injection_detection_reversal_map.md`](46_injection_detection_reversal_map.md) |
| **ErrRpt / DFIR** | [`48_errrpt_registry_reference.md`](48_errrpt_registry_reference.md) · [`29`](29_fortnite_epic_eac_trace_catalog.md) |
| Full EAC pipeline | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) |
| Feature → flags | [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) |

---

## Cheat development (linear guides)

| Architecture | Start here |
|--------------|------------|
| **Internal** (IL2CPP, inject, hooks, memory aim) | [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md) |
| **External** (broker, overlay, input) | [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md) |

---

## Aim (detail docs)

| Doc | Contents |
|-----|----------|
| [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) | W2S, smoothing, input backends |
| [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md) | `input_worker`, `0x1A` |
| [`49_internal_aim_methods_catalog.md`](49_internal_aim_methods_catalog.md) | **Internal aim methods (M1–M10) quick catalog** |
| [`28_memory_aim_detection.md`](28_memory_aim_detection.md) | Internal / silent aim — detection deep dive |

---

## Overlay

| Doc | Contents |
|-----|----------|
| [`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md) | `0x13`, `0x1B`, rules `0x20`/`0x21` |

---

## Traces & enforcement

| Doc | Contents |
|-----|----------|
| [`36_reports_bans_and_enforcement.md`](36_reports_bans_and_enforcement.md) | **Reports → bans** — all scopes, timing, HWID, policy, vernacular |
| [`07_ban_taxonomy.md`](07_ban_taxonomy.md) | EOS reason codes + Epic policy links |
| [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) | **Master** paths, registry, launcher errors, DFIR |
| [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) | Cleaner steps + community notes |
| [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) | Live HWID collectors |

---

## Kernel · spoofer · tiers

| Doc | Contents |
|-----|----------|
| [`10_cheat_architectures.md`](10_cheat_architectures.md) | DMA, GPU, kmbox, BYOVD |
| [`25_external_cheat_driver_matrix.md`](25_external_cheat_driver_matrix.md) | Broker vs EAC |
| [`23_spoofer_layers_fortnite_eac.md`](23_spoofer_layers_fortnite_eac.md) | Spoofer layers |
| [`03_ioctl_surface.md`](03_ioctl_surface.md) | IOCTL bank |

---

## Reading order by task

| Task | Path |
|------|------|
| Build internal prototype (lab) | 32 → OFFSETS → 19 → 28 |
| Build external prototype (lab) | 33 → 25 → 21 → 26 → 27 |
| Overlay RE only | 13 §2.4 → 26 → `pbrules` `0x20`/`0x21` |
| DFIR | 29 → 09 |
| Map one cheat feature | 31 |

---

## Workers × flags `[byte]`

| Worker | Period | Flag high-byte |
|--------|--------|----------------|
| scan_worker | ~2s | `0x10`–`0x13`, `0x16` |
| integrity_worker | ~2s | `0x14` |
| env_worker | ~30s | `0x1C` |
| input_worker | continuous | `0x1A` |
| capture_worker | gated | `0x1B` |

Full decoder: [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) §3.

---

*Re-verify on each EAC CDN pin.*