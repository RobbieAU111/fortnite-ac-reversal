# IOCTL ↔ service ↔ agent correlation (reversal)

**Goal:** Build a **time-ordered model** of how kernel IOCTLs, service crypto/pipe, and agent workers produce `REPORT_*` frames and kicks. Backlog **R11**.

**Prerequisites:** vaulted `EasyAntiCheat_EOS.sys`, `EasyAntiCheat_EOS.exe`, `EasyAntiCheat_EOS.dll` with matching deployment id [`34`](34_eac_reversal_master_playbook.md) §2.

---

## 1. Three-layer model

```mermaid
sequenceDiagram
  participant G as Game + agent DLL
  participant S as EAC service
  participant K as EAC driver
  G->>S: HEARTBEAT / REPORT_* (pipe)
  S->>K: DeviceIoControl 0x22E0xx
  K-->>S: snapshots / auth / scans
  S-->>G: RULES_UPDATE / KICK / REQUEST_*
  S->>S: TPM quote + telemetry POST
```

**Key constraint:** IOCTL handles are **per service process**, not game PID [`03`](03_ioctl_surface.md). Agent never calls `DeviceIoControl` on the driver directly `[inf]` — service mediates.

---

## 2. IOCTL roles (kernel bank summary)

Full byte walk: [`06`](06_ioctl_handlers_full_walk.md).

| IOCTL | Corpus role | Likely agent/service consumer |
|-------|-------------|--------------------------------|
| `0x22E04B` | Session auth / VM handler | Service session bootstrap → pipe key |
| `0x22E047` | PE section resolver | Staging game/driver `.text` for hash [`06`](06_ioctl_handlers_full_walk.md) §deep dive |
| `0x22E01B` | Per-byte iterator / callback decrypt | Feeds `REPORT_CALLBACKS` / handle path |
| `0x22E06B` | Module list iterator | `REPORT_DRIVERS` / driver telemetry |
| `0x22E063`/`0x22E067` | Signature scan setup/body | In-driver pattern match → flag without usermode scan |
| `0x22E053` | `CALLBACK_DUMP` | Ps/Ob/Cm registration audit [`37`](37_ring0_callbacks_minifilter.md) |
| `0x22E01F` | Safe user-callback wrapper | Bridge to service-registered usermode callback |
| `0x22E043` | Ping | Heartbeat / availability |

**Open (R01/R04):** exact buffer layouts for `0x22E04B` and `0x22E047` caller chain — prove on pin.

---

## 3. Timeline capture procedure

### 3.1 Tools

| Tool | Captures |
|------|----------|
| Process Monitor | Service `DeviceIoControl` with IOCTL code column |
| ETW (optional) | Microsoft-Windows-Kernel-Process / Image |
| WinDbg (service) | Break on `nt!NtDeviceIoControlFile` filter `EasyAntiCheat` |
| WinDbg (agent) | Pipe send builder [`39`](39_agent_workers_reversal.md) §3.2 |

**Procmon filter example:**

```text
Process Name is EasyAntiCheat_EOS.exe
Operation is DeviceIoControl
```

Enable **Detail** → control code hex.

### 3.2 Phases to record

| Phase | Wall clock anchor | What to log |
|-------|-------------------|-------------|
| Launcher exit success | First game process start | Last launcher IOCTL if any |
| Service start | SCM start | First IOCTL burst |
| Agent map | `EasyAntiCheat_EOS.dll` load | First `HEARTBEAT` |
| Lobby / bus | User-visible state | IOCTL rate + REPORT opcode mix |
| Match | Transition | `REQUEST_SCAN`? screenshot arm? |
| Kick | `ClientActionRequired` | Last REPORT_FLAG id + service command |

Store as `notes/<pin>/ioctl_timeline.ndjson` — one JSON object per event; **no account ids**.

### 3.3 Correlation rules of thumb `[inf]`

1. **Burst IOCTL** after agent connects → session auth + driver snapshot (`0x22E04B`, `0x22E06B`, `0x22E053`).  
2. **Steady ~2s IOCTL** during match → may mirror integrity/module rescan (not always visible in Procmon if batched).  
3. **`REPORT_DRIVERS` on pipe** often follows `0x22E06B`-class iterator completion.  
4. **`REPORT_INPUT_STATS`** uncoupled from IOCTL rate — agent-only [`39`](39_agent_workers_reversal.md).  
5. **`KICK` pipe message** may arrive **without** fresh IOCTL if decision is server-side [`36`](36_reports_bans_and_enforcement.md).

---

## 4. Shared section (`Global\EasyAntiCheat_EOSBin`)

| Offset (corpus) | Meaning |
|-----------------|--------|
| `0x1C` | Section map magic XOR check `0x9B9BDCD5` on staging [`01`](01_driver_load_and_init.md) |
| Rest | Pin-specific — RE map view xrefs in service **and** agent |

**Experiment:** break on `MapViewOfFile` return; dump first 0x100 bytes at each lifecycle point; diff lobby vs match.

---

## 5. Failure modes (misleading traces)

| Observation | Pitfall |
|-------------|---------|
| No IOCTL when cheat triggers | Detection may be **agent-only** (`scan_worker`, `input_worker`) |
| IOCTL without immediate REPORT | Service buffers until encrypt batch / telemetry_worker |
| Duplicate IOCTL codes | VM re-entry; count **completed** IRPs, not breakpoints hit |
| Game PID in Procmon | Wrong process — filter **service** only for driver IOCTL |

---

## 6. Deliverables (close R11)

1. Histogram: IOCTL function code × game phase.  
2. Table: top 5 IOCTLs ↔ next pipe opcode (time delta ms).  
3. One annotated kick trace linking flag id → service → EOS notify.

---

## 7. Cross-links

| Topic | Doc |
|-------|-----|
| Workers | [`39_agent_workers_reversal.md`](39_agent_workers_reversal.md) |
| IPC crypto | [`35`](35_service_agent_ipc_and_telemetry.md) |
| Enforcement | [`36`](36_reports_bans_and_enforcement.md) |
| Traces on disk | [`29`](29_fortnite_epic_eac_trace_catalog.md) |

---

*IOCTL timing varies by CPU load and deployment — compare runs on the same pin only.*