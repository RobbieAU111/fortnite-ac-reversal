# Anti-debug & environment catalog (reversal)

Where **launcher**, **agent**, and **driver** probe debugger, VM, boot posture, and config — and how errors map. Digest §5 `[byte/inf]`.

**Launcher keys:** [`54_launcher_game_error_compendium.md`](54_launcher_game_error_compendium.md) · **Flags:** `0x17`, `0x18`, `0x19` [`57`](57_flag_family_workbook.md)

---

## 1. Layered model

```text
Launcher (62+ keys)     → block start — no ban pipeline
Agent (continuous)      → REPORT_FLAG + game_error strings
Driver (callbacks)      → kernel debug, DRx on threads [inf]
Service (TPM/OS)        → attestation + telemetry context
```

Debugging **live** Fortnite + EAC triggers **multiple** layers at once — not a single check.

---

## 2. User-mode anti-debug (digest “11 continuous”) `[byte/inf]`

| # | Probe | APIs / location | Launcher overlap |
|---|-------|-----------------|-------------------|
| 1 | PEB `BeingDebugged` | Direct read game PEB | partial |
| 2 | `NtGlobalFlag` / heap flags | PEB + heap | — |
| 3 | `NtQueryInformationProcess` | Debug port, debug flags, debug object | `error_debugger` |
| 4 | Remote debugger present | User32 / Nt APIs | `error_debugger` |
| 5 | Hardware breakpoints | DR0–DR7 on thread | — |
| 6 | RDTSC / timing step | Interval checks | — |
| 7 | `KdDebuggerEnabled` | NtQuerySystemInformation | `error_kernel_debug` |
| 8 | Kernel debugger | CI + BCD | `error_kernel_debug` |
| 9 | `ThreadHideFromDebugger` | Mismatch if hidden thread traced | — |
| 10 | DRx in **kernel** on game threads | Driver inspect `[inf]` | — |
| 11 | OutputDebugString trap | Classic | — |

**RE:** string xref `debug`, `IsDebuggerPresent`, `CheckRemoteDebuggerPresent`, `NtQueryInformationProcess` in agent + launcher.

---

## 3. Launcher-only environment (kernel posture)

| Key | What it tests |
|-----|----------------|
| `error_kernel_modified` | ntoskrnl/HAL `.text` hash |
| `error_kernel_debug` | Kernel debugger enabled |
| `error_kernel_dse` | Test signing / CI posture |
| `error_driver_verifier_enabled` | Driver Verifier on |
| `error_dtrace_enabled` | BCD / DTrace driver |
| `error_safe_mode` | Clean boot |
| `error_patched_boot_loader` | TPM PCR / WBCL |
| `error_missing_secure_core_feature` | VBS, Secure Boot, TPM, DMA guard |
| `error_virtual` | CPUID HV, VM MAC OUIs |

Full string list: [`54`](54_launcher_game_error_compendium.md) §1.

---

## 4. VM / hypervisor (`0x18`) `[byte/inf]`

| Signal class | Source |
|--------------|--------|
| CPUID hypervisor bit / vendor leaf | Launcher + agent |
| MAC OUI VM prefixes | `env_worker` |
| Nested virt / unauthorized hypervisor | Driver + rules `[inf]` |
| TSC / APIC anomalies | [`20`](20_hypervisor_reference.md) |

HV tutorial (ring -1): [`69`](69_ring_minus1_hypervisor_tutorial.md) · implementation [`20`](20_hypervisor_reference.md) · cheat tier: [`10`](10_cheat_architectures.md) Part 5 · matrix [`14`](14_kernel_refs_matrix.md).

---

## 5. Registry / BCD (`0x19`)

| Target | Why |
|--------|-----|
| `SafeBoot` | Safe mode boot |
| BCD `debug`, `testsigning` | Kernel debug / DSE off |
| CLR profiling env | `error_set_environment_variables` |
| IFEO `DevOverride` | `error_dotlocal` adjacent |
| CLSID hijack | COM inject path [`46`](46_injection_detection_reversal_map.md) |

**CmRegisterCallbackEx** in driver [`37`](37_ring0_callbacks_minifilter.md) §4.

---

## 6. Integrity adjacent (not classic debug)

| Check | Error / flag |
|-------|--------------|
| EAC file hash | `error_patched` |
| Game on UNC | `error_uncpath_forbidden` |
| Case-sensitive path | `error_case_sensitive_game_path` |
| `.local` DLL redirect | `error_dotlocal` |
| EFS on folder | `error_encrypted` |

---

## 7. Development impact (reversal discipline)

| Activity | Risk |
|----------|------|
| WinDbg **kernel** on game machine | `error_kernel_debug` / instant fail |
| WinDbg **user** on shipping.exe | `0x17`, `error_debugger` |
| Scylla / x64dbg on agent DLL | Tool process + attach |
| VEH / instrumentation DLL | Module list `0x10` |

**Recommended:** offline dumps, separate UE project, private island **last** [`00`](00_START_HERE.md) §6.

---

## 8. Dynamic repro matrix

| Step | Action | Expected key/flag |
|------|--------|-------------------|
| 1 | Enable kernel debug BCD | `error_kernel_debug` at launch |
| 2 | Attach user debugger pre-game | `error_debugger` or launch fail |
| 3 | Attach mid-match | `0x17` + kick |
| 4 | VM without nested allowed | `error_virtual` |
| 5 | Driver Verifier all | `error_driver_verifier_enabled` |

Log in `notes/` — no live account tokens.

---

## 9. Cross-links

| Topic | Doc |
|-------|-----|
| Debug flag family workbook | [`57`](57_flag_family_workbook.md) §0x17 |
| Cheat arch anti-debug | [`10`](10_cheat_architectures.md) |
| Launcher RE | [`40`](40_launcher_preflight_reversal.md) |

---

*Probe count and order change per pin — export strings from vault with [`tools/Export-UnicodeStrings.ps1`](../../tools/README.md).*