# Reports, bans, and enforcement — complete map

**Purpose:** How **detections become `REPORT_*` payloads**, how **Epic adjudicates**, and **every ban-like outcome** researchers and players confuse (kick vs ban vs HWID vs launcher block). Not legal or appeal advice.

**Canonical EOS enum detail:** [`07_ban_taxonomy.md`](07_ban_taxonomy.md) · pipeline digest [`13`](13_fortnite_eac_detections_digest.md) §1–2, §8 · traces [`09`](09_cleaner_ban_traces.md) · HWID [`08`](08_hwid_fingerprinting.md)

**IPC / opcodes:** [`35_service_agent_ipc_and_telemetry.md`](35_service_agent_ipc_and_telemetry.md)

---

## 1. One sentence model

The **game client does not permanently ban you.** EAC **detects → batches reports → sometimes kicks locally**; **account / HWID / matchmaking** decisions live on **Epic’s backend**, often **days later** (wave / deferred).

```
Agent REPORT_*  →  Service (AES-GCM)  →  HTTPS AntiCheat.* / DataRouter
                                              ↓
                         Backend: join(session, account, HWID, history)
                                              ↓
                    Live kick OR deferred login/matchmaking ban OR rules CDN update
```

---

## 2. Client reporting layer

### 2.1 Agent → service opcodes `[byte]`

| Opcode | Carries |
|--------|---------|
| `HEARTBEAT` | Liveness — missing → `HeartbeatTimeout` class `[ext]` |
| `REPORT_FLAG` | Detection id + **severity** + flag family `0x10`–`0x1D` |
| `REPORT_MODULE_LIST` | Loaded modules in game process |
| `REPORT_VAD` | Virtual memory regions (inject/manual map) |
| `REPORT_DRIVERS` | Kernel driver snapshot |
| `REPORT_CALLBACKS` | Kernel notify registration dump |
| `REPORT_SCREENSHOT` | Frame capture metadata / payload class |
| `REPORT_INPUT_STATS` | Pointer / keyboard statistics |
| `REPORT_ENV_DRIFT` | SMBIOS/MAC/disk/`MachineGuid` drift vs prior sessions |
| `PIPE_LOG` | Diagnostics |
| `BAIL` | Agent failure / shutdown |

### 2.2 `REPORT_FLAG` severity `[byte]` digest §2.4

| Severity | Typical client effect | Backend effect (inferred) |
|----------|----------------------|---------------------------|
| **0** info | Telemetry only | Score += small weight |
| **1** soft | Logged; may batch | Correlation over sessions |
| **2** hard | Kick / match end soon | Strong signal; may defer |
| **3** fatal | `HARD_KILL` / terminate | Often immediate pipeline |

**Flag high-byte families** (not exhaustive subcodes):

| Byte | Topic |
|------|--------|
| `0x10` | Module / VAD / inject |
| `0x11` | Thread |
| `0x12` | Handle |
| `0x13` | Window / overlay |
| `0x14` | Hook / integrity |
| `0x15` | Driver / signature |
| `0x16` | Parent process |
| `0x17` | Debug |
| `0x18` | VM / hypervisor |
| `0x19` | Registry / BCD |
| `0x1A` | Input |
| `0x1B` | Frame capture |
| `0x1C` | Environment / HWID drift |
| `0x1D` | Remote module load |

Feature mapping: [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md).

### 2.3 Service → agent (enforcement commands)

| Command | Meaning |
|---------|---------|
| `KICK` | Remove from session (may precede backend ban) |
| `HARD_KILL` | Terminate game process |
| `RULES_UPDATE` | Push new blacklist without game patch |
| `REQUEST_SCREENSHOT` | Force capture worker |
| `REQUEST_SCAN` | Force scan pass |

---

## 3. EOS action reasons (what the SDK can express) `[ext]`

From `EOS_EAntiCheatCommonClientActionReason` — see table in [`07_ban_taxonomy.md`](07_ban_taxonomy.md).

**Player-relevant subset:**

| ID | Name | Usually means |
|----|------|----------------|
| 6 | `ClientViolation` | Failed check on **this** machine during play |
| 7 | `BackendViolation` | Server-side model / correlation |
| 8 | `TemporaryCooldown` | Short block (often matchmaking/server) |
| 9 | `TemporaryBanned` | Timed account restriction |
| 10 | `PermanentBanned` | Permanent account restriction |

**Companion action:** `RemovePlayer=1` → kick from match (not necessarily same as 9/10 on account).

**Gap:** EOS contract does **not** expose HWID-ban duration, shadow queue, or tournament ban as separate enums — those are **Epic product policy** layered on backend `[ext]`.

---

## 4. Scopes — what “banned” can mean

| Scope | Persists? | New account on same PC? | User-visible |
|-------|-----------|-------------------------|--------------|
| **Session kick** | No | Can requeue | “Removed from match” / party kick |
| **Launcher refusal** | No ban record | N/A — game won’t start | `launcher_error.*` dialog |
| **Matchmaking cooldown** | Hours–days | Same account only | Queue errors, cooldown timers |
| **Account temp ban** | Until expiry | Epic login blocked / FN blocked | Support / login message |
| **Account permanent** | Yes | New Epic account may work **until** HWID ties |
| **HWID / device ban** | Yes (server) | **New accounts blocked** on same composite | Login on alt fails after delay |
| **Tournament ban** | Yes (competitive) | Separate from casual BR `[ext]` policy | Tournament lockout |
| **Shadow / segregated MM** | Claimed `[inf]` | Opaque — no official FN doc | “Sus” lobbies, long queue (heuristic) |

**There is no local file that says `banned=true`.** Ban state is **server-side**; locally you only see caches, `ErrRpt_*`, and DFIR history [`13`](13_fortnite_eac_detections_digest.md) §7.5 · [`29`](29_fortnite_epic_eac_trace_catalog.md).

---

## 5. Timing — immediate vs deferred vs wave

| Class | When player feels it | Cheat-dev implication |
|-------|---------------------|------------------------|
| **Immediate** | Same session — kick, `ClientViolation`, fatal flag | Clear cause-effect |
| **Deferred** | **7–30 days** after flagged session common `[inf]` digest | “UD” test sessions lie |
| **Wave** | Bulk apply on schedule / correlation job | Alt testing poisoned |
| **Login-only** | Next Epic/FN launch after backend commit | No in-match warning |

**Anti-feedback-loop:** backend can hold verdicts; CDN can ship new `pbrules` **without** Fortnite patch [`13`](13_fortnite_eac_detections_digest.md) §8.

### 5.1 Inferred server scoring `[inf]` digest §1.3

`risk_score = Σ(weight × confidence × decay(age))` — weights cited 1 / 5 / 20 / 100; half-life ~14–30 days. Hard kernel/driver signature → **fast lane**. Soft flags accumulate.

---

## 6. Eight-tier ladder (conceptual) `[inf/ext mix]`

From digest §1.4 — not all tiers are distinct messages to the player:

1. Kick  
2. Soft ban / cooldown  
3. Shadow queue (claimed)  
4. Account hard (temp)  
5. Account hard (permanent)  
6. HWID composite  
7. IP / WFP / network graph `[ext]`  
8. Payment / fraud graph `[ext]`  

Research rows should record **which tier** they believe they hit — don’t equate “kick” with “clean.”

---

## 7. Epic public account policy (Fortnite) `[ext]`

Policy reboot **2025-02-27** (effective ~April 2025) per [`07`](07_ban_taxonomy.md):

| Offense | Public stated consequence |
|---------|---------------------------|
| First cheat offense | ~**1 year** matchmaking ban (not instant lifetime) |
| Second cheat offense | **Lifetime** |
| Tournament cheating | 1y matchmaking + **permanent tournament** ban; TPM 2.0 + Secure Boot for PC comp `[ext]` |

Appeals: Epic support — identity verification; **shadow states not disclosed** `[ext]`.

---

## 8. HWID bans specifically

### 8.1 What gets reported

Collectors: CPUID, TPM quote status, SMBIOS, disk/NVMe, MAC, GPU/ DXGI, `MachineGuid`, etc. [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md).

**`REPORT_ENV_DRIFT`** flags when anchors **change between sessions** (spoofer toggles, inconsistent spoof).

### 8.2 HWID ban durations (community + product) `[inf]`

Not always permanent:

| Duration | Reported in community / docs |
|----------|------------------------------|
| **24h** | Short HWID lock on same machine |
| **365d** | Timed HWID restriction |
| **Permanent** | Repeat / severe; new hardware narrative |

See [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) Part 6.

### 8.3 Cleaning vs HWID

| Action | Unbans HWID? |
|--------|----------------|
| Delete logs / `ErrRpt_*` | **No** — backend remembers composite |
| TPM clear | **Unlikely alone** — may not be weighted; breaks BitLocker |
| Spoof anchors | **Only if** composite no longer matches ban hash [`23`](23_spoofer_layers_fortnite_eac.md) |
| New PC | Yes (new composite) |

---

## 9. Not a ban (common mistakes)

| Situation | What it is |
|-----------|------------|
| `launcher_error.*` on start | **Preflight failure** — fix environment; no EOS ban reason |
| `error_already_running` | Process conflict |
| Kick once, play next day fine | Session or soft signal — **not** proof of innocence long-term |
| `PartyKickPlayerCheating` telemetry `[observed]` | Kick event — **no** ban duration in payload |
| VPN / ISP issues | Network — distinguish from `BackendViolation` |
| Parental / age controls | Epic account — not EAC |

---

## 10. Telemetry → verdict (client-visible half) `[byte]`

**Endpoints (representative):**

```
https://api.epicgames.dev/telemetry/...AppID=EOSSDK.AntiCheatExt.Service...
https://datarouter.ol.epicgames.com/...AppID=easyanticheat...
```

**Identity fields in payloads:** `entId`, `SessionId`, `BuildId`, `OSName`, `OSVer`, EOS GUIDs [`13`](13_fortnite_eac_detections_digest.md) §8.

**Backend `[ext]`:** ingest → join per session / account / HWID → threshold → `AddNotifyClientActionRequired` **or** deferred login ban → optional **CDN rules** push.

---

## 11. What players / researchers can observe

| Signal | Interpretation |
|--------|----------------|
| Immediate mid-match eject | Likely severity 2–3 flag or `KICK` |
| “Cannot login” days later | Deferred account or HWID |
| Alt account banned on same PC | **HWID-class** enforcement |
| Alt works, main banned | Account-only |
| Creative works, BR not | Mode-specific or MM restriction `[inf]` |
| Tournament locked | Policy tier separate from BR casual |

**Shadow-ban heuristics** (weak): queue time, bot-like lobby, skill compression — [`09`](09_cleaner_ban_traces.md) Part 8 · [`07`](07_ban_taxonomy.md).

---

## 12. Report → ban correlation (research method)

1. Pin session: log `SessionId`, build id, deployment id.  
2. Note **exact time** of each kick and any on-screen EAC message.  
3. If possible in lab: correlate agent **REPORT_FLAG** opcodes (RE only — don’t publish cheats).  
4. Wait **14–30d** before calling account “safe” on deferred model.  
5. Test **alt + same HWID** only on throwaway hardware policy.

Log template: [`notes/README.md`](../../notes/README.md).

---

## 13. Market vernacular (reading forums) `[09]` Part 9

| Term | Meaning |
|------|---------|
| Flagged | Backend added correlation point |
| Rolled | Caught in ban wave |
| Cooked | Pre-ban correlation phase |
| HWID lock | Device ban class |
| Spooged | HWID tripwire fired |
| Dusted | Hard account ban |
| Chain lock | Linked accounts banned |
| Burned | HWID ban + spoof no longer helps |

---

## 14. Cross-links

| Topic | Doc |
|-------|-----|
| EOS enums & policy links | [`07_ban_taxonomy.md`](07_ban_taxonomy.md) |
| Detectors → flags | [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) |
| Digest enforcement | [`13`](13_fortnite_eac_detections_digest.md) §1, §8 |
| Local traces | [`29`](29_fortnite_epic_eac_trace_catalog.md) |
| RE REPORT_* | [`34`](34_eac_reversal_master_playbook.md) · [`35`](35_service_agent_ipc_and_telemetry.md) |

---

*Epic policy and backend weights change — tag your observations `[ext]` vs `[byte]` vs `[inf]` in `notes/`.*