# `eac_usermode_*.dll` (System32) — reversal

Digest §5: EAC drops a **user-mode helper** under `System32` that **inline-hooks** eight **`Nt*VirtualMemory*`** exports (loader-list path) `[byte]`.

**Purpose (inferred):** observe cross-process memory access into protected titles — relevant to **external** brokers and some injectors, not pure in-process pointer writes.

---

## 1. Placement

| Item | Detail |
|------|--------|
| Path | `C:\Windows\System32\eac_usermode_*.dll` (name suffix may vary by pin) |
| Load | Via system component / game boot chain `[inf]` — trace with Procmon |
| Targets | `ntdll.dll` stubs for virtual memory syscalls |

---

## 2. Hook mechanics (RE checklist)

```text
[ ] Locate DLL on disk after EAC install — hash in manifest
[ ] Imports: overwritten ntdll exports vs trampoline table
[ ] Trampoline destination — log to pipe? kernel callback?
[ ] Correlation with REPORT_VAD / handle 0x12 when external write fails
```

**Static:** compare `ntdll` on clean VM vs after Fortnite EAC session — byte diff at export RVAs.

**Dynamic:** break on hooked export when **foreign** PID targets game.

---

## 3. Detection interaction

| Scenario | Expected |
|----------|----------|
| External `NtWriteVirtualMemory` to game | Hook fires → report path `[inf]` |
| Internal cheat R/W via direct pointers | No syscall — hook **bypassed** but VAD/module still visible |
| Kernel broker IOCTL read | Different path — `0x15`, Ob strip [`37`](37_ring0_callbacks_minifilter.md) |

[`28`](28_memory_aim_detection.md) §13.

---

## 4. Integrity of hooks

`integrity_worker` may hash **system DLLs** including monitored `ntdll` patches — dual signal with `0x14`.

---

## 5. Cleaner / DFIR

| Artifact | Note |
|----------|------|
| Modified `ntdll` export stubs | Persists until restore / reinstall |
| DLL on disk | SHA1 in Amcache after first run |

[`09`](09_cleaner_ban_traces.md) · [`29`](29_fortnite_epic_eac_trace_catalog.md).

---

## 6. Cross-links

| Topic | Doc |
|-------|-----|
| Injection map | [`46`](46_injection_detection_reversal_map.md) |
| External matrix | [`25`](25_external_cheat_driver_matrix.md) |
| Backlog | Add per-pin export list to `notes/` |

---

*Filename suffix and hook count may change — verify on pinned deployment.*