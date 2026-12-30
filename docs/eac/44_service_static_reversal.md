# `EasyAntiCheat_EOS.exe` — service static reversal

**Role:** SCP user-mode **service** — named pipe server, **64 KiB** shared section, **AES-GCM** framing, **TPM** quotes, **WinHTTP** telemetry, **`ErrRpt_*`** registry writer. Does **not** run inside the game process.

**Companion:** [`35_service_agent_ipc_and_telemetry.md`](35_service_agent_ipc_and_telemetry.md) · IOCTL mediation [`42`](42_ioctl_to_agent_correlation.md) · TPM/HWID [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md)

---

## 1. Service placement

```text
SCM: EasyAntiCheat_EOS (Win32 OWN_PROCESS)
  Image:  Program Files (x86)\EasyAntiCheat_EOS\EasyAntiCheat_EOS.exe
  Start:  Launcher / Epic (Everyone SERVICE_START ACE) [observed] see [09](09_cleaner_ban_traces.md)
  Work:
    CreateNamedPipe / ConnectNamedPipe  (EACP)
    OpenFileMapping Global\EasyAntiCheat_EOSBin
    CreateFile → \\.\EasyAntiCheat_EOS  (driver)
    NCrypt / Tbsip_*  (TPM)
    WinHttpSendRequest  (telemetry)
    RegSetValueEx  (ErrRpt_*)
```

Kernel driver is **not** started as a permanent `Services\*.sys` key on current layout — transient `NtLoadDriver` at session [`09`](09_cleaner_ban_traces.md).

---

## 2. Import clusters (IDA first pass)

| DLL | Functions to xref |
|-----|-------------------|
| `bcrypt.dll` / `ncrypt.dll` | AES-GCM, RSA verify, key open |
| `tbs.dll` | TPM command submission |
| `advapi32` | Service loop, registry, SCM |
| `kernel32` | Pipes, mapping, threads |
| `winhttp.dll` | `api.epicgames.dev`, `datarouter.ol.epicgames.com` |
| `crypt32` | Cert chain for module / attestation helpers |

**Unique to service vs agent:** concentrated **TPM** path — agent delegates attestation quotes to service [`35`](35_service_agent_ipc_and_telemetry.md) §6.

---

## 3. String harvest targets

Run [`../../tools/Export-UnicodeStrings.ps1`](../../tools/Export-UnicodeStrings.ps1) and bucket:

| Bucket | Examples |
|--------|----------|
| Pipe / IPC | `EACP`, `Global\EasyAntiCheat_EOSBin` |
| Telemetry | `entId`, `SessionId`, `BuildId`, `AntiCheat.` event names (~24) `[byte]` digest §2.2 |
| Registry | `ErrRpt_`, `EasyAntiCheat_EOS`, `Attestation` |
| HTTP | `epicgames`, `datarouter`, `EOSSDK.AntiCheatExt.Service` |
| TPM | `EacQuoteKey`, `PlatformQuoteKeys`, `0x1eac92f3` attestation magic `[byte]` [`08`](08_hwid_fingerprinting.md) |
| Crypto errors | GCM tag failures, session reset |

---

## 4. Pipe server RE sequence

| Step | Goal |
|------|------|
| 1 | Find `CreateNamedPipe` → store handle in global |
| 2 | Accept loop — on connect, spawn reader thread or overlapped I/O |
| 3 | First frames — **session key** / nonce exchange (layout pin-specific) |
| 4 | Post-decrypt switch on **opcode** — map to handlers listed in [`35`](35_service_agent_ipc_and_telemetry.md) §3–4 |
| 5 | On `REPORT_FLAG` — enqueue telemetry + possibly `KICK` reply frame |

**Lab hook point:** break after decrypt, before switch — avoids fighting GCM in kernel.

---

## 5. Driver IOCTL gateway

Only **this process** should reach `DeviceIoControl` on `\Device\EasyAntiCheat_EOS` [`03`](03_ioctl_surface.md).

| RE task | Method |
|---------|--------|
| Find `CreateFileW` device path | String xref |
| Log IOCTL codes | Break `NtDeviceIoControlFile` filter by service PID |
| Map code → buffer layout | Correlate with [`06`](06_ioctl_handlers_full_walk.md) per handler |

Session auth **`0x22E04B`** belongs in backlog **R01** — prove buffer sizes on your pin [`41`](41_reversal_research_backlog.md).

---

## 6. Shared section `Global\EasyAntiCheat_EOSBin`

| Item | Detail |
|------|--------|
| Size | ~64 KiB `[byte]` digest |
| Magic | XOR check at `0x1C` with `0x9B9BDCD5` when staging driver image [`01`](01_driver_load_and_init.md) |
| Writers | Service + agent map same name — find **who** fills which offsets |

**Experiment:** hardware-break `MapViewOfFile` in service on game start; diff buffer at lobby vs match [`42`](42_ioctl_to_agent_correlation.md) §4.

---

## 7. Telemetry assembler

Digest §2.2: ~**24** `AntiCheat.*` event names embedded `[byte]`.

| RE step | Output |
|---------|--------|
| Xref each event name | Builder function → field list |
| Follow to WinHTTP | URL template + query (`AppID`, `AppVersion`) |
| Correlate with `REPORT_*` | Which reports flush immediately vs batch (`telemetry_worker`) |

Observed player kick telemetry example (no ban scope): `Core.PlayerKicked` / `KickReason=PartyKickPlayerCheating` [`07`](07_ban_taxonomy.md) `[observed]`.

---

## 8. TPM / attestation path (backlog R10)

| Stage | RE hint |
|-------|---------|
| Key provisioning | Registry `Attestation\QuoteKeyStatus` = 2 `[byte]` [`48`](48_errrpt_registry_reference.md) |
| NCrypt open | `EacQuoteKey` under TPM PlatformQuoteKeys |
| Quote embed | Search struct magic `0x1eac92f3` |
| Failure codes | `QuoteKeyStatusCode` |

**Do not** publish quote blobs or AIK material — rotate if leaked.

---

## 9. `ErrRpt_*` writers

All keys under `HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS\` — authoritative field list [`48_errrpt_registry_reference.md`](48_errrpt_registry_reference.md).

**RE:** xref string `ErrRpt_` → each `RegSetValueEx` — classify **init**, **crash**, **unload** paths.

---

## 10. Failure modes (service crash)

| Symptom | Check |
|---------|-------|
| Game starts then immediate AC fail | Service not running / pipe connect fail |
| Heartbeat timeout | Service hung on IOCTL or crypto |
| Attestation errors | TPM cleared / `QuoteKeyStatus` not 2 |

Logs: `C:\Windows\SysWOW64\config\systemprofile\AppData\Roaming\EasyAntiCheat\service.log` [`29`](29_fortnite_epic_eac_trace_catalog.md).

---

## 11. Deliverable (`notes/pins/`)

```text
service_sha256:
pipe_name_rva:
decrypt_function_rva:
ioctl_table_rva:        (optional — dynamic log often faster)
telemetry_event_list:   (24 names + builder RVAs)
errrpt_write_sites:     (init vs crash)
tpm_quote_function_rva:
```

---

## 12. Cross-links

| Topic | Doc |
|-------|-----|
| Agent workers | [`39`](39_agent_workers_reversal.md) |
| Launcher (starts service) | [`40`](40_launcher_preflight_reversal.md) |
| Enforcement pipeline | [`36`](36_reports_bans_and_enforcement.md) |

---

*Service build can change without driver rebuild — pin EXE independently.*