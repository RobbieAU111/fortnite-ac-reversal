# EAC-EOS reversal master playbook (Fortnite pin)

**Purpose:** End-to-end **reverse-engineering program** for the Fortnite EAC-EOS stack — what to open first, what to prove at each layer, and which corpus docs hold byte-level detail. Assumes a **pinned** `EasyAntiCheat_EOS.sys` (~46 MiB), service, agent, and launcher from the same CDN deployment.

**No Fortnite on host?** Acquire binaries per §2, then follow static paths; dynamic §8 needs a VM + game install.

**Navigation:** [`00_START_HERE.md`](00_START_HERE.md) · digest [`13`](13_fortnite_eac_detections_digest.md) · IOCTL [`03`](03_ioctl_surface.md) · full walk [`06`](06_ioctl_handlers_full_walk.md)

---

## 1. Reverse-engineering targets (priority order)

| Prio | Binary | Size class | Why first |
|------|--------|------------|-----------|
| P0 | `EasyAntiCheat_EOS.sys` | ~46 MiB | IOCTL bank, callbacks, integrity, HW collectors `[byte]` |
| P1 | `EasyAntiCheat_EOS.exe` | Service | EACP pipe, AES-GCM, TPM (`tbs`/`ncrypt`), telemetry assembly `[byte]` |
| P1 | `EasyAntiCheat_EOS.dll` | Agent (`b.dll`) | Seven workers, `REPORT_*`, `pbrules` consumer `[byte]` |
| P2 | Launcher / packed `a.dll` | Wrapper | 62× `launcher_error.*`, CDN module fetch, cert pins |
| P2 | `pbrules.bin` | Rules blob | Blacklists `0x01`–`0x80` — changes without game patch |
| P3 | `FortniteClient-Win64-Shipping.exe` | Game | `EOS_AntiCheatClient_*` integration only |

**Do not** start with game IL2CPP if the goal is EAC — that is cheat-schema work ([`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md)).

---

## 2. Acquiring & pinning artifacts

### 2.1 From an installed Fortnite PC

| Artifact | Typical path |
|----------|----------------|
| Driver (transient copy) | `%SystemRoot%\System32\drivers\EasyAntiCheat_EOS.sys` **while game ran**; also via service extract |
| System install cache | `C:\Program Files (x86)\EasyAntiCheat_EOS\` |
| CDN module + rules | `%AppData%\Roaming\EasyAntiCheat\prod-fn\<deployment-id>\` |
| Per-user EOS cache | `%LOCALAPPDATA%\EasyAntiCheat_EOS\` |
| In-game Settings | `...\FortniteGame\Binaries\Win64\EasyAntiCheat\Settings.json` |

Full path catalog: [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md).

### 2.2 Pin record (mandatory metadata)

For **each** file in the vault:

```text
filename:
sha256:
size:
signer + date (signtool / Explorer):
deployment-id (if under prod-fn):
notes stamp:
```

Store under `notes/pins/<YYYY-MM-DD>/` — **never** commit multi‑MB PEs to git.

### 2.3 Read-only inventory script

See [`29`](29_fortnite_epic_eac_trace_catalog.md) §25 PowerShell audit (paths + optional SHA256 for `Settings.json`).

---

## 3. System graph (data plane)

```
FortniteClient-Win64-Shipping.exe
    │ EOS_AntiCheatClient_* (attestation, notify kicks)
    ▼
EasyAntiCheat_EOS.dll  ──7 workers──► REPORT_* ──►
    │                                      │
    │                              EasyAntiCheat_EOS.exe
    │                                   │ AES-GCM EACP pipe
    │                                   │ Global\EasyAntiCheat_EOSBin
    │                                   │ TPM quote / ErrRpt_* registry
    │                                   ▼
    │                              Epic HTTPS (AntiCheat.* telemetry)
    │
    ▼ IOCTL (authorized EPROCESS only)
EasyAntiCheat_EOS.sys
    │ Ob / Ps / Cm callbacks, minifilter, integrity hash, PCIe/DMA probes
    ▼
Launcher (preflight) ──blocks──► game start if kernel/driver/VM fail
```

**Trust boundary:** client **reports**; Epic **bans** (often deferred) `[ext]` · [`07_ban_taxonomy.md`](07_ban_taxonomy.md).

---

## 4. Driver (`EasyAntiCheat_EOS.sys`) — static RE program

Detail: [`01_driver_load_and_init.md`](01_driver_load_and_init.md) · [`04_kernel_module_integrity.md`](04_kernel_module_integrity.md)  
User-mode IPC/telemetry: [`35_service_agent_ipc_and_telemetry.md`](35_service_agent_ipc_and_telemetry.md)

### 4.1 `DriverEntry` checklist

| Step | Prove in IDA | Corpus claim |
|------|----------------|---------------|
| Import surface | Only `FltRegisterFilter` in IAT | All other APIs via hash dispatch `[byte]` |
| Hash dispatch | Search immediate `0xFF51AFD7ED558CCD` / fmix pattern | **~1,176 sites** `[byte]` |
| Device | Strings `\Device\EasyAntiCheat_EOS` | Symlink `\\.\EasyAntiCheat_EOS` |
| Dispatch | `IRP_MJ_CREATE` (stateless), `CLOSE`, `DEVICE_CONTROL` | Per-`EPROCESS` auth at IOCTL prologue `[byte]` |
| Minifilter | `FltRegisterFilter` xref | File info classes `{10,11,65,72}` `[byte]` |
| Callbacks | Xrefs to `ObRegisterCallbacks`, `PsSetLoadImageNotifyRoutine`, `PsSetCreateProcessNotifyRoutineEx`, `CmRegisterCallbackEx` | Order per init doc |
| Worker threads | `PsCreateSystemThread` near PASSIVE_LEVEL loop | Scan worker + TSC calibration `[inf]` |

### 4.2 IOCTL bank (15 codes, `METHOD_NEITHER`)

**All** use `DeviceType=0x22`, `Access=3`, `Method=3` → `0x22E0xx` `[byte]` [`06`](06_ioctl_handlers_full_walk.md).

| IOCTL | Inferred role | Confidence |
|-------|----------------|------------|
| `0x22E04B` | Session / auth path | Medium (VM-wrapped) |
| `0x22E00F` | Memory read triad shape | Low name, medium shape |
| `0x22E01F` | VAD / region query | Medium |
| `0x22E023` | Driver list (`PsLoadedModuleList` class) | Medium |
| `0x22E053` | Callback dump | Medium |
| `0x22E047` | **PE section resolver** (8-byte section name) | **High parser** `[byte]` |
| `0x22E043` | HWID / small inline handler | Low |
| `0x22E063`/`0x22E067` | Signature scan setup/body | Medium |
| `0x22E06B` | Module iteration stride `0x128` | Medium |

**Critical RE finding:** IOCTL **discriminator is VMProtect 3.x** — handler “RVAs” are VM re-entry labels; **zero** plaintext `IoControlCode` dwords in `.text` `[byte]` [`06`](06_ioctl_handlers_full_walk.md) §“Why dispatch is VM-encoded”.

**RE tactic:** emulate or trace from service `DeviceIoControl` in WinDbg rather than only static switch recovery.

### 4.3 `0x22E047` PE section walker (anchor function)

- Containing function `0x1400CC694`; parser at `0x1400CC729` `[byte]`.
- Walks `IMAGE_SECTION_HEADER` stride `0x28`, 8-byte name match, writes VA + VirtualSize.
- Controlled emulator passes **11/11** synthetic images (per corpus `IOCTL_22E047_WALKER` reference in [`04`](04_kernel_module_integrity.md)).
- **Open work:** who calls the resolver at `0x140315038` and which consumer IOCTL triggers it on live game memory.

### 4.4 Integrity & modules

- `PsSetLoadImageNotifyRoutine` → `kmod_entry` cache: authenticode hash, `.text` baseline, signer fingerprint [`04`](04_kernel_module_integrity.md).
- Rescan compares live `.text` to baseline → report blob with mismatch sample.
- Feeds BYOVD / deleted-driver launcher strings [`10`](10_cheat_architectures.md).

### 4.5 Physical / DMA surface

[`02_physical_memory_paths.md`](02_physical_memory_paths.md) — PCIe ECAM, bus mastering, big-pool RWX, vulnerable-driver list correlation.

---

## 5. Service (`EasyAntiCheat_EOS.exe`) — static RE program

[`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) (TPM section) · digest §2.2

| Target | How to find | Output |
|--------|-------------|--------|
| Pipe server | Strings `EACP` / pipe name | Framing layout |
| Crypto | Imports `bcrypt`/`ncrypt`, AES-GCM constants | Session key derivation |
| Shared section | `Global\EasyAntiCheat_EOSBin` | Map size ~64 KiB; magic XOR `0x9B9BDCD5` at offset `0x1C` per init doc `[byte]` |
| TPM | `tbs.dll`, `ncrypt.dll` — **only in svc** `[byte]` | EvictControl `0x120`, `EacQuoteKey` registry |
| Telemetry | `entId`, `SessionId`, `BuildId` strings | DataRouter field names |
| Registry writes | Xrefs to `RegSetValue` under `EasyAntiCheat_EOS` | `ErrRpt_*` keys |

**Dynamic:** break on `WriteFile` to pipe handle from agent PID; log plaintext before encrypt if hooks allowed in lab.

---

## 6. Agent (`EasyAntiCheat_EOS.dll`) — static RE program

Digest §2.4 · [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md)

### 6.1 Seven workers — locate by periodic patterns

| Worker | Period hint | Hunt for |
|--------|-------------|----------|
| `scan_worker` | ~2s, `tick&7` | `EnumWindows`, module enum, process snapshot imports |
| `integrity_worker` | ~2s jitter | `.text` hash, CRC, memcpy over PE headers |
| `env_worker` | ~30s | WMI, registry `MachineGuid`, SMBIOS, disk IOCTLs |
| `input_worker` | tight loop | Raw input / GetCursorPos / stats buffers |
| `capture_worker` | gated | DXGI / WinRT capture APIs |
| `pipe_worker` | blocking | Pipe read/write framing |
| `telemetry_worker` | batch | Zstd `0x28B52FFD`, encrypt burst |

### 6.2 `REPORT_*` opcode enum (agent → service)

Carve from strings / switch on pin:

`HEARTBEAT` · `REPORT_FLAG` · `REPORT_MODULE_LIST` · `REPORT_VAD` · `REPORT_DRIVERS` · `REPORT_CALLBACKS` · `REPORT_SCREENSHOT` · `REPORT_INPUT_STATS` · `REPORT_ENV_DRIFT` · `PIPE_LOG` · `BAIL`

Service → agent:

`RULES_UPDATE` · `REQUEST_SCAN` · `REQUEST_SCREENSHOT` · `KICK` · `HARD_KILL` · `REMOTE_MODULE_LOAD`

**RE goal:** map each `REPORT_FLAG` high-byte family (`0x10`–`0x1D`) to handler function on **your** DLL hash.

### 6.3 `pbrules.bin`

- Decrypt: AES-GCM + RSA envelope, Zstd payload `[byte]` digest §2.5.
- Extract section types `0x01`–`0x80` — diff vs previous deployment.
- Agent refresh without game patch = **rules CDN push** anti-feedback loop.

---

## 7. Launcher / preflight — static RE program

[`10_cheat_architectures.md`](10_cheat_architectures.md) Part 1.6 · [`29`](29_fortnite_epic_eac_trace_catalog.md) §9

1. Dump all `launcher_error.*` / `game_error.*` strings → table keyed by error id.
2. Find CDN URL fetch + Authenticode validation (DigiCert leaf cited in digest).
3. Cross-process scan lists (`DS4Windows`, etc.) `[byte]`.
4. Map each error to **which probe failed** (kernel hash, driver enum, VM, `.local`, DTrace).

**Output artifact:** `notes/<pin>/launcher_errors.md` with xref RVA per string (your pin only).

---

## 8. Dynamic reversal (VM lab)

[`17_re_tooling_and_workflow.md`](17_re_tooling_and_workflow.md) (expanded)

### 8.1 Setup

- Win11 22H2+ guest, **kernel debug** (net/pipe), snapshot before EAC install.
- Disable unrelated AV; note legitimate overlays (Discord/NVIDIA) in log.

### 8.2 Session script (high level)

```text
1. ba e1 EasyAntiCheat_EOS!DriverEntry   (or load break)
2. Log ObRegisterCallbacks / FltRegisterFilter return values
3. When game starts: watch EasyAntiCheat_EOS.exe OpenProcess / NtDeviceIoControlFile
4. Log IOCTL codes hitting \\.\EasyAntiCheat_EOS (user-mode breakpoint on DeviceIoControl)
5. On kick: capture agent REPORT_* batch if symbols available
6. On exit: dump ErrRpt_* registry + prod-fn folder hash
```

### 8.3 User-mode hooks (safe in lab)

- `DeviceIoControl` on EAC device handle — code + buffer sizes only (do not log secrets).
- `CreateFileW` on `\\.\pipe\...EAC...`.
- `EOS_AntiCheatClient_AddNotifyClientActionRequired` in game — correlate kick reason.

### 8.4 What **not** to do on daily driver

Kernel debug + live Fortnite account = policy + ban risk. Use throwaway Epic account.

---

## 9. Differential analysis (CDN rotation)

| Stable (usually) | Rotates per CDN |
|------------------|-----------------|
| IOCTL `0x22E0xx` **range** | Handler RVAs inside VMP regions |
| Worker **names** in strings | `pbrules` contents |
| Flag family high-bytes `0x10`–`0x1D` | Sub-opcodes / severity mapping |
| Device object name | fmix salt tables (verify) |
| EOS action reason enum `[ext]` | Launcher error **count** |

After each Fortnite/EAC update: re-hash four PEs, diff `prod-fn`, re-run string diff on launcher.

---

## 10. Open reversal questions (as of corpus pin)

Track answers in `notes/` — do not treat as solved:

| ID | Question |
|----|----------|
| O1 | Exact `SESSION_AUTH` / `0x22E04B` buffer layout on wire |
| O2 | Ob callback access masks vs handle strip strength |
| O3 | Full `REPORT_FLAG` low-byte taxonomy per family |
| O4 | `capture_worker` trigger function (backend vs local heuristic) |
| O5 | HWID composite hash weights on server `[inf]` |
| O6 | Whether `input_worker` reads only stats or also injected-flag hooks |
| O7 | Consumer of `0x22E047` on live Fortnite process sections |

---

## 11. Map corpus docs to RE phase

| Phase | Docs |
|-------|------|
| Driver init | `01`, `04`, `05` |
| IOCTL | `03`, `06`, `14` |
| Physical/DMA | `02` |
| User agent | `13` §2.4, `26`–`28`, `31` |
| HWID | `08`, `23`, `24` |
| Traces / DFIR | `29`, `09` |
| Cheat context | `32`, `33`, `10` |
| Tooling | `17`, this doc |

---

## 12. Deliverables checklist (research “done” for one pin)

```text
[ ] Pin manifest SHA256 (sys, exe, dll, launcher, pbrules)
[ ] IOCTL table RVAs confirmed or marked drifted vs 06
[ ] Worker thread start RVAs in agent DLL
[ ] REPORT_* send sites xref’d (>=1 per opcode)
[ ] Launcher error table with RVAs
[ ] pbrules section counts per type
[ ] One dynamic log: IOCTL sequence during match load
[ ] notes/ row published with tags [byte]/[observed]
```

---

*Playbook is structural — VMProtect layout and CDN blobs change; treat RVAs in `06` as hypotheses until re-proven on your vault copy.*