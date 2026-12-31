# EAC reversal — research backlog & status board

Living checklist for **unresolved** reversal work on the Fortnite EAC-EOS pin. Move items to `notes/` when closed on a specific SHA256.

**Playbooks:** [`34`](34_eac_reversal_master_playbook.md) · specialized **37–48** in [`README.md`](README.md)

---

## P0 — blocking understanding

| ID | Task | Method | Status |
|----|------|--------|--------|
| R01 | Prove `SESSION_AUTH` / `0x22E04B` buffer layout | WinDbg on service `DeviceIoControl` | Open |
| R02 | Map `ObRegisterCallbacks` stripped access mask | IDA + handle open test | Open |
| R03 | Full agent `REPORT_FLAG` low-byte taxonomy | String xrefs + lab kicks | Open |
| R04 | Link `0x22E047` PE parser caller to consumer | Xref from `0x1400CC694` | Open |
| R05 | `capture_worker` trigger (local vs `REQUEST_SCREENSHOT` only) | Trace + telemetry timing | Open |

---

## P1 — pin hygiene

| ID | Task | Method | Status |
|----|------|--------|--------|
| R06 | Count fmix M1 sites on current `.sys` | [`tools/Count-FmixSites.ps1`](../../tools/Count-FmixSites.ps1) / IDA | Open |
| R07 | Decrypt + section-count `pbrules.bin` per deployment | Lab CDN folder | Open |
| R08 | Export launcher `error_*` RVA table | IDA on wrapper | Open |
| R09 | Diff seven worker thread prologues in agent DLL | IDA — [`39`](39_agent_workers_reversal.md) | Open |
| R10 | TPM quote path: NCrypt calls from service | API trace | Open |

---

## P1.5 — HV / VM (hypervisor corpus)

| ID | Task | Method | Status |
|----|------|--------|--------|
| R15 | Map `DriverEntry` CPUID leaf 7 + `0x40000000..3` | IDA on pinned `.sys` + [`01`](01_driver_load_and_init.md) | Open |
| R16 | Enumerate `vmcall` / VMX insn sites in `.sys` | Disasm search | Open |
| R17 | `error_virtual` → probe RVA table | Launcher strings [`72`](72_eac_hv_vm_detection_reversal.md) | Open |
| R18 | Agent `virtual` → `REPORT_FLAG` opcode | [`39`](39_agent_workers_reversal.md) | Open |
| R19 | VM MAC OUI table location | Launcher/agent xref | Open |
| R20 | HV checks: init-only vs periodic IOCTL path | Procmon + [`42`](42_ioctl_to_agent_correlation.md) | Open |

## P2 — correlation

| ID | Task | Method | Status |
|----|------|--------|--------|
| R11 | IOCTL sequence during match load (timeline) | [`42`](42_ioctl_to_agent_correlation.md) | Open |
| R12 | Minifilter path prefixes | Flt object inspection | Open |
| R13 | In-driver sig DB vs `pbrules` `0x50` overlap | Parse both | Open |
| R14 | Server HWID weight model | Not in client PE — `[ext]` only | N/A |
| R21 | Nested virt CPUID leaf consumer (if any) | [`71`](71_hypervisor_master_compendium.md) §6 | Open |
| R22 | HV flag vs DMA/PCIe flag disambiguation | Lab repro [`72`](72_eac_hv_vm_detection_reversal.md) D08 vs DMA | Open |
| R23 | `pbrules` / process deny for VM tools | `47`, `38` | Open |
| R24 | Telemetry/API names for `virtual` kicks | `53` strings | Open |

---

## Conflicts to resolve per pin

From [`22_source_cross_reference.md`](22_source_cross_reference.md):

| Conflict | Resolution action |
|----------|-------------------|
| Zstd (S1) vs Oodle (S2) in driver | Identify compressor strings in **your** `.sys` |
| S1 kernel base vs S3 user base addresses | Never mix; use file SHA256 |
| TPM in HWID ban hash | Collect + document; weight unknown `[inf]` |

---

## Closed when documented

| ID | Item | Doc |
|----|------|-----|
| C01 | 15 IOCTL `METHOD_NEITHER` bank | [`06`](06_ioctl_handlers_full_walk.md) |
| C02 | VMProtect IOCTL discriminator | [`06`](06_ioctl_handlers_full_walk.md) §Why VM-encoded |
| C03 | `0x22E047` parser semantics | [`06`](06_ioctl_handlers_full_walk.md) §deep dive |
| C04 | Seven worker names / periods | [`13`](13_fortnite_eac_detections_digest.md) §2.4 |
| C05 | Reports → bans pipeline | [`36`](36_reports_bans_and_enforcement.md) |

---

## How to close a row

1. Pin SHA256 in `notes/pins/`.  
2. Record RVA / trace snippet.  
3. Tag `[byte]` or `[observed]` in commit message / notes.  
4. Move summary into the appropriate doc (not duplicate — link from backlog).

---

*Update this file when starting or finishing reversal sprints.*