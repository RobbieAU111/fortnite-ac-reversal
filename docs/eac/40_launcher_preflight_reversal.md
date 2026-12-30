# Launcher & preflight reversal (`a.dll` / wrapper)

**Scope:** Everything that runs **before** `FortniteClient-Win64-Shipping.exe` reaches gameplay — CDN trust, environment probes, driver gates. **Not a ban** when it fails; see [`36_reports_bans_and_enforcement.md`](36_reports_bans_and_enforcement.md) §9.

**Sources:** [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 1.6 · [`29`](29_fortnite_epic_eac_trace_catalog.md) §9 · digest [`13`](13_fortnite_eac_detections_digest.md) §3

---

## 1. Launcher role in stack

```
EpicGamesLauncher / Fortnite EAC wrapper EXE
  ├─ Fetch & verify EAC module (Authenticode, DigiCert leaf cited in digest)
  ├─ Run 62+ environment probes → launcher_error.* / game_error.*
  ├─ Start EasyAntiCheat_EOS service (SCM — Everyone SERVICE_START ACE) [observed]
  ├─ Load kernel driver (transient) + map agent
  └─ Spawn shipping EXE with EOS anti-cheat client
```

**RE priority:** string table `launcher_error.*` → xref → classify probe implementation.

---

## 2. Error namespace map

### 2.1 `launcher_error.*` (environment / infra)

| Key | Probe class |
|-----|-------------|
| `error_kernel_modified` | `ntoskrnl` / HAL `.text` hash |
| `error_kernel_debug` | `KdDebuggerEnabled`, `NtQuerySystemInformation` debug classes |
| `error_kernel_dse` | CI / test-signing posture |
| `error_debugger` | `NtQueryInformationProcess` debug port, PEB, remote debugger |
| `error_patched` | EAC file SHA256 vs embedded |
| `error_patched_boot_loader` | TPM PCR / WBCL boot chain |
| `error_safe_mode` | `SM_CLEANBOOT`, SafeBoot registry |
| `error_dtrace_enabled` | BCD DTrace, `\Driver\Dtrace` |
| `error_driver_verifier_enabled` | Driver Verifier active |
| `error_dotlocal` | `.local` DLL hijack beside EXE |
| `error_set_environment_variables` | CLR profiler / profiling env hijack |
| `error_uncpath_forbidden` | Game on UNC path |
| `error_forbidden_driver` | rules `0x30`–`0x32` drivers |
| `error_unsigned_driver` | CI failure on loaded driver |
| `error_deleted_driver` | Loaded driver, file missing on disk (mapper) |
| `error_unrecognized_blacklisted_driver` | Heuristic driver bucket |
| `error_forbidden_tool` | Process deny list |
| `error_virtual` | CPUID HV, VM MAC OUIs |
| `error_certificate_validation` | TLS / code-sign chain |
| `error_missing_secure_core_feature` | VBS / Secure Boot / TPM / DMA guard (Win11 narrative) |
| `error_case_sensitive_game_path` | Path case mismatch |
| `error_unsupported_arm64` | ARM64 Windows blocked |
| `error_win10_22h2_required` | Minimum OS build |

Full string list: [`29`](29_fortnite_epic_eac_trace_catalog.md) §9 · [`10`](10_cheat_architectures.md) Part 1.6.

### 2.2 `setup_error.*`

| Key | Meaning |
|-----|---------|
| `error_encrypted` | EFS on install path |
| `error_not_installed` | Missing components |
| `error_rights` | Needs elevation |
| `error_service_ex` | Service install failure |

### 2.3 `game_error.*` (in-process / trust)

| Key | Meaning |
|-----|---------|
| `error_tool_forbidden` | Tool detected in game session |
| `error_virtual` | VM detected in-game path |
| `error_missing_secure_core_feature` | Secure-core policy |

### 2.4 In-game integrity strings (agent) `[byte/inf]`

`corrupted_memory` · `module_forbidden` · `tool_forbidden` · `violation` · `virtual` · `file_version` · `certificate_revoked` · `system_configuration` · `system_version` · `executable_not_hashed`

Map each to **REPORT_FLAG** severity in lab.

---

## 3. User-visible driver messages

```
"The driver {0} is loaded but its file is missing..."
"The driver {0} is loaded without valid signature..."
```

→ **Kdmapper-class** and **unsigned mapped** drivers [`10`](10_cheat_architectures.md).

---

## 4. Static RE workflow

| Step | Action |
|------|--------|
| 1 | Load launcher / packed module from `prod-fn` or install dir |
| 2 | Export all `error_*` strings with RVAs |
| 3 | For each string, xref → function → categorize (registry / WMI / NT API / file hash) |
| 4 | Find CDN URL + hash compare loop (compare to `error_patched`) |
| 5 | Find `CreateService` / `StartService` for `EasyAntiCheat_EOS` |
| 6 | Trace handoff to driver load (`NtLoadDriver` or section map `Global\EasyAntiCheat_EOSBin`) |

### 4.1 Process scan list (example) `[byte]`

Digest cites active scan for `DS4Windows.exe`, `InputMapper.exe` at launch — extend by string xrefs on your pin.

### 4.2 Certificate pinning

Digest: DigiCert leaf `3CD980E3…` on module fetch `[byte]` — verify on current pin with `signtool` / Authenticode parser.

---

## 5. Dynamic RE workflow

1. **Procmon** filter: launcher PID, `Process and Thread`, `Registry`, `File`.  
2. Correlate failed start with **last registry query** before message box.  
3. Enable single probe (e.g. Driver Verifier) → confirm matching `error_*`.  
4. Log **no Epic ban** on launcher-only failures — retest login separately.

---

## 6. Mapping errors → detection layer

| Layer | Errors |
|-------|--------|
| Kernel driver | `error_kernel_*`, driver prose, `error_forbidden_driver` |
| Launcher user-mode | `error_patched`, `error_debugger`, `error_dotlocal` |
| Agent in-game | `game_error.*`, `corrupted_memory`, … |
| Backend | none at launch — deferred [`36`](36_reports_bans_and_enforcement.md) |

---

## 7. Deliverable template (`notes/`)

```text
launcher_pin_sha256:
error_string_rva_map:      (paste table)
probe_function_rva:        (per error key)
cdn_url_string_rva:
cert_pin_thumbprint:
failed_probe_repro:        (environment + screenshot)
```

---

## 8. Cross-links

| Topic | Doc |
|-------|-----|
| Traces after failed launch | [`29`](29_fortnite_epic_eac_trace_catalog.md) |
| Driver load | [`01`](01_driver_load_and_init.md) |
| BYOVD list | [`10`](10_cheat_architectures.md) Part 1 |
| Full playbook | [`34`](34_eac_reversal_master_playbook.md) §7 |

---

*Error string RVAs change every launcher build — export fresh per pin.*