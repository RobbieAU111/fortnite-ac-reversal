# `ErrRpt_*` registry reference (DFIR + reversal)

**Hive:** `HKLM\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS\`

**Not** under `Services\EasyAntiCheat_EOS\` — common cleaner mistake [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md).

**Writer:** `EasyAntiCheat_EOS.exe` service — xref map [`44_service_static_reversal.md`](44_service_static_reversal.md) §9.

---

## 1. Why these keys matter

| Audience | Use |
|----------|-----|
| **DFIR** | Proof EAC/Fortnite ran; last driver map; crash timing |
| **RE** | Confirm init/teardown paths; sandbox/deployment ids |
| **HWID research** | Cross-boot anchors — **not** ban flags [`36`](36_reports_bans_and_enforcement.md) §8 |

**There is no `ErrRpt_Banned` value** — ban state is server-side.

---

## 2. Key catalog

| Value name | Type | Meaning | Tag |
|------------|------|---------|-----|
| `ErrRpt_LastInitInfo1` | QWORD | Last mapped **driver kernel VA** | `[byte]` |
| `ErrRpt_LastInitInfo2` | DWORD | Driver image size (bytes) | `[byte]` |
| `ErrRpt_LastInitTime` | | Last successful init timestamp | `[observed]` |
| `ErrRpt_LastInitDeploymentId` | STRING | EAC deployment / CDN id | `[observed]` |
| `ErrRpt_LastInitSandboxId` | STRING | Sandbox product id | `[observed]` |
| `ErrRpt_GameState` | | Encoded game lifecycle state at report | `[inf]` |
| `ErrRpt_ServiceState` | | Service lifecycle at report | `[inf]` |
| `ErrRpt_GameCrashExitStatus` | DWORD | NTSTATUS-style exit | `[observed]` |
| `ErrRpt_GameCrashExitTime` | | Crash exit wall time | `[observed]` |
| `ErrRpt_GameCrashCreateTime` | | Process create time snapshot | `[observed]` |
| `ErrRpt_LastUnloadDuration` | | Driver unload duration ms class | `[inf]` |
| `ProductsInstalled` | MULTI_SZ | Other EAC-protected titles on PC | `[byte]` |
| `Attestation\QuoteKeyStatus` | DWORD | TPM quote key state (`2` = provisioned) | `[byte]` |
| `Attestation\QuoteKeyStatusCode` | DWORD | TPM result (`0` = success) | `[byte]` |

Example QWORD/DWORD pairs and attestation values: [`09`](09_cleaner_ban_traces.md) · [`08`](08_hwid_fingerprinting.md).

---

## 3. Interpretation notes

### 3.1 `LastInitInfo1/2`

- Updated when kernel driver maps for a session — **ASLR** changes `LastInitInfo1` every boot.  
- **Stable across reboots as “we mapped a driver of this size”** — correlation anchor, not a HWID substitute.  
- Survives **game uninstall** — still readable [`09`](09_cleaner_ban_traces.md).

### 3.2 Crash fields

Populate on abnormal game exit paths — correlate with:

- `%LOCALAPPDATA%\FortniteGame\Saved\Crashes\`  
- WER `ReportQueue` [`29`](29_fortnite_epic_eac_trace_catalog.md)

### 3.3 Deployment / sandbox ids

Tie registry row to `prod-fn\<deployment>\` folder hash — essential for **rules-only** updates [`47_pbrules_binary_layout.md`](47_pbrules_binary_layout.md).

---

## 4. Read script (audit host)

```powershell
$base = 'HKLM:\SOFTWARE\WOW6432Node\EasyAntiCheat_EOS'
if (Test-Path $base) {
    Get-ItemProperty $base | Format-List
    if (Test-Path "$base\Attestation") {
        Get-ItemProperty "$base\Attestation" | Format-List
    }
} else {
    Write-Host 'Hive key absent — EAC never installed or key removed.'
}
```

Part of broader audit [`29`](29_fortnite_epic_eac_trace_catalog.md) §25.

---

## 5. Service RE: mapping writes to code paths

Driver-load DFIR (files, EVTX, live `driverquery`): [`60_driver_load_traces_and_forensics.md`](60_driver_load_traces_and_forensics.md).

| Key group | Likely trigger |
|-----------|----------------|
| `LastInit*` | Successful driver load + map |
| `GameCrash*` | Game process terminated unexpectedly |
| `LastUnloadDuration` | Driver unload at session end |
| `Attestation*` | TPM provisioning during service install/first run |

Capture with WinDbg breaks on `RegSetValueEx` filtered by value name `ErrRpt_`.

---

## 6. vs ban / kick artifacts

| Artifact | Indicates ban? |
|----------|----------------|
| `ErrRpt_*` | **No** — diagnostic / init |
| `REPORT_FLAG` on wire | Detection event (lab capture) |
| EOS `PermanentBanned` notify | Account action `[ext]` |
| Login “disabled” message | Backend `[ext]` |

See [`36`](36_reports_bans_and_enforcement.md) §8–10.

---

## 7. Cross-links

| Topic | Doc |
|-------|-----|
| Full trace catalog | [`29`](29_fortnite_epic_eac_trace_catalog.md) §4 |
| Cleaner narrative | [`09`](09_cleaner_ban_traces.md) |
| Launch timeline | [`29`](29_fortnite_epic_eac_trace_catalog.md) §24 |

---

*Export registry on disposable VM — may contain deployment ids tied to your account era.*