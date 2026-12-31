# Fortnite EAC-EOS Reversal & Cheat Architecture Research

Knowledge base for reversing **Easy Anti-Cheat EOS** on Fortnite and documenting cheat-tier **detection surfaces** (kernel, user-mode agent, rules CDN, traces). Pinned primarily to the **Dec 2026** EAC-EOS build.

Evidence tags: `[byte]` · `[observed]` · `[inf]` · `[ext]`. Re-verify handlers and offsets on your pin.

---

## Start here (one door)

| Doc | Role |
|-----|------|
| **[`docs/eac/74_universal_topic_atlas.md`](docs/eac/74_universal_topic_atlas.md)** | **Deep index every topic** (driver, aim, HV, bans, traces, …) |
| **[`docs/eac/63_help_hub_everything.md`](docs/eac/63_help_hub_everything.md)** | **Route one question** (symptom tables, personas) |
| **[`docs/eac/73_eac_binary_surface_encyclopedia.md`](docs/eac/73_eac_binary_surface_encyclopedia.md)** | **Per-PE** RE map (.sys / .exe / .dll / launcher) |
| **[`docs/eac/00_START_HERE.md`](docs/eac/00_START_HERE.md)** | Entry point, tracks, binary roster, pin checklist |
| **[`docs/eac/34_eac_reversal_master_playbook.md`](docs/eac/34_eac_reversal_master_playbook.md)** | **EAC reversal program** (driver, service, agent, IOCTL, dynamic lab) |
| [`docs/eac/13_fortnite_eac_detections_digest.md`](docs/eac/13_fortnite_eac_detections_digest.md) | Full pipeline digest |
| [`docs/eac/30_detection_and_traces_index.md`](docs/eac/30_detection_and_traces_index.md) | Hub: aim, overlay, traces |
| [`docs/eac/31_cheat_feature_detection_matrix.md`](docs/eac/31_cheat_feature_detection_matrix.md) | Feature → EAC flags → docs |

### Cheat architecture guides (linear)

| Model | Guide |
|-------|--------|
| **Internal** (inject, IL2CPP, hooks, memory aim) | [`docs/eac/32_internal_cheat_research_guide.md`](docs/eac/32_internal_cheat_research_guide.md) |
| **External** (broker, overlay, input) | [`docs/eac/33_external_cheat_research_guide.md`](docs/eac/33_external_cheat_research_guide.md) |
| Short overview | [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md) |

### Traces & bans

| Topic | Doc |
|-------|-----|
| **Reports → all ban types** | [`docs/eac/36_reports_bans_and_enforcement.md`](docs/eac/36_reports_bans_and_enforcement.md) |
| EOS enums + policy | [`docs/eac/07_ban_taxonomy.md`](docs/eac/07_ban_taxonomy.md) |
| All paths / registry / logs | [`docs/eac/29_fortnite_epic_eac_trace_catalog.md`](docs/eac/29_fortnite_epic_eac_trace_catalog.md) |
| Cleaner inventory + notes | [`docs/eac/09_cleaner_ban_traces.md`](docs/eac/09_cleaner_ban_traces.md) |
| HWID | [`docs/eac/08_hwid_fingerprinting.md`](docs/eac/08_hwid_fingerprinting.md) · [`docs/SPOOFING.md`](docs/SPOOFING.md) |

---

## Tracks (kernel · features · spoofer)

**EAC reversal:** [`58` read-all index](docs/eac/58_expanded_corpus_index.md) · [`13` digest](docs/eac/13_fortnite_eac_detections_digest.md) · [`50` glossary](docs/eac/50_master_glossary_and_taxonomy.md) · [`34` playbook](docs/eac/34_eac_reversal_master_playbook.md) · docs **00–75** in [`docs/eac/README.md`](docs/eac/README.md) (**everything:** [`74` atlas](docs/eac/74_universal_topic_atlas.md) · [`73` binaries](docs/eac/73_eac_binary_surface_encyclopedia.md) · hub [`63`](docs/eac/63_help_hub_everything.md))

**Kernel / driver:** [`01`](docs/eac/01_driver_load_and_init.md) → [`03`](docs/eac/03_ioctl_surface.md) → [`06`](docs/eac/06_ioctl_handlers_full_walk.md) → [`04`](docs/eac/04_kernel_module_integrity.md) → [`14`](docs/eac/14_kernel_refs_matrix.md)

**Aim · overlay · memory:** [`21`](docs/eac/21_external_aim_methods_reference.md) · [`26`](docs/eac/26_eac_overlay_detection_surfaces.md) · [`27`](docs/eac/27_aim_input_integrity_and_detection.md) · [`28`](docs/eac/28_memory_aim_detection.md)

**Spoofer (Fortnite):** [`23`](docs/eac/23_spoofer_layers_fortnite_eac.md) · [`24`](docs/eac/24_driver_stack_hwid_fortnite.md) · [`25`](docs/eac/25_external_cheat_driver_matrix.md)

**Full file index:** [`docs/eac/README.md`](docs/eac/README.md)

---

## Repository layout

```
docs/
  ARCHITECTURE.md          Brief external/internal/spoofer sketch → guides 32/33
  OFFSETS.md               IL2CPP offset pipeline (no values stored)
  SPOOFING.md              HWID spoofer surfaces
  eac/
    00_START_HERE.md       ← navigation entry
    01–14, 16–22           Kernel + reference + dossier cross-refs
    23–25                  Spoofer + external driver matrix
    26–28                  Overlay, input aim, memory aim
    29                     Trace catalog (master)
    30–31                  Index + feature matrix
    32–33                  Internal / external research guides
notes/                     Experiment log (see notes/README.md)
tools/                     fmix counter, etc. (see tools/README.md)
```

---

## Research method

Static (IDA on `EasyAntiCheat_EOS.sys`) · dynamic (WinDbg, Procmon) · differential (pin hashes) · behavioral (EACP, telemetry). Record every row in `notes/` with build + EAC deployment hashes.

---

## Status

Remote: `https://github.com/RobbieAU111/fortnite-ac-reversal.git`  
Corpus is documentation-only; large binaries and offsets stay out of git.