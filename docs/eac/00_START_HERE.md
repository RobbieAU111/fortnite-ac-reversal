# Start here — Fortnite EAC-EOS reversal bundle

**Need anything?** [`63_help_hub_everything.md`](63_help_hub_everything.md) · **All topics:** [`74`](74_universal_topic_atlas.md) · **Each binary:** [`73`](73_eac_binary_surface_encyclopedia.md) · **Live tests:** [`75`](75_observation_ladder_and_session_playbook.md) · FAQ [`64`](64_faq_and_reversal_pitfalls.md)

**What this repo is:** A pinned, cross-linked research corpus for **Easy Anti-Cheat EOS on Fortnite** — kernel IOCTLs, user-mode agent workers, rules CDN, enforcement timing, cheat-tier detection surfaces, and local trace catalogs. It is for **reversal, DFIR, and controlled lab work**, not operational bypass instructions.

**Pin before you trust:** Handler RVAs, IOCTL semantics, `pbrules` contents, and Fortnite game offsets **rotate**. Every serious claim should name a **binary SHA256** or CDN deployment id. Tags:

| Tag | Meaning |
|-----|---------|
| `[byte]` | Carved / verified on pinned PEs in the source workspace |
| `[observed]` | Live host capture |
| `[inf]` | Structural inference |
| `[ext]` | Public Epic/EOS contract or policy |

Default pin referenced across docs: **Dec 2026** Fortnite EAC-EOS (`EasyAntiCheat_EOS.sys` ~46 MiB, 15 IOCTLs `0x22E007`–`0x22E06B`).

---

## 1. Pick your track (5 minutes → right doc)

```
                    ┌─────────────────────────────────────┐
                    │ 13 — full digest (mental model)      │
                    └──────────────────┬──────────────────┘
         ┌───────────────┬───────────┼───────────┬───────────────┐
         ▼               ▼           ▼           ▼               ▼
    Kernel ring0    User agent   Cheat feats   DFIR/traces    HWID/spoof
    01→03→06→04     16, 13§2.4   30 → 31      29 → 09        08, 23, 24
    14 matrix       17 tooling   21–28       07 bans        SPOOFING.md
```

| You want to… | Read in order |
|--------------|----------------|
| **Reverse engineer EAC (full program)** | [`34`](34_eac_reversal_master_playbook.md) → kernel [`37`](37_ring0_callbacks_minifilter.md) · [`38`](38_fmix_dispatch_and_pbrules.md) · [`45`](45_vmprotect_ioctl_recovery_notes.md) · user [`39`](39_agent_workers_reversal.md) · [`44`](44_service_static_reversal.md) · [`42`](42_ioctl_to_agent_correlation.md) · [`40`](40_launcher_preflight_reversal.md) · game [`43`](43_eos_anticheat_client_bridge.md) · backlog [`41`](41_reversal_research_backlog.md) |
| **Injection / manual map signals** | [`46_injection_detection_reversal_map.md`](46_injection_detection_reversal_map.md) |
| **`pbrules` parser / CDN rules** | [`47_pbrules_binary_layout.md`](47_pbrules_binary_layout.md) |
| **`ErrRpt_*` registry (DFIR)** | [`48_errrpt_registry_reference.md`](48_errrpt_registry_reference.md) |
| **Driver load × external / internal** | [`62`](62_driver_loading_for_external_internal_stacks.md) · [`61`](61_driver_loading_techniques.md) · [`60`](60_driver_load_traces_and_forensics.md) |
| **Understand the whole system once** | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) → [`30_detection_and_traces_index.md`](30_detection_and_traces_index.md) |
| **Map a cheat feature to EAC signal** | [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) |
| **Internal cheat (full guide)** | [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md) |
| **External cheat (full guide)** | [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md) |
| **Reverse the driver** | [`01_driver_load_and_init.md`](01_driver_load_and_init.md) → [`03_ioctl_surface.md`](03_ioctl_surface.md) → [`06_ioctl_handlers_full_walk.md`](06_ioctl_handlers_full_walk.md) → [`14_kernel_refs_matrix.md`](14_kernel_refs_matrix.md) |
| **External cheat** | [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md) |
| **Internal cheat / memory aim** | [`49_internal_aim_methods_catalog.md`](49_internal_aim_methods_catalog.md) (methods) → [`28_memory_aim_detection.md`](28_memory_aim_detection.md) (EAC) · [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md) |
| **Overlay / ESP HWND vs capture** | [`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md) |
| **Every local file/registry trace** | [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) |
| **Reports, kicks, bans, HWID, waves** | [`36_reports_bans_and_enforcement.md`](36_reports_bans_and_enforcement.md) · [`07_ban_taxonomy.md`](07_ban_taxonomy.md) |
| **HWID ban vs cleaning logs** | [`36`](36_reports_bans_and_enforcement.md) §8 · [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) · [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) Part 7 |
| **Spoofer layer design (Fortnite)** | [`23_spoofer_layers_fortnite_eac.md`](23_spoofer_layers_fortnite_eac.md) + [`24_driver_stack_hwid_fortnite.md`](24_driver_stack_hwid_fortnite.md) |

---

## 2. Binary roster (what to put in IDA)

| Artifact | Role | First xref targets |
|----------|------|-------------------|
| `EasyAntiCheat_EOS.sys` | Kernel: Ob/minifilter, IOCTL bank, HW collection | `DriverEntry`, `0x22E0xx` dispatch, hash resolve ~fmix |
| `EasyAntiCheat_EOS.exe` | Service: pipe, TPM, telemetry, `ErrRpt_*` | `tbs.dll` / `ncrypt.dll`, AES-GCM framing |
| `EasyAntiCheat_EOS.dll` | In-game agent: 7 workers, `REPORT_*` | Worker loops, `pbrules` parser |
| Launcher / `a.dll` | Preflight 62× `launcher_error.*` | CDN fetch, Authenticode |
| `FortniteClient-Win64-Shipping.exe` | EOSSDK `EOS_AntiCheatClient_*` | SDK vtable notify hooks |
| `pbrules.bin` (in `prod-fn` cache) | Live blacklist | Section types `0x01`–`0x80` |

Paths on a typical install: [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) §2–3.

---

## 3. Runtime data flow (one paragraph)

Epic Launcher starts **user-mode** `EasyAntiCheat_EOS` and the **EAC launcher** validates the host (kernel debug, drivers, VM, file hashes). The launcher loads **kernel** `EasyAntiCheat_EOS.sys` transiently and maps the **agent** into the game process. The agent runs **workers** (scan, integrity, env, input, capture, pipe, telemetry) and sends **AES-GCM** frames on **EACP** to the service. The service posts **AntiCheat.\*** telemetry and persists **`ErrRpt_*`** registry on crash/init. **Permanent bans** are backend-correlated; local kicks are often immediate (`ClientViolation`).

---

## 4. New-pin checklist (copy into `notes/`)

```text
[ ] Fortnite client EXE SHA256 + signer date
[ ] EasyAntiCheat_EOS.sys / .exe / .dll SHA256
[ ] %AppData%\Roaming\EasyAntiCheat\prod-fn\<deployment>\ blob hashes
[ ] pbrules.bin SHA256 after decrypt/decompress
[ ] Diff launcher_error.* strings vs 10_cheat_architectures Part 1.6
[ ] Re-verify IOCTL handler RVAs (03 + 06)
[ ] Re-extract rules 0x20/0x21 window lists for overlay research
[ ] Record env_worker anchors from 08 / 23
[ ] Driver load audit: tools/Audit-DriverLoadTraces.ps1 + doc 60
```

Tooling workflow: [`17_re_tooling_and_workflow.md`](17_re_tooling_and_workflow.md).

---

## 5. Corpus map (all docs)

**Full roster & reading plans (50+ pages):** [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) · **Terms:** [`50_master_glossary_and_taxonomy.md`](50_master_glossary_and_taxonomy.md)

File list: [`README.md`](README.md) in this folder.

**Hubs:** [`30_detection_and_traces_index.md`](30_detection_and_traces_index.md) · [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md)

**Guides:** [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md) · [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md) · [`../ARCHITECTURE.md`](../ARCHITECTURE.md) (overview)

---

## 6. Testing ladder (do not skip)

From [`../ARCHITECTURE.md`](../ARCHITECTURE.md) §5 — condensed:

1. Static PE analysis only  
2. User-mode observation (no game)  
3. Kernel VM with disposable snapshot  
4. Broker/read path without Fortnite  
5. Offline / private island with full EAC  
6. Public playlists only after documented rows in `notes/`

Live Fortnite + cheat development is **high risk** of account/HWID enforcement; the corpus describes **surfaces**, not survival guarantees.

---

*Entry doc — always pair with [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) for byte-level depth.*