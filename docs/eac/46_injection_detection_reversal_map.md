# Injection & manipulation — reversal map

Expands digest §5 [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) with **where to reverse** each technique: agent APIs, flag families, kernel notify, and lab repro ideas.

**Not a how-to inject** — detection surface catalog for RE and controlled lab correlation.

---

## 1. Shared observables

| Layer | Mechanism |
|-------|-----------|
| **PEB/Ldr** | Module list walk — `scan_worker`, `REPORT_MODULE_LIST` |
| **VAD** | `REPORT_VAD` — protection, backing, image vs private |
| **Threads** | Start address, APC queues — `0x11` |
| **Integrity** | `.text` hash — `integrity_worker`, `0x14` |
| **Kernel** | Image load notify, pool scans — driver [`37`](37_ring0_callbacks_minifilter.md) |
| **Rules** | `pbrules` `0x03`/`0x50` — [`38`](38_fmix_dispatch_and_pbrules.md) |

Internal cheat guide context: [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md).

---

## 2. Technique table (14 + RE hooks)

| # | Technique | Primary signal | Flag / report | Static RE starting point |
|---|-----------|----------------|---------------|---------------------------|
| 1 | LoadLibrary inject | New Ldr entry, known hash | `0x10`, `pbrules 0x03` | Agent: `LdrLoadDll` xrefs, module list builder |
| 2 | Reflective DLL | Private **RWX** VAD, no image name | `REPORT_VAD`, `0x10` | VAD walker + `VirtualQuery` patterns |
| 3 | Manual map | Exec private, not in Ldr | `0x10`, `0x14` | Unbacked executable regions |
| 4 | Process hollowing | Main module `.text` ≠ disk hash | `0x14`, `0x10` | `integrity_worker` game base hash |
| 5 | Doppelgänging | TxF section create pattern | `0x10` `[inf]` | ETW / NtCreateTransaction xrefs |
| 6 | Herpaderping | Section hash mismatch timing | `0x14` `[inf]` | Compare hash at map vs later |
| 7 | Phantom DLL hollowing | SEC_IMAGE CoW dirty pages | `0x10`/`0x14` `[inf]` | VAD `SEC_IMAGE` + dirty bit narrative |
| 8 | Early-bird APC | APC before thread run | `0x11` | `NtQueueApcThread` / ETHREAD APC list |
| 9 | Atom bombing | Global atom + APC | `0x11` `[inf]` | `GlobalAddAtom` rare in games — xref |
| 10 | COM hijack | Suspicious CLSID | `0x19`, Cm callback [`37`](37_ring0_callbacks_minifilter.md) | `CmRegisterCallbackEx` + CLSID paths |
| 11 | Shadow mapping | Foreign process section map | `0x10`, handle `0x12` | Cross-process `NtMapViewOfSection` |
| 12 | Thread hijack | RIP outside modules | `0x11` | Ps thread notify + start address check |
| 13 | Ghost writing | Remote context write | `0x11`, `0x12` | `NtSetContextThread`, Ob strip on handle |
| 14 | Mapped file inject | Exec file backing, not SEC_IMAGE | `REPORT_VAD` | Mapped file VAD type |

Severity mapping: [`36`](36_reports_bans_and_enforcement.md) §2.2 — lab kicks required for subcodes.

---

## 3. Anti-debug (continuous) — reversal

Digest lists 11 classes — correlate with:

| Check class | RE location hint |
|-------------|------------------|
| PEB `BeingDebugged` | Agent direct read of game PEB |
| `NtQueryInformationProcess` | Debug port / flags — launcher `error_debugger` overlap |
| HW breakpoints | DR registers — kernel check on game threads `[inf]` |
| Kernel debugger | Shared with `error_kernel_debug` |
| `ThreadHideFromDebugger` | Nt API path |

**Flag family:** `0x17` debug.

**Lab note:** WinDbg attached to game **is** the probe — expect `ClientViolation` class, not a clean baseline.

---

## 4. Usermode hooks watched

Corpus: **8×** `Nt*VirtualMemory*` monitored via **`eac_usermode_*.dll`** in System32 (loader list inline hook) digest §5.

| RE task | Action |
|---------|--------|
| Find dropper | Who copies `eac_usermode_*.dll` — service vs agent |
| Identify hooked stubs | Diff jmp targets vs `ntdll` |
| Correlation | `integrity_worker` on ntdll `.text` |

---

## 5. Controlled lab matrix (notes template)

Use **offline / private** environments only — [`00_START_HERE.md`](00_START_HERE.md) §6.

```text
technique_id:
pin_sha256_agent:
repro_binary:           (your lab DLL only — not published)
time_to_flag_ms:
report_opcode:
flag_id_hex:
severity:
kick_reason_eos:        (if surfaced — [43](43_eos_anticheat_client_bridge.md))
```

One row per technique closes R03 partially.

---

## 6. Kernel-only inject paths (no Ldr)

| Path | Detection |
|------|-----------|
| Manual mapped driver | No image load notify — `PsLoadedModuleList` walk, big pool [`05`](05_historical_bypass_surface_kernel.md) |
| DMA write to game | No VAD change locally — server-side aim/stat anomalies [`02`](02_physical_memory_paths.md) |

---

## 7. Cross-links

| Topic | Doc |
|-------|-----|
| Feature matrix | [`31`](31_cheat_feature_detection_matrix.md) |
| Memory aim | [`28`](28_memory_aim_detection.md) |
| Manual mapper | [`19`](19_manual_mapper_reference.md) |
| Backlog | [`41`](41_reversal_research_backlog.md) R03 |

---

*Subcode taxonomy is pin- and rules-dependent — export from lab captures, not guesswork.*