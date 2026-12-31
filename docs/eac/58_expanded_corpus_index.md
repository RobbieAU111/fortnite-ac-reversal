# Expanded corpus index — read everything

**Mega-navigation** for the Fortnite EAC-EOS reversal bundle. Use when you want **maximum coverage**, not a single feature track.

**Help anything:** [`63_help_hub_everything.md`](63_help_hub_everything.md) · **Start:** [`00_START_HERE.md`](00_START_HERE.md) · **Digest:** [`13`](13_fortnite_eac_detections_digest.md) · **Glossary:** [`50`](50_master_glossary_and_taxonomy.md)

---

## 1. Reading plans (by time budget)

### 2 hours — executive model

0. [`63`](63_help_hub_everything.md) — bookmark for routing · [`74`](74_universal_topic_atlas.md) — all topics  
1. [`13`](13_fortnite_eac_detections_digest.md) §0–2  
2. [`36`](36_reports_bans_and_enforcement.md) §1–3  
3. [`50`](50_master_glossary_and_taxonomy.md)  
4. [`31`](31_cheat_feature_detection_matrix.md) §1–3  

### 1 day — reversal-ready

| Block | Docs |
|-------|------|
| Morning kernel | [`01`](01_driver_load_and_init.md) → [`03`](03_ioctl_surface.md) → [`06`](06_ioctl_handlers_full_walk.md) → [`37`](37_ring0_callbacks_minifilter.md) → [`38`](38_fmix_dispatch_and_pbrules.md) → [`45`](45_vmprotect_ioctl_recovery_notes.md) |
| Mid user-mode | [`44`](44_service_static_reversal.md) → [`35`](35_service_agent_ipc_and_telemetry.md) → [`39`](39_agent_workers_reversal.md) → [`42`](42_ioctl_to_agent_correlation.md) |
| Afternoon game | [`40`](40_launcher_preflight_reversal.md) → [`54`](54_launcher_game_error_compendium.md) → [`43`](43_eos_anticheat_client_bridge.md) |
| Evening traces | [`29`](29_fortnite_epic_eac_trace_catalog.md) → [`48`](48_errrpt_registry_reference.md) → [`09`](09_cleaner_ban_traces.md) |

### 1 week — lab program

Follow [`34`](34_eac_reversal_master_playbook.md) + [`41`](41_reversal_research_backlog.md) R01–R14, logging to `notes/pins/`. Add cheat-surface tracks only as needed:

| Track | Docs |
|-------|------|
| External | [`33`](33_external_cheat_research_guide.md) · [`21`](21_external_aim_methods_reference.md) · [`25`](25_external_cheat_driver_matrix.md) |
| Internal | [`32`](32_internal_cheat_research_guide.md) · [`49`](49_internal_aim_methods_catalog.md) · [`28`](28_memory_aim_detection.md) · [`46`](46_injection_detection_reversal_map.md) |
| Hypervisor / VM | [`71`](71_hypervisor_master_compendium.md) · [`72`](72_eac_hv_vm_detection_reversal.md) · [`69`](69_ring_minus1_hypervisor_tutorial.md) · [`70`](70_ring0_hypervisor_bridge.md) |
| Overlay / input | [`26`](26_eac_overlay_detection_surfaces.md) · [`27`](27_aim_input_integrity_and_detection.md) |
| HWID / spoof | [`08`](08_hwid_fingerprinting.md) · [`52`](52_hwid_collection_layer_map.md) · [`23`](23_spoofer_layers_fortnite_eac.md) |

---

## 2. Doc roster by number (00–75)

| # | File | Topic |
|---|------|--------|
| 00 | START_HERE | Entry |
| 01–06 | driver load → IOCTL walk | Kernel core |
| 07–09 | bans, HWID, cleaner | Enforcement & DFIR |
| 10 | cheat_architectures | Tiers, BYOVD, HV |
| 13 | digest | Single mental model |
| 14–20 | matrices, mapper, HV | Adjacent arch |
| 21–28 | aim, overlay, memory aim | Feature detection |
| 29 | trace catalog | Paths, timelines |
| 30–31 | indices, matrix | Navigation |
| 32–33 | internal/external guides | Cheat research (not ops) |
| 34 | master playbook | RE program |
| 35–48 | IPC, ring0, workers, … | Specialized reversal |
| 49 | internal aim catalog | M1–M10 |
| 50 | glossary | Terms & IDs |
| 51 | anti-debug catalog | Environment probes |
| 52 | HWID layer map | Who collects what |
| 53 | telemetry dictionary | AntiCheat.* events |
| 54 | error compendium | All error keys |
| 55 | System32 usermode DLL | Nt hooks |
| 56 | server inference | Backend model |
| 57 | flag workbook | 0x10–0x1D |
| 58 | this index | Read everything |
| 59 | driver_session_lifecycle | Transient .sys load/unload |
| 60 | driver_load_traces_and_forensics | Registry, EVTX, ErrRpt, DFIR |
| 61 | driver_loading_techniques | L1/L2 EAC load vs BYOVD/manual map |
| 62 | driver_loading_for_external_internal_stacks | Ex/in stacks X1–I2, H1, timelines |
| 63 | help_hub_everything | **Start here for any question** |
| 64 | faq_and_reversal_pitfalls | FAQ + mistakes |
| 65 | decision_trees | Which doc next |
| 66 | lab_vm_checklist | Disposable VM setup |
| 67 | document_dependency_map | Mermaid prereqs |
| 68 | evidence_and_notes_standards | Tags + TestId + git rules |
| 69 | ring_minus1_hypervisor_tutorial | **HV tutorial** M0–M12, CPUID/MSR |
| 70 | ring0_hypervisor_bridge | **Ring 0 HV** `.sys` vs ring -1, EAC vs cheat |
| 71 | hypervisor_master_compendium | **Mega HV/VM reference** + appendices |
| 72 | eac_hv_vm_detection_reversal | EAC HV reversal sprint + R15–R24 |
| 73 | eac_binary_surface_encyclopedia | Per-PE RE map + IOCTL/strings |
| 74 | universal_topic_atlas | Deep index every topic lane |
| 75 | observation_ladder_and_session_playbook | L1–L6 + session ritual |

---

## 3. Tools & notes

| Path | Role |
|------|------|
| [`tools/`](../../tools/README.md) | fmix count, string export |
| [`notes/`](../../notes/README.md) | Pin manifest, experiments |

---

## 4. What still requires vaulted binaries

| Item | Backlog |
|------|---------|
| SESSION_AUTH buffer | R01 |
| Ob mask table | R02 |
| Flag subcodes | R03 |
| 0x22E047 consumer | R04 |
| pbrules record layout | R07 |
| Telemetry JSON schema | static strings + lab |

No amount of markdown replaces **SHA256-pinned** IDA/WinDbg rows.

---

## 5. External provenance

[`22_source_cross_reference.md`](22_source_cross_reference.md) — off-repo dossiers; resolve conflicts per pin.

---

## 6. Maintenance

When adding doc **76+**:

1. Add row to this file §2 and [`63`](63_help_hub_everything.md) §1 if user-facing.  
2. Link from [`README.md`](README.md) + [`50`](50_master_glossary_and_taxonomy.md) if new term.  
3. Update [`13`](13_fortnite_eac_detections_digest.md) §11 table · bump root README doc range.

---

*Corpus is research documentation — pin, measure, tag evidence.*