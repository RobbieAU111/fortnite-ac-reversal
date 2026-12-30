# Telemetry & `AntiCheat.*` event dictionary (reversal)

How **service** assembles HTTPS batches and which **field classes** appear in Fortnite EAC-EOS pins. ~**24** embedded `AntiCheat.*` event name strings `[byte]` digest §2.2.

**Pipeline:** [`35`](35_service_agent_ipc_and_telemetry.md) · enforcement [`36`](36_reports_bans_and_enforcement.md) · traces [`29`](29_fortnite_epic_eac_trace_catalog.md) §5.

---

## 1. Egress paths `[byte]`

| Endpoint class | Example pattern |
|----------------|-----------------|
| EOS SDK service | `api.epicgames.dev` … `AppID=EOSSDK.AntiCheatExt.Service` |
| Legacy DataRouter | `datarouter.ol.epicgames.com` … `AppID=easyanticheat` |

**RE:** xref `WinHttpOpen` / `WinHttpSendRequest` in service; log URL template + query keys **without** publishing live `entId`.

---

## 2. Identity & session fields (carved) `[byte]`

| Field | Role |
|-------|------|
| `entId` | Entity / account class id in batch |
| `SessionId` | AC session correlation |
| `BuildId` | Game + module build binding |
| `OSName` / `OSVer` | Host OS |
| EOS GUID tuple | Product / deployment binding |

These join **`REPORT_*`** payloads on backend `[inf]` — exact JSON schema is pin-specific.

---

## 3. Event name discovery workflow

1. `Export-UnicodeStrings.ps1` on vaulted `EasyAntiCheat_EOS.exe`.  
2. Filter prefix `AntiCheat.`.  
3. Xref each string → builder function → list **required** subfields.  
4. Break on WinHTTP send — capture **decrypted** JSON structure in lab VM only.

Store as `notes/pins/<date>/telemetry_events.txt` — counts + names public; payloads private.

---

## 4. Event categories (inferred taxonomy) `[inf]`

Until your pin lists exact names, group builders by **REPORT opcode** feeding them:

| Category | Likely sources | Research use |
|----------|----------------|--------------|
| **Session lifecycle** | `HEARTBEAT`, `BAIL`, init/shutdown | missing heartbeat → reason 5 `[ext]` |
| **Detection** | `REPORT_FLAG` each family | map flag id → event |
| **Module inventory** | `REPORT_MODULE_LIST`, `REPORT_VAD` | inject studies |
| **Kernel snapshot** | `REPORT_DRIVERS`, `REPORT_CALLBACKS` | BYOVD rows |
| **Input analytics** | `REPORT_INPUT_STATS` | aim studies [`27`](27_aim_input_integrity_and_detection.md) |
| **Environment** | `REPORT_ENV_DRIFT` | spoofer A/B |
| **Capture** | `REPORT_SCREENSHOT` | overlay |
| **Attestation** | TPM quote path | HWID bans |
| **Player action** | Game-visible kicks | `Core.PlayerKicked` `[observed]` [`07`](07_ban_taxonomy.md) |

---

## 5. Known non-EAC kick telemetry `[observed]`

`Core.PlayerKicked` with `KickReason=PartyKickPlayerCheating` — **no** EOS reason enum, ban scope, or flag id in captured row [`07`](07_ban_taxonomy.md).

**Implication:** reverse **AC events** and **game events** separately.

---

## 6. Compression & encryption

| Stage | Location |
|-------|----------|
| Agent batch | Zstd `0x28B52FFD` before pipe |
| Pipe | AES-GCM [`35`](35_service_agent_ipc_and_telemetry.md) |
| HTTP | TLS 1.2+ to Epic |

Driver telemetry is **not** on this path — kernel data lifted via IOCTL into **service** first.

---

## 7. Local network forensics

| Artifact | Retention |
|----------|-----------|
| SRUM `SRUDB.dat` | ~60d per-exe network |
| Epic launcher logs | `ProgramData\Epic\...` |
| `service.log` | systemprofile AppData |

[`29`](29_fortnite_epic_eac_trace_catalog.md) §5.

---

## 8. Backend inference (no client source) `[ext/inf]`

```text
ingest batch → join(account, session, hwid_hash, history)
            → score += severity × family weights
            → threshold → KICK command OR deferred ban OR rules CDN push
```

Wave timing 7–30d cited `[inf]` community + policy [`36`](36_reports_bans_and_enforcement.md) — not byte-proven delay constants.

---

## 9. Measurement checklist

```text
[ ] List all AntiCheat.* strings on pin SHA256
[ ] Time from REPORT_FLAG to WinHTTP send (ms)
[ ] Does KICK precede last batch?
[ ] Field diff: lobby vs match vs kick
```

---

## 10. Cross-links

| Topic | Doc |
|-------|-----|
| Server-side model | [`56_server_side_detection_inference.md`](56_server_side_detection_inference.md) |
| Service RE | [`44`](44_service_static_reversal.md) |
| IOCTL correlation | [`42`](42_ioctl_to_agent_correlation.md) |

---

*Publish event **names** from static RE; keep sample JSON in private notes only.*