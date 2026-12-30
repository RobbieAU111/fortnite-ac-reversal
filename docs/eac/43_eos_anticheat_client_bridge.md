# EOS Anti-Cheat client ↔ game bridge (reversal)

**Scope:** What **`FortniteClient-Win64-Shipping.exe`** (and EOSSDK) does **above** the in-process `EasyAntiCheat_EOS.dll` agent — authentication handshakes, notify callbacks, kick UX, and what is **not** visible in the agent alone.

**Enforcement semantics:** [`07_ban_taxonomy.md`](07_ban_taxonomy.md) · [`36_reports_bans_and_enforcement.md`](36_reports_bans_and_enforcement.md)  
**Agent workers:** [`39_agent_workers_reversal.md`](39_agent_workers_reversal.md)

Evidence: vtable offsets cited in [`07`](07_ban_taxonomy.md) are `[byte]` on a pinned shipping build; EOS enum names are `[ext]`.

---

## 1. Three-process mental model

```text
FortniteClient-Win64-Shipping.exe
  ├─ EOSSDK.dll / EOS bootstrap
  │     └─ EOS_AntiCheatClient_*  (load, session, notifies)
  ├─ EasyAntiCheat_EOS.dll        (agent — workers, REPORT_*)
  └─ Game code                    (UE — receives kick / error UI)

EasyAntiCheat_EOS.exe (service)   ← pipe / TPM / telemetry (not in game PID)
EasyAntiCheat_EOS.sys (driver)    ← IOCTL from service only
```

**Reversal rule:** breaking on game exports alone misses **pipe crypto** and **driver IOCTL** — triangulate from [`42_ioctl_to_agent_correlation.md`](42_ioctl_to_agent_correlation.md).

---

## 2. Public EOS client API surface `[ext]`

Functions researchers xref in shipping EXE (names stable across many titles):

| API class | RE use |
|-----------|--------|
| `EOS_AntiCheatClient_BeginSession` | Session id tied to Epic account / deployment |
| `EOS_AntiCheatClient_EndSession` | Teardown; correlate `ErrRpt_*` timing |
| `EOS_AntiCheatClient_ReceiveMessageFromServer` | Server → client AC payloads |
| `EOS_AntiCheatClient_SendMessageToServer` | Client → server AC payloads |
| `EOS_AntiCheatClient_AddNotifyMessageToServer` | Outbound message hook |
| `EOS_AntiCheatClient_AddNotifyClientIntegrityViolated` | Integrity path to game UI |
| `EOS_AntiCheatClient_AddNotifyPeerActionRequired` | Remote peer actions (vtable `+0x20` on pin) `[byte]` |
| `EOS_AntiCheatClient_PollStatus` | Periodic status bitfield |

**Not in agent DLL:** TPM quote assembly, WinHTTP telemetry batching — those live in **service** [`44_service_static_reversal.md`](44_service_static_reversal.md).

---

## 3. Action reasons vs player message

### 3.1 `EOS_EAntiCheatCommonClientActionReason` `[ext]`

Full table: [`07`](07_ban_taxonomy.md) §Reason codes.

| Reason | Typical reversal question |
|--------|---------------------------|
| `ClientViolation` (6) | Which `REPORT_FLAG` / `game_error` string preceded notify? |
| `BackendViolation` (7) | Was there a kick **without** fresh agent flag? (server model) |
| `HeartbeatTimeout` (5) | Pipe stalled — agent crash or service hang? |
| `AuthenticationFailed` (3) | Session crypto / `0x22E04B` class failure upstream |
| `NullClient` (4) | Agent failed to map — launcher path, not mid-match |

### 3.2 `EOS_EAntiCheatCommonClientAction` `[ext]`

`RemovePlayer=1` → remove from session (kick). **Does not encode** ban duration or HWID scope on the wire — backend policy is separate [`36`](36_reports_bans_and_enforcement.md) §3.

---

## 4. Static RE workflow (game EXE)

| Step | Action |
|------|--------|
| 1 | Import table / delay-load: locate `EOSSDK` or static-linked AC exports |
| 2 | Xref `EOS_AntiCheatClient_AddNotify*` — each registration stores **game callback** |
| 3 | From callback, follow to UE subsystem that shows disconnect / ban dialog |
| 4 | Search strings: `PartyKickPlayerCheating`, `AntiCheat`, `Violation` — map to telemetry fields `[observed]` in [`07`](07_ban_taxonomy.md) |
| 5 | Diff two Fortnite builds: only SDK bump vs AC module bump (agent hash changes more often than UE) |

### 4.1 What game sees before agent strings

Launcher may abort with `launcher_error.*` **before** any `EOS_AntiCheatClient_BeginSession` — [`40_launcher_preflight_reversal.md`](40_launcher_preflight_reversal.md).

In-game agent may set internal `corrupted_memory` / `module_forbidden` paths that **eventually** surface as SDK notify + Epic telemetry — log both layers in lab.

---

## 5. Dynamic RE (lab)

```text
bp <module>!EOS_AntiCheatClient_AddNotifyClientIntegrityViolated  ; if exported
bp <module>!EOS_AntiCheatClient_ReceiveMessageFromServer
```

On hit:

1. Log **parameter struct** (do not publish live session tokens).  
2. Note **wall time** vs last `REPORT_FLAG` in service trace [`42`](42_ioctl_to_agent_correlation.md).  
3. Capture `ErrRpt_GameState` / `ErrRpt_ServiceState` after exit [`48`](48_errrpt_registry_reference.md).

**WinDbg usermode** on game PID is a **detection surface** (`0x17` debug family) — use offline dump or isolated account.

---

## 6. Integrity violated vs peer action

| Notify | When it fires (conceptual) |
|--------|----------------------------|
| **ClientIntegrityViolated** | Local agent/service decision — maps to `ClientViolation` class |
| **PeerActionRequired** | Remote player AC signal — not your machine’s REPORT_* |

Do not attribute peer kicks to local `input_worker` without checking notify type.

---

## 7. Server-side hooks (Fortnite dedicated / relay) `[ext/inf]`

Listening server builds expose `EOS_AntiCheatServer_AddNotifyClientActionRequired` (vtable `+0x10` on pin) `[byte]`. Reversal of **server** builds is out of scope for Fortnite client corpus but explains **BackendViolation** timing.

---

## 8. Cross-links

| Topic | Doc |
|-------|-----|
| IPC opcodes | [`35`](35_service_agent_ipc_and_telemetry.md) |
| In-game error strings | [`40`](40_launcher_preflight_reversal.md) §2.3–2.4 |
| Traces | [`29`](29_fortnite_epic_eac_trace_catalog.md) §launch timeline |
| Cheat matrix | [`31`](31_cheat_feature_detection_matrix.md) |

---

*Pin the shipping EXE SHA256 when citing vtable offsets — Fortnite patches weekly.*