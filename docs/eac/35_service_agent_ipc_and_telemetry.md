# Service ↔ agent IPC, attestation, and telemetry

User-mode reversal companion to [`34_eac_reversal_master_playbook.md`](34_eac_reversal_master_playbook.md) §5–6. Workers: [`39_agent_workers_reversal.md`](39_agent_workers_reversal.md). IOCTL timing: [`42_ioctl_to_agent_correlation.md`](42_ioctl_to_agent_correlation.md). **How reports become bans:** [`36_reports_bans_and_enforcement.md`](36_reports_bans_and_enforcement.md). `[byte]` where cited from pinned corpus; re-verify strings on your DLL/EXE hash.

---

## 1. IPC surfaces

| Surface | Role | RE hints |
|---------|------|----------|
| Named pipe | EACP framed messages agent ↔ service | Search `pipe`, `EACP`; hook `CreateNamedPipe` / `ConnectNamedPipe` in service |
| `Global\EasyAntiCheat_EOSBin` | Shared mapping (~64 KiB) `[byte]` digest | `OpenFileMapping` / `MapViewOfFile` xrefs in service + agent |
| Events (×3) | Heartbeat / scan / kick signaling `[inf]` | `CreateEvent` with correlated names near pipe init |
| Registry `ErrRpt_*` | Crash/init persistence | Written from service on failure paths |

Driver delivery note: section map at offset **`0x1C`**, magic check `*(DWORD*)mapped XOR r15d == 0x9B9BDCD5` when staging `.sys` [`01_driver_load_and_init.md`](01_driver_load_and_init.md).

---

## 2. Framing (conceptual)

```
agent  ──►  plaintext REPORT struct  ──►  AES-GCM encrypt  ──►  pipe frame
service ◄──  decrypt ◄──  RULES_UPDATE / KICK / REQUEST_* 
```

**RE tasks:**

1. Find AES-GCM IV + tag layout (BCrypt imports in service).  
2. Locate **session key** establishment (likely first pipe exchange after game auth).  
3. Map **opcode id** → handler in service (switch on decrypted header).  
4. Correlate agent `SendPacket` xrefs to each `REPORT_*` string.

Do not publish session keys or live captures with account ids.

---

## 3. Agent → service opcodes `[byte]` digest §2.4

| Opcode | Typical payload class |
|--------|------------------------|
| `HEARTBEAT` | Keepalive + session counters |
| `REPORT_FLAG` | `0x10`–`0x1D` families + severity |
| `REPORT_MODULE_LIST` | PE list in game process |
| `REPORT_VAD` | Memory regions (inject detection) |
| `REPORT_DRIVERS` | Kernel module snapshot |
| `REPORT_CALLBACKS` | Registered notify routines |
| `REPORT_SCREENSHOT` | Capture metadata / thumbnail |
| `REPORT_INPUT_STATS` | Batched pointer stats |
| `REPORT_ENV_DRIFT` | SMBIOS/MAC/disk/MachineGuid delta |
| `PIPE_LOG` | Diagnostic text |
| `BAIL` | Agent shutdown / failure |

## 4. Service → agent commands

| Command | Effect |
|---------|--------|
| `RULES_UPDATE` | Push new `pbrules` slice |
| `REQUEST_SCAN` | Force scan_worker pass |
| `REQUEST_SCREENSHOT` | Arm capture_worker |
| `KICK` | Local session remove |
| `HARD_KILL` | Terminate process |
| `REMOTE_MODULE_LOAD` | Load helper into agent context `[inf]` |

---

## 5. Flag families (reporting taxonomy)

High byte of flag ids `[byte]`:

`0x10` module/VAD · `0x11` thread · `0x12` handle · `0x13` window · `0x14` hook · `0x15` driver · `0x16` parent · `0x17` debug · `0x18` VM · `0x19` registry/BCD · `0x1A` input · `0x1B` capture · `0x1C` env · `0x1D` remote module

Decoder + cheat mapping: [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) §3.

---

## 6. TPM / attestation (service-only) `[byte]`

| Item | Detail |
|------|--------|
| Imports | `tbs.dll`, `ncrypt.dll` — concentrated in **service**, not driver/agent |
| TPM CC table | `.rdata` dispatch; corpus: only **EvictControl `0x120`** manually assembled |
| Quote key | Windows `HKLM\...\Tpm\PlatformQuoteKeys\EacQuoteKey` |
| EAC status | `Attestation\QuoteKeyStatus` under `WOW6432Node\EasyAntiCheat_EOS` |
| Magic | Attestation record `0x1eac92f3` cited in [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) |

**RE flow:** service startup → NCrypt open → quote generation → embed in telemetry batch.

---

## 7. Telemetry egress

Endpoints (representative) `[byte]` digest §8:

```
https://api.epicgames.dev/telemetry/...AppID=EOSSDK.AntiCheatExt.Service...
https://datarouter.ol.epicgames.com/...AppID=easyanticheat...
```

**Field names** carved in service: `entId`, `SessionId`, `BuildId`, `OSName`, `OSVer`, EOS GUID tuple `[byte]`.

**Count:** ~24 `AntiCheat.*` event names in telemetry assembler `[byte]` digest §2.2.

**Local network evidence:** SRUM `SRUDB.dat`, Epic launcher logs — [`29`](29_fortnite_epic_eac_trace_catalog.md) §5.

---

## 8. WinDbg / x64dbg breakpoints (lab)

| Location | Goal |
|----------|------|
| Service: pipe write after encrypt | Ciphertext size pattern |
| Agent: pre-send REPORT builder | Opcode + flag id |
| Game: `EOS_AntiCheatClient_AddNotifyClientActionRequired` | Kick reason enum |
| Service: WinHTTP `WinHttpSendRequest` | Telemetry URL + batch timing |

---

## 9. `pbrules.bin` pipeline

1. CDN delivers encrypted blob into `prod-fn` cache.  
2. Service or agent decrypts (AES-GCM + RSA) → Zstd (`0x28B52FFD`).  
3. Parser walks typed sections `0x01`–`0x80`.  
4. `RULES_UPDATE` hot-patches agent in memory.

**Diff two deployment folders** to see overlay/input/driver rule changes without recompiling agent.

---

## 10. Open IPC questions

See [`34`](34_eac_reversal_master_playbook.md) §10 — especially **O1** (session auth buffer), **O3** (flag low bytes), **O4** (screenshot trigger).

---

*IPC layout rotates — carve opcodes from your pinned agent/service pair.*