# Launcher & game error compendium

**Master string list** + **probe class** + **RE hints** for preflight and in-game failures. Strings from Dec 2026 pin `[byte]` via [`29`](29_fortnite_epic_eac_trace_catalog.md) §9 — **re-export on every new launcher hash**.

**Not bans:** launcher blocks ≠ account/HWID ban [`36`](36_reports_bans_and_enforcement.md) §9 · workflow [`40`](40_launcher_preflight_reversal.md).

---

## 1. `launcher_error.*` — full index

| Key | Probe class | RE / API hints |
|-----|-------------|----------------|
| `error_already_running` | Singleton | Mutex / process enum |
| `error_another_launcher` | Competing launcher | Process name list |
| `error_bad_exe_format` | PE invalid | `Validate` image |
| `error_bitset_64` | Internal gate bitmask | Xref from message box |
| `error_case_sensitive_game_path` | Path normalization | `GetFullPathName` compare |
| `error_certificate_validation` | Authenticode / TLS | `CertVerifyCertificateChainPolicy` |
| `error_configuration_validation` | JSON / manifest | Settings parser |
| `error_debugger` | User/kernel debug | NtQIP, PEB [`51`](51_anti_debug_and_environment_catalog.md) |
| `error_deleted_driver` | Loaded driver, file gone | Enum + file existence |
| `error_disk_space` | Free bytes | `GetDiskFreeSpace` |
| `error_dotlocal` | `.local` hijack | PE loader rules |
| `error_driver_handle` | Open driver handle | Handle enum |
| `error_driver_verifier_enabled` | DV on | `NtQuerySystemInformation` 0x33 |
| `error_dtrace_enabled` | DTrace | BCD, driver object |
| `error_failed_path_query` | Path API fail | — |
| `error_failed_to_execute` | CreateProcess fail | — |
| `error_forbidden_driver` | rules `0x30`–`0x32` | Driver list |
| `error_forbidden_tool` | Process deny | `pbrules 0x01` |
| `error_game_running` | Mutex / process | Fortnite already up |
| `error_game_security_violation` | Generic security | Umbrella — trace prior check |
| `error_generic` / `error_generic_ex` | Fallback | Last error code logged |
| `error_incompatible_driver_version` | Version mismatch | File version resource |
| `error_incompatible_service` | Service binary mismatch | SCM query |
| `error_instance_count_limit` | Too many instances | Global counter |
| `error_kernel_debug` | Kd enabled | `KdDebuggerEnabled` |
| `error_kernel_dse` | Test signing | CI policy |
| `error_kernel_modified` | ntoskrnl hash | Section hash compare |
| `error_memory` / `error_memory_ex` | OOM / alloc | — |
| `error_patched` | EAC module hash | CDN compare |
| `error_patched_boot_loader` | Boot chain | TPM PCR [`08`](08_hwid_fingerprinting.md) |
| `error_process_crash` | Child died | Wait exit code |
| `error_safe_mode` | Clean boot | `SM_CLEANBOOT` |
| `error_service_update_timeout` | SCM / CDN | Service start wait |
| `error_set_environment_variables` | Profiler env | `GetEnvironmentVariable` blocklist |
| `error_start` | Generic start fail | — |
| `error_uncpath_forbidden` | UNC game path | Path prefix |
| `error_unknown_game` | Product id | Epic catalog |
| `error_unknown_process` | Unexpected parent | Process tree |
| `error_unrecognized_blacklisted_driver` | Heuristic driver | ML/rules bucket |
| `error_unsigned_driver` | CI fail | Signature APIs |
| `error_unsupported_arm64` | Arch gate | `IsWow64Process2` class |
| `error_win10_22h2_required` | OS build min | `RtlGetVersion` |
| `error_virtual` | VM detect | CPUID, MAC OUI |
| `error_missing_secure_core_feature` | VBS/SB/TPM/DMA | WMI / registry |
| `success_loaded` | Happy path marker | — |

### User-visible driver prose (related)

- “driver loaded but file missing” → mapper [`10`](10_cheat_architectures.md)  
- “loaded without valid signature” → unsigned driver  

---

## 2. `setup_error.*`

| Key | Meaning |
|-----|---------|
| `error_encrypted` | EFS on install dir |
| `error_not_installed` | Missing payload |
| `error_rights` | Need elevation |
| `error_service_ex` | Service install failure |

---

## 3. `game_error.*` (agent / SDK class)

| Key | Typical cause |
|-----|----------------|
| `error_tool_forbidden` | Deny-listed tool still running |
| `error_virtual` | VM detected in-game |
| `error_missing_secure_core_feature` | Policy re-check in session |

---

## 4. In-game integrity strings (agent) `[byte/inf]`

`corrupted_memory` · `module_forbidden` · `tool_forbidden` · `violation` · `virtual` · `file_version` · `certificate_revoked` · `system_configuration` · `system_version` · `executable_not_hashed`

| String | Likely flag / worker |
|--------|----------------------|
| `corrupted_memory` | `integrity_worker`, `0x14` |
| `module_forbidden` | `scan_worker`, `0x10`, rules `0x03` |
| `tool_forbidden` | `0x01` process rules |
| `violation` | generic `REPORT_FLAG` kick |
| `virtual` | `0x18` |
| `certificate_revoked` | signer / CRL [`03`](03_ioctl_surface.md) CRL IOCTL shape |
| `executable_not_hashed` | unknown module |

Map on pin: string RVA → caller → `REPORT_*` builder [`39`](39_agent_workers_reversal.md).

---

## 5. Active process scan examples `[byte]`

Digest cites launch-time deny for **`DS4Windows.exe`**, **`InputMapper.exe`** — extend list via launcher string xrefs.

---

## 6. RE deliverable (per pin)

```text
launcher_sha256:
error_string_count:
rva_table: (key → string RVA → probe_function RVA)
cdn_url_rva:
cert_pin_thumbprint:
game_error_mapping: (agent strings → REPORT opcode)
```

Template also in [`40`](40_launcher_preflight_reversal.md) §7.

---

## 7. Cross-links

| Topic | Doc |
|-------|-----|
| Traces on fail | [`29`](29_fortnite_epic_eac_trace_catalog.md) |
| Cheat arch Part 1.6 | [`10`](10_cheat_architectures.md) |
| Glossary | [`50`](50_master_glossary_and_taxonomy.md) §J |

---

*Keys rotate — diff string exports between launcher builds in `notes/`.*