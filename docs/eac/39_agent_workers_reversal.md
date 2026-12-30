# In-game agent — seven workers (reversal deep dive)

**Binary:** `EasyAntiCheat_EOS.dll` (in-process agent / `b.dll` naming in corpus) · **IPC:** [`35_service_agent_ipc_and_telemetry.md`](35_service_agent_ipc_and_telemetry.md) · **Playbook:** [`34`](34_eac_reversal_master_playbook.md) · backlog **R09**

Evidence: worker **names** and opcodes are `[byte]` in digest §2.4 [`13`](13_fortnite_eac_detections_digest.md). Per-function RVAs are **pin-specific** — record yours under `notes/pins/`.

---

## 1. Architecture snapshot

```text
EOS game process
  ├─ FortniteClient-Win64-Shipping.exe
  └─ EasyAntiCheat_EOS.dll  (agent)
        ├─ scan_worker      (~2s, tick&7 rotation)
        ├─ integrity_worker (~2s + jitter)
        ├─ env_worker       (~30s)
        ├─ input_worker     (tight loop)
        ├─ capture_worker   (on demand / rules)
        ├─ pipe_worker      (blocking I/O)
        └─ telemetry_worker (batch compress + send)
              │
              ▼ named pipe + 64 KiB section → EasyAntiCheat_EOS.exe
```

**Ring 0:** agent does **not** own callbacks; it consumes **IOCTL-fed** snapshots (`REPORT_DRIVERS`, shared section at `0x1C`) and **user APIs** (`NtQueryVirtualMemory`, `EnumWindows`, DXGI, etc.). Kernel correlation: [`37`](37_ring0_callbacks_minifilter.md) · [`42`](42_ioctl_to_agent_correlation.md).

---

## 2. How to find workers in IDA (static)

### 2.1 String anchors `[byte]`

Search UTF-8 / UTF-16 for subsystem labels (exact spelling varies by pin):

`scan_worker` · `integrity_worker` · `env_worker` · `input_worker` · `capture_worker` · `pipe_worker` · `telemetry_worker`

If strings are stripped, use **report opcode** strings: `REPORT_FLAG`, `REPORT_MODULE_LIST`, `REPORT_INPUT_STATS`, `HEARTBEAT`, `BAIL`.

### 2.2 Thread entry pattern

1. Xref `CreateThread` / `NtCreateThreadEx` / `_beginthreadex`.  
2. Filter candidates whose start routine:  
   - calls `Sleep` / `WaitForSingleObject` with **2000** or **30000** ms neighbors, or  
   - loops with **no sleep** but periodic `QueryPerformanceCounter` / tight `GetMessage` skip.  
3. Rename thread proc after proving it emits a distinct `REPORT_*` opcode.

### 2.3 `tick & 7` for `scan_worker`

Digest: scan pass selects a **sub-check** by `tick & 7` (eight phases) `[byte]`.

**RE:** locate global tick incremented each wake; follow switch / jump table with **8** cases. Map each case to APIs:

| Phase hint (correlate in lab) | Typical APIs / outputs |
|-------------------------------|-------------------------|
| Modules | `CreateToolhelp32Snapshot`, `Module32*`, PE exports |
| Windows | `EnumWindows`, `GetWindowText*`, `GetClassName` |
| Processes | `NtQuerySystemInformation` class 5/57, parent PID |
| Handles / tools | Known blacklist process names from `pbrules` `0x01` |
| VAD snapshot | `REPORT_VAD` builder nearby |
| Rules | Compare against decrypted `pbrules` sections `0x20`/`0x21`/`0x03` [`38`](38_fmix_dispatch_and_pbrules.md) |

**Deliverable:** `notes/<pin>/scan_phases.md` — phase index → function RVA → flag family (`0x10`/`0x13`/`0x16`).

### 2.4 Sleep jitter (`integrity_worker`)

Look for `Sleep(2000 + (GetTickCount() % N))` or equivalent PRNG spread `[inf]`. Same thread should xref:

- `VirtualQuery` / `NtQueryVirtualMemory` on **game base**  
- Section hash (`.text`) — often CRC32 or SHA256 via BCrypt  
- Self-hash of agent `.text`

**Flags:** `0x14` hook/integrity · sometimes `0x10` if module list mismatch.

### 2.5 `input_worker`

No long sleep — loop body touches:

- `GetRawInputData` / `GetCursorPos` / `GetAsyncKeyState` class imports  
- Ring buffer or rolling statistics (variance, max delta, idle counters)  
- Batched `REPORT_INPUT_STATS` on pipe [`27`](27_aim_input_integrity_and_detection.md)

**RE goal (R03/R05):** map stat fields → server-side classes; do not assume public struct layout.

### 2.6 `capture_worker`

Gated by service `REQUEST_SCREENSHOT` [`35`](35_service_agent_ipc_and_telemetry.md) and/or local rules.

**Imports to xref:** `DXGI` (`IDXGIOutputDuplication`), `D3D11CreateDevice`, WinRT `Windows.Graphics.Capture` [`26`](26_eac_overlay_detection_surfaces.md).

**Flags:** `0x1B` · overlay overlap `0x13` when HWND attribution matches rules.

### 2.7 `pipe_worker` vs `telemetry_worker`

| Worker | Role | RE discriminator |
|--------|------|------------------|
| `pipe_worker` | Read `RULES_UPDATE`, `KICK`, `REQUEST_*`; write `REPORT_*` | Blocking `ReadFile`/`WriteFile` on pipe handle |
| `telemetry_worker` | Aggregate encrypted batches, Zstd (`0x28B52FFD`) | Calls compress then hands buffer to service-bound send path |

Often **separate threads**; both xref same crypto imports — follow **who calls Zstd**.

### 2.8 `env_worker`

~30s period · WMI (`IWbemServices`), `GetAdaptersAddresses`, disk IOCTLs, registry `MachineGuid` / SMBIOS reads.

**Output:** `REPORT_ENV_DRIFT` · flags `0x1C` · launcher overlap for HWID [`08`](08_hwid_fingerprinting.md).

---

## 3. Dynamic reversal (lab VM)

### 3.1 Thread naming

```text
!process 0 1 <pid>
~*k                         ; stacks for all threads
```

When a stack repeats every ~2s with `EnumWindows` or `bcrypt` hashes, tag thread in notes.

### 3.2 Pipe capture (sanitized)

1. Break agent on send path **before** AES-GCM (if symbols fail, break `BCryptEncrypt` with return-address filter to agent module).  
2. Log **opcode enum** + first DWORD of payload (flag id / severity).  
3. Correlate with simultaneous behavior (inject test DLL, move mouse, open overlay HWND).

### 3.3 Service-forced paths

From service RE or frida-style hook in lab only:

- Send `REQUEST_SCAN` → should narrow to `scan_worker` completion + burst of `REPORT_*`.  
- Send `REQUEST_SCREENSHOT` → `capture_worker` + `REPORT_SCREENSHOT` / `0x1B`.

---

## 4. Worker → flag family → cheat matrix (quick)

Full matrix: [`31`](31_cheat_feature_detection_matrix.md).

| Worker | Primary flag bytes | Cheat surfaces |
|--------|-------------------|----------------|
| `scan_worker` | `0x10`, `0x13`, `0x16` | Inject list, overlay HWND, parent process |
| `integrity_worker` | `0x14`, `0x10` | Hooks, patched `.text` |
| `env_worker` | `0x1C`, `0x19` | Spoofer drift, BCD tamper |
| `input_worker` | `0x1A` | Aim, macro, trigger |
| `capture_worker` | `0x1B`, `0x13` | Overlay pixels, stream proof |
| `pipe_worker` | (transport) | — |
| `telemetry_worker` | (envelope) | Server-side scoring [`36`](36_reports_bans_and_enforcement.md) |

---

## 5. `pbrules.bin` consumption (agent-side)

After `RULES_UPDATE`:

1. Agent holds decrypted rules in heap (layout pin-specific).  
2. `scan_worker` hot-path: strcmp / hash against `0x01`–`0x04`, window rules `0x20`/`0x21`, byte sig `0x50`, HID list `0x80`.  
3. Diff two deployments with same game build → isolate **CDN-only** rule changes [`38`](38_fmix_dispatch_and_pbrules.md) §5.

---

## 6. Closure checklist (R09)

```text
[ ] All seven thread entry RVAs documented on pin SHA256
[ ] scan_worker: 8-way rotation mapped
[ ] Each REPORT_* opcode → single builder function (or shared helper list)
[ ] REQUEST_SCAN / REQUEST_SCREENSHOT → observable latency budget
[ ] Flag low-byte subcodes for 0x1A and 0x14 at least one sample each [observed]
```

Move summaries into this doc + link from backlog [`41`](41_reversal_research_backlog.md); avoid duplicating full tables in `13` — cross-link.

---

## 7. Cross-links

| Topic | Doc |
|-------|-----|
| IOCTL ↔ agent timing | [`42_ioctl_to_agent_correlation.md`](42_ioctl_to_agent_correlation.md) |
| Launcher before agent loads | [`40_launcher_preflight_reversal.md`](40_launcher_preflight_reversal.md) |
| String harvest tooling | [`../../tools/README.md`](../../tools/README.md) |
| RE tooling | [`17`](17_re_tooling_and_workflow.md) |

---

*Worker RVAs and rules layout change per deployment — pin SHA256 before citing addresses.*