# `REPORT_FLAG` family workbook (0x10–0x1D)

Research template to **close R03** — map flag high-byte families to **worker**, **probe**, and **cheat feature** on your pin.

**Matrix:** [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) · **Glossary:** [`50`](50_master_glossary_and_taxonomy.md) §F.

---

## 1. ID shape `[byte/inf]`

```text
flag_id = 0xFFTTSSSS  (conceptual — exact layout pin-specific)
  FF   = family high byte (0x10 .. 0x1D)
  TT   = subcode / variant
  SSSS = severity nibble + detail [inf]
```

Log **full DWORD** from lab decrypt — do not publish live session captures.

---

## 2. Per-family sheets

### 0x10 — module / VAD / inject

| Source | `scan_worker`, `REPORT_MODULE_LIST`, `REPORT_VAD`, rules `0x03` |
|--------|------------------------------------------------------------------|
| Triggers | Unknown DLL, manual map, reflective, private RX |
| Cheat | Internal ESP/aim, any inject |
| RE | Module walk RVA, VAD IOCTL from service |
| Doc | [`46`](46_injection_detection_reversal_map.md) |

### 0x11 — thread

| Source | Ps notify, thread start address |
| Triggers | Start RIP outside module, APC queues |
| Cheat | hijack, early-bird, manual map thread |

### 0x12 — handle

| Source | Ob callbacks, `ENUM_HANDLES` IOCTL |
| Triggers | PROCESS_VM_* granted to untrusted proc |
| Cheat | external broker OpenProcess |

### 0x13 — window / overlay

| Source | `EnumWindows`, rules `0x20`/`0x21` |
| Triggers | Blacklisted class/title, owned by foreign PID |
| Cheat | external ESP HWND |
| Doc | [`26`](26_eac_overlay_detection_surfaces.md) |

### 0x14 — hook / integrity

| Source | `integrity_worker` |
| Triggers | `.text` hash mismatch, inline patch |
| Cheat | Present hook, silent aim hook |
| Doc | [`32`](32_internal_cheat_research_guide.md) §7 |

### 0x15 — driver / signature

| Source | `REPORT_DRIVERS`, launcher driver errors |
| Triggers | BYOVD, unsigned, WDAC hit |
| Cheat | kernel read/write broker |
| Doc | [`10`](10_cheat_architectures.md) Part 1 |

### 0x16 — parent process

| Source | process create notify |
| Triggers | Suspicious parent chain launching game |

### 0x17 — debug

| Source | anti-debug continuous |
| Triggers | debugger attach, DRx |
| Doc | [`51`](51_anti_debug_and_environment_catalog.md) |

### 0x18 — VM

| Source | CPUID, MAC, rules |
| Triggers | `error_virtual`, hypervisor |

### 0x19 — registry / BCD

| Source | Cm callback, launcher |
| Triggers | SafeBoot, debug BCD |

### 0x1A — input

| Source | `input_worker`, `REPORT_INPUT_STATS` |
| Triggers | aim stats, macro, desync |
| Doc | [`27`](27_aim_input_integrity_and_detection.md), [`49`](49_internal_aim_methods_catalog.md) |

### 0x1B — capture

| Source | `capture_worker`, `REQUEST_SCREENSHOT` |
| Triggers | overlay pixels, DXGI dup |

### 0x1C — env drift

| Source | `env_worker`, `REPORT_ENV_DRIFT` |
| Triggers | HWID spoof inconsistency |
| Doc | [`52`](52_hwid_collection_layer_map.md) |

### 0x1D — remote module

| Source | `REMOTE_MODULE_LOAD` service cmd `[inf]` |
| Triggers | Pushed helper into agent |

---

## 3. Severity experiments

For each family, lab matrix:

| Severity | Expected local | Expected backend |
|----------|----------------|------------------|
| 0 | none | score +ε |
| 1 | none | batch |
| 2 | kick class | strong |
| 3 | kill | fatal pipeline |

[`36`](36_reports_bans_and_enforcement.md) §2.2.

---

## 4. Notes row template

```text
pin_agent_sha256:
flag_id: 0x........ 
family: 0x1A
subcode: ??
severity: 2
repro_steps:
first_worker: input_worker
time_ms_since_inject:
kick_reason_eos: ClientViolation
ban_delay_days:
```

---

## 5. Cross-links

| Topic | Doc |
|-------|-----|
| Workers | [`39`](39_agent_workers_reversal.md) |
| Backlog R03 | [`41`](41_reversal_research_backlog.md) |

---

*Subcode tables are pin-specific — publish summaries, not raw enforcement thresholds.*