# Server-side anti-cheat inference (Fortnite)

What the **authority** validates when client `REPORT_*` and telemetry reach Epic — **no access** to Epic servers; structural model for reversal completeness `[ext/inf]`.

**Client half:** [`36`](36_reports_bans_and_enforcement.md) · **Aim:** [`27`](27_aim_input_integrity_and_detection.md) §6 · [`28`](28_memory_aim_detection.md) §6.

---

## 1. Authority split

| Layer | Owns |
|-------|------|
| **Client EAC** | Collect, encrypt, occasional kick |
| **Game server** | Simulation, damage, replication |
| **Epic backend** | Account, HWID store, ban waves, rules CDN |

Client does **not** store permanent ban bit locally [`13`](13_fortnite_eac_detections_digest.md) §7.5.

---

## 2. Join keys (conceptual)

Batches attach **`entId`**, **`SessionId`**, **`BuildId`**, HWID composite hash `[byte]` field names — backend joins:

```text
session reports + input stats + module snapshots
  + prior sessions same hwid_hash
  + prior sessions same account
  + payment / launcher graph [ext]
```

---

## 3. Detection classes server can apply (inferred)

| Class | Signals | Example cheat behavior |
|-------|---------|------------------------|
| **Statistical aim** | `REPORT_INPUT_STATS` time series | inhuman tracking |
| **LOS / occlusion** | Server world state | damage through wall |
| **Timing** | Fire rate, reload, latency budget | rage |
| **Spread / recoil** | Weapon tables | no spread |
| **Replication mismatch** | Control rotation vs shots | silent aim [`28`](28_memory_aim_detection.md) |
| **Correlation only** | No single smoking gun | deferred ban [`07`](07_ban_taxonomy.md) |

---

## 4. Enforcement actions `[ext]`

| EOS reason | Player experience |
|------------|---------------------|
| `ClientViolation` (6) | Kick / disconnect now |
| `BackendViolation` (7) | Kick or login fail later |
| `TemporaryBanned` (9) | Timed lockout |
| `PermanentBanned` (10) | Permanent lockout |

HWID scope: new account, same machine banned on entry — public reports `[ext]` [`08`](08_hwid_fingerprinting.md).

---

## 5. Anti-feedback-loop (design)

| Mechanism | Effect on reversers |
|-----------|---------------------|
| Deferred bans | Lab session “clean” then ban days later |
| Rules CDN without game patch | Blacklist updates mid-season |
| Wave bans | Correlated threshold across population |

[`36`](36_reports_bans_and_enforcement.md) · digest §8.

---

## 6. What server does **not** need

| Myth | Reality |
|------|---------|
| Screenshot every frame | Batched capture + stats |
| Kernel driver on server | Client driver IOCTL stays client-side |
| Instant ban on first flag | Severity 0–1 batch |

---

## 7. Research methodology (ethical)

1. Document **client** `REPORT_FLAG` id + severity in lab.  
2. Note **delay** to account action — do not spam public lobbies.  
3. Separate **kick** (session) vs **login ban** (account) vs **HWID** (alt account).  
4. Never publish other players’ data.

---

## 8. Cross-links

| Topic | Doc |
|-------|-----|
| Telemetry events | [`53`](53_telemetry_event_dictionary.md) |
| Ban taxonomy | [`07`](07_ban_taxonomy.md) |
| Reports pipeline | [`35`](35_service_agent_ipc_and_telemetry.md) |

---

*Server models are proprietary — treat as inference for planning lab rows, not ground truth.*