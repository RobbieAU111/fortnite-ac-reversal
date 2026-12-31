# EAC-EOS research bundle — file index

**Navigation:** [`63_help_hub_everything.md`](63_help_hub_everything.md) **(help with anything)** · [`00_START_HERE.md`](00_START_HERE.md) · [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) · [`50_master_glossary_and_taxonomy.md`](50_master_glossary_and_taxonomy.md)

**Cheat guides:** [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md) · [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md)

---

## Core

| File | Topic |
|------|-------|
| [34_eac_reversal_master_playbook.md](34_eac_reversal_master_playbook.md) | **Master EAC RE playbook** (pin → driver → IOCTL/VM → service → agent → lab) |
| [35_service_agent_ipc_and_telemetry.md](35_service_agent_ipc_and_telemetry.md) | EACP pipe, shared section, REPORT_* opcodes, TPM, telemetry |
| [37_ring0_callbacks_minifilter.md](37_ring0_callbacks_minifilter.md) | Ob/Ps/Cm callbacks, minifilter, handle strip RE |
| [38_fmix_dispatch_and_pbrules.md](38_fmix_dispatch_and_pbrules.md) | fmix64 API resolve, VM IOCTL link, pbrules sections |
| [40_launcher_preflight_reversal.md](40_launcher_preflight_reversal.md) | launcher_error / game_error reversal |
| [39_agent_workers_reversal.md](39_agent_workers_reversal.md) | Seven in-game workers — IDA / lab |
| [41_reversal_research_backlog.md](41_reversal_research_backlog.md) | Open RE tasks R01–R14 |
| [42_ioctl_to_agent_correlation.md](42_ioctl_to_agent_correlation.md) | IOCTL timeline vs pipe reports |
| [43_eos_anticheat_client_bridge.md](43_eos_anticheat_client_bridge.md) | Shipping EXE / EOS SDK notifies |
| [44_service_static_reversal.md](44_service_static_reversal.md) | `EasyAntiCheat_EOS.exe` deep dive |
| [45_vmprotect_ioctl_recovery_notes.md](45_vmprotect_ioctl_recovery_notes.md) | VMP IOCTL recovery methodology |
| [46_injection_detection_reversal_map.md](46_injection_detection_reversal_map.md) | 14 inject techniques × RE hooks |
| [47_pbrules_binary_layout.md](47_pbrules_binary_layout.md) | Rules blob parser blueprint |
| [48_errrpt_registry_reference.md](48_errrpt_registry_reference.md) | Registry keys catalog |
| [49_internal_aim_methods_catalog.md](49_internal_aim_methods_catalog.md) | Internal aim M1–M10 |
| [50_master_glossary_and_taxonomy.md](50_master_glossary_and_taxonomy.md) | Terms, IOCTL, flags, workers |
| [51_anti_debug_and_environment_catalog.md](51_anti_debug_and_environment_catalog.md) | Debug / VM / BCD probes |
| [52_hwid_collection_layer_map.md](52_hwid_collection_layer_map.md) | HWID by ring |
| [53_telemetry_event_dictionary.md](53_telemetry_event_dictionary.md) | AntiCheat.* / DataRouter |
| [54_launcher_game_error_compendium.md](54_launcher_game_error_compendium.md) | All error keys |
| [55_eac_usermode_system32_hooks.md](55_eac_usermode_system32_hooks.md) | Nt*VirtualMemory hooks |
| [56_server_side_detection_inference.md](56_server_side_detection_inference.md) | Backend model |
| [57_flag_family_workbook.md](57_flag_family_workbook.md) | REPORT_FLAG 0x10–0x1D |
| [58_expanded_corpus_index.md](58_expanded_corpus_index.md) | Mega index & reading plans |
| [59_driver_session_lifecycle.md](59_driver_session_lifecycle.md) | Transient driver timeline |
| [60_driver_load_traces_and_forensics.md](60_driver_load_traces_and_forensics.md) | Driver load/unload artifacts & audit |
| [61_driver_loading_techniques.md](61_driver_loading_techniques.md) | Loading techniques L1–L3, A1–A5 + EAC detection |
| [62_driver_loading_for_external_internal_stacks.md](62_driver_loading_for_external_internal_stacks.md) | Driver load × external/internal/hybrid stacks |
| [63_help_hub_everything.md](63_help_hub_everything.md) | Master routing + personas + tools |
| [64_faq_and_reversal_pitfalls.md](64_faq_and_reversal_pitfalls.md) | FAQ & common mistakes |
| [65_decision_trees.md](65_decision_trees.md) | Branching navigation |
| [66_lab_vm_checklist.md](66_lab_vm_checklist.md) | VM / Procmon / ladder |
| [67_document_dependency_map.md](67_document_dependency_map.md) | Doc dependency graphs |
| [68_evidence_and_notes_standards.md](68_evidence_and_notes_standards.md) | Evidence tags & notes |
| [13_fortnite_eac_detections_digest.md](13_fortnite_eac_detections_digest.md) | End-to-end mental model, workers, flags, enforcement |
| [16_eac_architecture_notes.md](16_eac_architecture_notes.md) | Public-knowledge EAC-EOS architecture |
| [17_re_tooling_and_workflow.md](17_re_tooling_and_workflow.md) | RE tooling belt + workflow (→ playbook 34) |
| [22_source_cross_reference.md](22_source_cross_reference.md) | External write-up provenance |

## Kernel & driver

| File | Topic |
|------|-------|
| [01_driver_load_and_init.md](01_driver_load_and_init.md) | `DriverEntry`, callbacks, device |
| [02_physical_memory_paths.md](02_physical_memory_paths.md) | Physical/MMIO, DMA correlation |
| [03_ioctl_surface.md](03_ioctl_surface.md) | `0x22E0xx` IOCTL bank, per-EPROCESS auth |
| [04_kernel_module_integrity.md](04_kernel_module_integrity.md) | Load-image integrity |
| [05_historical_bypass_surface_kernel.md](05_historical_bypass_surface_kernel.md) | Historical kernel bypass categories |
| [06_ioctl_handlers_full_walk.md](06_ioctl_handlers_full_walk.md) | Handler-level IOCTL walk |
| [14_kernel_refs_matrix.md](14_kernel_refs_matrix.md) | Research ↔ driver compliance matrix |
| [18_kernel_driver_reference.md](18_kernel_driver_reference.md) | Windows driver architecture primer |
| [19_manual_mapper_reference.md](19_manual_mapper_reference.md) | Manual map + detection artifacts |
| [20_hypervisor_reference.md](20_hypervisor_reference.md) | HV / EPT implementation reference |
| [69_ring_minus1_hypervisor_tutorial.md](69_ring_minus1_hypervisor_tutorial.md) | Ring -1 tutorial + EAC observables |
| [70_ring0_hypervisor_bridge.md](70_ring0_hypervisor_bridge.md) | Ring 0 HV drivers, VMXON, EAC `.sys` |
| [71_hypervisor_master_compendium.md](71_hypervisor_master_compendium.md) | **Master** HV/VM reference (TLFS, exits, EAC) |
| [72_eac_hv_vm_detection_reversal.md](72_eac_hv_vm_detection_reversal.md) | Reverse EAC HV/VM detection (R15–R24) |
| [73_eac_binary_surface_encyclopedia.md](73_eac_binary_surface_encyclopedia.md) | Per-PE surfaces, strings, backlog |
| [74_universal_topic_atlas.md](74_universal_topic_atlas.md) | **Deep index all topics** |
| [75_observation_ladder_and_session_playbook.md](75_observation_ladder_and_session_playbook.md) | L1–L6 testing + session ritual |

## Enforcement, HWID, traces

| File | Topic |
|------|-------|
| [36_reports_bans_and_enforcement.md](36_reports_bans_and_enforcement.md) | **REPORT_* → telemetry → kicks → all ban types** |
| [07_ban_taxonomy.md](07_ban_taxonomy.md) | EOS reasons, scopes, ban timing |
| [08_hwid_fingerprinting.md](08_hwid_fingerprinting.md) | HWID collectors, TPM, composite |
| [09_cleaner_ban_traces.md](09_cleaner_ban_traces.md) | Cleaner inventory + community notes |
| [29_fortnite_epic_eac_trace_catalog.md](29_fortnite_epic_eac_trace_catalog.md) | **Master** filesystem/registry/DFIR catalog |

## Cheat tiers & detection

| File | Topic |
|------|-------|
| [10_cheat_architectures.md](10_cheat_architectures.md) | DMA, GPU, kmbox, launcher errors, injection |
| [21_external_aim_methods_reference.md](21_external_aim_methods_reference.md) | External aim math + input backends |
| [25_external_cheat_driver_matrix.md](25_external_cheat_driver_matrix.md) | External broker vs EAC |
| [26_eac_overlay_detection_surfaces.md](26_eac_overlay_detection_surfaces.md) | Overlay `0x13`, capture `0x1B` |
| [27_aim_input_integrity_and_detection.md](27_aim_input_integrity_and_detection.md) | `input_worker`, `0x1A` |
| [49_internal_aim_methods_catalog.md](49_internal_aim_methods_catalog.md) | Internal aim methods M1–M10 (catalog) |
| [28_memory_aim_detection.md](28_memory_aim_detection.md) | Internal / memory aim — detection |
| [30_detection_and_traces_index.md](30_detection_and_traces_index.md) | Hub index |
| [31_cheat_feature_detection_matrix.md](31_cheat_feature_detection_matrix.md) | Feature × detection matrix |
| [32_internal_cheat_research_guide.md](32_internal_cheat_research_guide.md) | **Internal dev guide** |
| [33_external_cheat_research_guide.md](33_external_cheat_research_guide.md) | **External dev guide** |

## Spoofer (Fortnite)

| File | Topic |
|------|-------|
| [23_spoofer_layers_fortnite_eac.md](23_spoofer_layers_fortnite_eac.md) | Layers, env_worker, Win11 26H2 |
| [24_driver_stack_hwid_fortnite.md](24_driver_stack_hwid_fortnite.md) | HWID hook graph |

## Evidence tags

| Tag | Meaning |
|-----|---------|
| `[byte]` | Pinned PE / carved corpus |
| `[observed]` | Live capture |
| `[inf]` | Inference |
| `[ext]` | Epic/EOS public contract |

## Provenance

Some docs cite `ARCHITECTURAL_FACTS.md`, `EAC_MASTER_DOSSIER.md`, etc. from the original research workspace (not in this repo). Re-verify on your pin before relying on RVAs or names.