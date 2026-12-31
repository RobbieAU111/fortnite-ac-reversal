# Observation ladder & session playbook

Expands [`ARCHITECTURE.md`](../ARCHITECTURE.md) §5 with **EAC-layer correlation**, Procmon profiles, and **notes/** expectations per step. Detection researchers and reversers share the same ladder — different stop points.

**Feature matrix:** [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) · **Evidence:** [`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md) · **Lab VM:** [`66_lab_vm_checklist.md`](66_lab_vm_checklist.md)

---

## 1. Ladder overview

| Step | Name | Fortnite required? | EAC active? | Primary docs |
|------|------|--------------------|-------------|--------------|
| **L1** | Static PE map | No | No | `34`, `73`, `17` |
| **L2** | User-mode observe | Optional | Partial | `44`, `39`, `54` strings |
| **L3** | Kernel lab | No FN | Optional | `01`, `06`, `45` |
| **L4** | Broker / inject lab | Optional | Optional | `32`, `33`, `46`, `61` |
| **L5** | Creative / private + EAC | **Yes** | **Yes** | `31`, `62`, `42` |
| **L6** | Public pubs | **Yes** | **Yes** | same + `36` risk |

**Rule:** no **L5/L6** without a completed `notes/` row and throwaway account [`64`](64_faq_and_reversal_pitfalls.md).

---

## 2. L1 — Static PE map

### Actions

1. Copy PEs or vault paths → `manifest.txt`  
2. `Export-UnicodeStrings.ps1` on `.exe`, `.dll`, `.sys`, launcher  
3. `Count-FmixSites.ps1` on `.sys`  
4. Build string category files: `errors.txt`, `report_opcodes.txt`, `ioctl_hints.txt`

### Outputs

| File | Content |
|------|---------|
| `notes/pins/<date>/manifest.txt` | SHA256 roster |
| `notes/pins/<date>/*_strings.txt` | Harvest |
| `notes/static_map.md` | RVA tables as you discover |

### Docs

[`73_eac_binary_surface_encyclopedia.md`](73_eac_binary_surface_encyclopedia.md) §10 · [`41`](41_reversal_research_backlog.md).

---

## 3. L2 — User-mode observation

### Actions

- Run service/agent **without** game if possible (install present)  
- Procmon: service only — registry, file, child process  
- Map launcher errors statically first; dynamic launcher optional

### Procmon filters

| Filter | Purpose |
|--------|---------|
| Process name contains `EasyAntiCheat` | Service + setup |
| Path contains `prod-fn` | Rules CDN cache |
| Path contains `ErrRpt` | Registry writer |

### Outputs

Service pipe names, registry keys, epic cache paths — cite [`29`](29_fortnite_epic_eac_trace_catalog.md).

---

## 4. L3 — Kernel lab

### Actions

- IDA/Ghidra on **pinned** `.sys` only  
- IOCTL handler ID via `45` if obfuscated  
- **No** kernel debugger on machine you later use for FN [`51`](51_anti_debug_and_environment_catalog.md)

### Outputs

Handler RVAs, callback registration order hypothesis, one closed `41` row.

---

## 5. L4 — Broker / inject lab (no public FN)

### Actions

- Document **stack_id** [`62`](62_driver_loading_for_external_internal_stacks.md)  
- If testing cheat driver load: **offline** OS or VM snapshot; audit before/after [`60`](60_driver_load_traces_and_forensics.md)  
- **Do not** conflate with EAC L2 load — two drivers [`61`](61_driver_loading_techniques.md)

### Outputs

`stack_id`, `cheat_driver_technique`, audit diff, **no** live offsets in git.

---

## 6. L5/L6 — Live session protocol

### Pre-session (mandatory)

```text
[ ] manifest current
[ ] Audit-DriverLoadTraces.ps1 → before snapshot path logged
[ ] Export-HypervisorDiscovery.ps1 if VM/HV variable
[ ] One-line objective + single variable changed
[ ] TestId assigned (notes/README)
```

### During

- One feature / one layer under test  
- Screenshot launcher error key OR flag from workbook if kick  
- Procmon **only** when diagnosing launcher/IOCTL (heavy)

### Post-session

```text
[ ] Audit-DriverLoadTraces.ps1 → after
[ ] notes row: outcome, flags, delay-to-ban if any
[ ] EVTX export window if driver/CI relevant [60]
[ ] VM snapshot revert if cheat driver tested
```

---

## 7. Map ladder step → EAC component

| Ladder | Launcher | Service | Driver | Agent | Server |
|--------|----------|---------|--------|-------|--------|
| L1 | strings | strings | disasm | strings | — |
| L2 | optional | observe | — | — | — |
| L3 | — | IOCTL client RE | disasm | — | — |
| L4 | — | — | cheat+EAC story | inject lab | — |
| L5–L6 | live errors | pipe | IOCTL trace | workers | telemetry |

---

## 8. Feature → ladder minimum

| Feature (from `31`) | Minimum ladder | Extra docs |
|---------------------|----------------|------------|
| External overlay | L4 → L5 | `26` |
| External kernel read | L4 + stack X2/X3 | `25`, `62` |
| Internal inject | L4 → L5 | `32`, `46` |
| Memory aim | L5 | `28`, `49` |
| HWID spoofer | L5 + drift wait | `23`, `52` |
| HV tier | L3 + L4 offline only | `71`, `72` |
| DFIR only | L1–L2 traces | `29`, `60` |

---

## 9. TestId naming

See [`notes/README.md`](../../notes/README.md):

```text
FN-EAC-<E0|E1|E2|E3|S>-<FEATURE>-<buildHash8>-<nn>
```

Document **Fortnite build**, **EAC deployment id**, **stack_id** every row.

---

## 10. When observation fails (debug)

| Symptom | Check |
|---------|-------|
| No IOCTL in Procmon | Service not running; wrong PID filter |
| Immediate launcher block | `54` key — not in-game flag |
| No agent strings in process | Game not started; wrong DLL attach |
| Conflicting RVAs | Wrong SHA256 in manifest |

→ [`64`](64_faq_and_reversal_pitfalls.md) · [`65`](65_decision_trees.md).

---

*Ladder is discipline, not evasion — server-side enforcement still applies at L6 [`36`](36_reports_bans_and_enforcement.md).*