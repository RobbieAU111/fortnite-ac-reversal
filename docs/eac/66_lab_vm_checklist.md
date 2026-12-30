# Lab VM checklist (EAC + Fortnite research)

Disposable environment for **dynamic** work. Static RE can use vaulted PEs on any machine; **never** use daily driver + main Epic account for cheat or AC experiments.

**Tooling:** [`17`](17_re_tooling_and_workflow.md) · **Ladder:** [`../ARCHITECTURE.md`](../ARCHITECTURE.md) §5 · **Debug pitfalls:** [`51`](51_anti_debug_and_environment_catalog.md) · **Help:** [`63`](63_help_hub_everything.md).

---

## 1. VM baseline

| Item | Recommendation |
|------|----------------|
| OS | Win10 22H2+ / Win11 matching [`54`](54_launcher_game_error_compendium.md) gates |
| Snapshot | **Clean** before Fortnite install; **Pre-session** before each risky test |
| Account | Throwaway Epic only |
| Network | Optional isolate except Epic CDN (install/updates) |
| Disk | Separate virtual disk — easy wipe |
| HV | Nested virt may hit `error_virtual` — document if intentional |

---

## 2. Software install order

```text
1. Windows Update to target build
2. Epic Launcher + Fortnite (or copy vaulted PEs only for static)
3. EasyAntiCheat installs with first FN launch
4. RE tools (IDA, x64dbg, Procmon, WinDbg — not all on same run)
5. Record manifest: notes/pins/<date>/manifest.txt
```

Post-install audit: [`29`](29_fortnite_epic_eac_trace_catalog.md) §25 · `Audit-DriverLoadTraces.ps1`.

---

## 3. Kernel debugging (driver RE)

| Step | Note |
|------|------|
| Enable test VM kernel debug | **Launcher may fail** `error_kernel_debug` for Fortnite |
| Use **second VM** or **offline** dump | Preferred for EAC driver `.sys` |
| Symbol path | Microsoft public symbols |
| Breakpoints | `DriverEntry`, `NtLoadDriver` filter service PID |

If Fortnite must run: user-mode RE only; no kernel debugger attached [`64`](64_faq_and_reversal_pitfalls.md).

---

## 4. Procmon profiles

| Session | Filter |
|---------|--------|
| Launcher fail | Process `*EAC*`, `*Fortnite*`; Reg + File |
| Driver load | Path contains `EasyAntiCheat_EOS.sys`; `Load Image` |
| Service | `EasyAntiCheat_EOS.exe`; Operation `IRP` / `DeviceIoControl` |

Correlate with [`42`](42_ioctl_to_agent_correlation.md).

---

## 5. Per-session ritual (match play)

```text
[ ] manifest hashes current
[ ] Audit-DriverLoadTraces.ps1 BEFORE (ErrRpt baseline)
[ ] Play / repro ONE variable
[ ] Audit AFTER + export relevant EVTX window
[ ] notes row: TestId + stack_id + flags/launch errors
[ ] Revert VM snapshot if infected with cheat driver test
```

---

## 6. Tier-appropriate lab

| Ladder step | VM needs Fortnite? | EAC active? |
|-------------|-------------------|-------------|
| 1 Static PE | No | No |
| 2 User observation | Optional | Partial |
| 3 Kernel VM | No FN required | Optional |
| 4 Broker lab | Optional | Optional |
| 5 Creative / private | **Yes** | **Yes** |
| 6 Public pubs | Yes | Yes — last resort |

---

## 7. Hardware extras (optional rows)

| Research | Extra |
|----------|-------|
| DMA | Second machine + FPGA; IOMMU on [`02`](02_physical_memory_paths.md) |
| kmbox | USB trace; `0x1A` [`27`](27_aim_input_integrity_and_detection.md) |
| TPM quotes | Do not clear TPM lightly [`09`](09_cleaner_ban_traces.md) |

---

## 8. After VM wipe

Artifacts **outside** VM (cloud Epic account state) persist. HWID/backend [`36`](36_reports_bans_and_enforcement.md).

---

## 9. Cross-links

| Topic | Doc |
|-------|-----|
| Driver traces | [`60`](60_driver_load_traces_and_forensics.md) |
| External stacks | [`62`](62_driver_loading_for_external_internal_stacks.md) |
| Evidence | [`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md) |

---

*Checklist is operational hygiene — not a guarantee of undetected play.*