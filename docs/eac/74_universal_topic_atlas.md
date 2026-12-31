# Universal topic atlas — deep index

**Every major research lane** in the Fortnite EAC-EOS corpus: what we document, which files are canonical, open backlog, and tools. Use when [`63`](63_help_hub_everything.md) §1 is not enough depth.

**Roster:** [`58_expanded_corpus_index.md`](58_expanded_corpus_index.md) · **Binaries:** [`73_eac_binary_surface_encyclopedia.md`](73_eac_binary_surface_encyclopedia.md)

---

## 1. Stack mental model

| Layer | When it runs | Primary doc |
|-------|--------------|-------------|
| Launcher | Before game window | [`40`](40_launcher_preflight_reversal.md), [`54`](54_launcher_game_error_compendium.md) |
| Service | Background + IOCTL client | [`35`](35_service_agent_ipc_and_telemetry.md), [`44`](44_service_static_reversal.md) |
| Driver | Match session kernel | [`01`](01_driver_load_and_init.md), [`37`](37_ring0_callbacks_minifilter.md) |
| Agent | Inside shipping PID | [`39`](39_agent_workers_reversal.md), [`57`](57_flag_family_workbook.md) |
| Game/EOS | Attest + gameplay | [`43`](43_eos_anticheat_client_bridge.md) |
| Server | Bans + ML | [`36`](36_reports_bans_and_enforcement.md), [`56`](56_server_side_detection_inference.md) |
| Rules CDN | Parallel to client | [`47`](47_pbrules_binary_layout.md), [`38`](38_fmix_dispatch_and_pbrules.md) |

Digest one-pager: [`13`](13_fortnite_eac_detections_digest.md).

---

## 2. Kernel & driver core

**Goals:** understand load, IOCTL, callbacks, integrity.

| Subtopic | Docs | Backlog | Tools |
|----------|------|---------|-------|
| SCM / transient `.sys` | `01`, `59`, `61` | — | Audit script |
| fmix resolve | `38`, `06` | R06 | Count-FmixSites |
| VMProtect IOCTL | `45`, `06` | — | Procmon |
| Minifilter IRPs | `37`, digest | R12 | fltmc |
| Ob callbacks / handles | `37`, digest | R02 | — |
| Module / driver list | `04`, `10` P1 | — | — |
| SESSION_AUTH | `03`, `06` | R01 | WinDbg |
| PE parser IOCTL | `06` | R04 | — |
| BYOVD / forbidden drivers | `10`, `61` | — | driverquery |
| Cheat driver coexistence | `62`, `61` | — | stack_id |

**Historical kernel bypass surface (context only):** [`05`](05_historical_bypass_surface_kernel.md).

---

## 3. Service, pipe, cryptography, TPM

| Subtopic | Docs | Backlog |
|----------|------|---------|
| Pipe framing AES-GCM | `35` | R01 |
| RSA session / catalogue | `35`, `44` | — |
| TPM quote path | `44`, `52` | R10 |
| Telemetry assembly | `53`, `35` | R24 |
| HTTP endpoints | `29` §5, `53` | — |
| ErrRpt on crash | `48` | — |

---

## 4. Agent, flags, workers

| Subtopic | Docs | Backlog |
|----------|------|---------|
| Seven workers | `39`, digest §2.4 | R09 |
| Flag workbook | `57` | R03 |
| game_error strings | `54` | R18 |
| IOCTL correlation | `42` | R11 |
| Screenshot / capture | `26`, digest | R05 |
| User-mode hooks (System32) | `55` | — |

---

## 5. Launcher & environment probes

| Subtopic | Docs | Backlog |
|----------|------|---------|
| All error keys | `54` | R08 |
| Anti-debug catalog | `51` | — |
| VM/HV | `51`, `71`, `72` | R15–R21 |
| Secure core / VBS | `54`, `01` init | — |
| Process/tool deny | `10` §1.5 | R23 |
| Pre-flight RE workflow | `40` | R17 |

---

## 6. Cheat architecture (research, not delivery)

| Tier | Docs | Matrix row |
|------|------|------------|
| External read/overlay/input | `33`, `25`, `21` | `31` X* |
| Internal inject/aim | `32`, `49`, `28` | `31` I* |
| Kernel cheat driver | `10`, `61`, `18` | E* / driver |
| HV / VMX | `69`–`72`, `20` | E4 |
| DMA / physical | `02`, `25` | X3 |
| Spoofer / HWID | `23`, `24`, `08` | S / H1 |
| Injection map | `46`, `19` | — |
| Manual map | `19`, `10` | — |
| Overlay / ESP | `26` | overlay |
| Aim all paths | `27`, `21`, `28`, `49` | `0x1A` |

**Testing ladder:** [`75_observation_ladder_and_session_playbook.md`](75_observation_ladder_and_session_playbook.md) · [`ARCHITECTURE.md`](../ARCHITECTURE.md) §5.

---

## 7. HWID, attestation, spoof

| Subtopic | Docs |
|----------|------|
| Fingerprint layers | `08`, `52` |
| Spoofer vs EAC | `23`, `24` |
| env_worker drift | digest, `57` `0x1C` |
| TPM in ban hash | `22` conflicts, `36` |
| Cleaner limits | `09` — **does not unban** |

---

## 8. Bans, kicks, enforcement

| Subtopic | Docs |
|----------|------|
| No local ban file | `36` §8, `13` §7.5 |
| Launcher block ≠ ban | `36` §9 |
| EOS reason enums | `07` `[ext]` |
| Deferred / wave | `36`, digest |
| Server inference | `56` |
| Party kick strings | `07`, digest |

---

## 9. Traces, DFIR, forensics

| Subtopic | Docs | Tools |
|----------|------|-------|
| Full path catalog | `29` | — |
| Driver load audit | `60`, `59` | Audit-DriverLoadTraces |
| ErrRpt keys | `48` | — |
| Prefetch / Amcache / EVTX | `29`, `09` | — |
| Installer traces | `29` §10 | — |
| Cleaner scope | `09` | — |

---

## 10. IOCTL ↔ agent ↔ telemetry (correlation)

**Single narrative doc:** [`42`](42_ioctl_to_agent_correlation.md).

Checklist:

1. Procmon driver IOCTL timestamps  
2. Agent `REPORT_*` timing  
3. Flag / kick  
4. Telemetry POST batch (`53` names)  
5. Log in `notes/` with TestId

---

## 11. Game ↔ Epic Online Services

| Subtopic | Doc |
|----------|-----|
| Anti-cheat client API | `43` |
| null client / emulator | digest §9 |
| Deployment id `prod-fn` | manifest |

---

## 12. Reversal program management

| Subtopic | Doc |
|----------|-----|
| Master playbook | `34` |
| Backlog P0–P2 + HV | `41` |
| Tooling | `17` |
| Source conflicts | `22` |
| Evidence tags | `68` |
| Glossary | `50` |

---

## 13. Hypervisor & VM (full subtree)

| Depth | Doc |
|-------|-----|
| Master | `71` |
| EAC RE | `72` |
| Tutorial | `69` |
| Ring 0 bridge | `70` |
| Code snippets | `20` |

---

## 14. Help, navigation, meta

| Doc | Role |
|-----|------|
| `63` | Routing hub |
| `64` | FAQ / pitfalls |
| `65` | Decision trees |
| `66` | Lab VM |
| `67` | Mermaid deps |
| `58` | Read-all index |
| `74` | **This atlas** |
| `73` | Binary encyclopedia |
| `75` | Ladder + session |

---

## 15. Topic → minimum doc set (exam-style)

| If you only read 4 docs… | Set |
|--------------------------|-----|
| New to EAC | `00`, `13`, `63`, `50` |
| Driver RE | `34`, `01`, `06`, `37` |
| External cheat detection | `33`, `31`, `62`, `25` |
| Internal cheat detection | `32`, `31`, `46`, `28` |
| Bans | `36`, `07`, `13`, `56` |
| DFIR | `29`, `60`, `48`, `09` |
| HV/VM | `71`, `72`, `69`, `51` |
| Full corpus | `58` week plan |

---

## 16. Corpus gaps (honest)

| Gap | Mitigation |
|-----|------------|
| No vaulted PEs in git | `notes/pins/` on your disk |
| RVA drift | Re-prove per SHA256 |
| Server ML weights | `[inf]` only in `56` |
| Live offsets | Not in repo |
| Legal/policy | `[ext]` — technical map only |

---

*When you add a new specialized doc `NN`, update this atlas § that owns the topic + [`58`](58_expanded_corpus_index.md) §2 + [`63`](63_help_hub_everything.md) §1.*