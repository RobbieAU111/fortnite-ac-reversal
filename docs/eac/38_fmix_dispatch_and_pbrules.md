# fmix64 hash dispatch & `pbrules.bin` (reversal)

**Topics:** How `EasyAntiCheat_EOS.sys` resolves **~1,100+** kernel APIs without a normal import table, and how **live blacklists** ship in **`pbrules.bin`**.

**Companion:** [`01`](01_driver_load_and_init.md) · [`06`](06_ioctl_handlers_full_walk.md) · [`34`](34_eac_reversal_master_playbook.md)

---

## 1. Problem statement

The driver PE has **one** import: `FltRegisterFilter` `[byte]`. Every other `ntoskrnl` / `fltmgr` / crypto routine is resolved at runtime through a **custom MurmurHash3 fmix64** dispatch [`01`](01_driver_load_and_init.md):

| Constant | Role |
|----------|------|
| `0xFF51AFD7ED558CCD` | fmix64 multiplier (M1) at dispatch sites |
| ~**1,176** | Literal sites in `.text` `[byte]` |
| Per-site 64-bit salt | Loaded before M1 — **not** a precomputed API name hash `[byte]` |

**Dispatcher prologue (IOCTL path):** candidate VA `0x1400877c5` hashes `(DeviceObject, Irp)` before VM decrypt [`06`](06_ioctl_handlers_full_walk.md).

Dec 2026 pin also cites alternate hash constant `0xE56C1A3F52D83A47` in digest §10 — **re-count on your image**; constants rotate.

---

## 2. Reversing hash dispatch

### 2.1 Static IDA workflow

1. **Search immediate** `FF 51 AF D7 ED 55 8C CD` (little-endian M1).  
2. For each hit, walk **backwards** for 64-bit salt load into register.  
3. Classify site: IOCTL prologue vs API resolve vs blacklist compare.  
4. **Do not** brute-force API names against salts — corpus reports ~51M attempts with **zero** hits; salts are per-site keys [`01`](01_driver_load_and_init.md).

### 2.2 Dynamic workflow

1. Break on `DriverEntry` completion.  
2. Hardware-breakpoint first fmix site after init.  
3. Log **output pointer** (resolved function) when call completes.  
4. Build local `hash → export` table for **your pin only**.

### 2.3 IOCTL VM layer interaction

After fmix prologue, control enters **VMProtect 3.x** bytecode [`06`](06_ioctl_handlers_full_walk.md):

- **Zero** plaintext `0x22E0xx` IOCTL constants in `.text`.  
- Sparse table `0x14031CB30` is **VM opcode** table, not IOCTL jump table.  
- Handler “RVAs” are **re-entry labels** inside shared `.pdata` giants.

**Implication:** API resolution reversing is **more stable** than IOCTL switch recovery — prioritize fmix sites that feed `call rax` into known `ntoskrnl` stubs.

---

## 3. What hash dispatch feeds (categories) `[inf]`

| Category | Examples |
|----------|----------|
| Memory | `MmCopyVirtualMemory`, `ZwReadVirtualMemory` class |
| Process | `PsLookupProcessByProcessId`, `PsGetProcessPeb` |
| Ob | `ObRegisterCallbacks`, `ObOpenObjectByPointer` |
| Module | Walk `PsLoadedModuleList` |
| Registry | `ZwQueryValueKey` |
| Crypto | BCrypt / CNG internals (driver embeds crypto per S1 in [`22`](22_source_cross_reference.md)) |

Digest: **~1100** hash dispatch sites used for API resolve + blacklist compare [`13`](13_fortnite_eac_detections_digest.md) §2.1.

---

## 4. `pbrules.bin` — format and RE

### 4.1 Transport

1. CDN → `%AppData%\Roaming\EasyAntiCheat\prod-fn\<deployment>\` [`29`](29_fortnite_epic_eac_trace_catalog.md).  
2. Envelope: **AES-GCM + RSA** (service/agent) [`35`](35_service_agent_ipc_and_telemetry.md).  
3. Payload: **Zstd** decompress, magic `0x28B52FFD` `[byte]` digest §2.5.

### 4.2 Section type map

| Type | Content |
|------|---------|
| `0x01` | Process name |
| `0x02` | Process path |
| `0x03` | Module SHA256 |
| `0x04` | PE signature |
| `0x10`–`0x11` | Driver hash / name |
| `0x20`–`0x21` | Window class / title |
| `0x30`–`0x32` | Driver pattern / name / signer thumb |
| `0x40` | Plain strings |
| `0x50` | Byte patterns + masks |
| `0x60` | Signer whitelist |
| `0x70`–`0x71` | SMBIOS / BIOS |
| `0x80` | Aimbot HID / mouse drivers |

### 4.3 RE tasks per deployment diff

```text
[ ] SHA256 pbrules.bin before/after patch
[ ] Count records per type
[ ] Export 0x20/0x21 for overlay research
[ ] Export 0x30–0x32 next to launcher forbidden-driver hits
[ ] Correlate 0x03 with agent REPORT_MODULE_LIST hashes
```

**Agent path:** `RULES_UPDATE` can apply without game rebuild [`36`](36_reports_bans_and_enforcement.md) §2.3.

### 4.4 In-driver rules vs `pbrules`

Corpus also describes **in-driver** signature DB: 41 sub-patterns, 19 outer records, section tags `.text` / `PAGE` / `PAGEKD` targeting **live kernel image** [`10`](10_cheat_architectures.md) Part 1 — distinct container from CDN `pbrules` but same **semantic role** (fingerprints).

---

## 5. Blacklist consumption paths

| Consumer | Input |
|----------|--------|
| Launcher preflight | Hashes, paths before game [`40`](40_launcher_preflight_reversal.md) |
| `scan_worker` | Process/module/window rotation |
| `integrity_worker` | Module hash compare |
| Kernel driver list IOCTL | `0x22E023` + WDAC state [`03`](03_ioctl_surface.md) |
| Kernel signature scan IOCTL | `0x22E063`/`0x22E067` [`06`](06_ioctl_handlers_full_walk.md) |

---

## 6. Detection implications for researchers

- Renaming cheat binary **does not** evade `0x03` / `0x50` if byte patterns remain.  
- Driver blocklist updates **without** Fortnite version bump → wave bans [`36`](36_reports_bans_and_enforcement.md).  
- Hash dispatch makes **IAT hooks** on driver ineffective for logging — hook **after** resolve or on resolved function in `ntoskrnl`.

---

## 7. Tooling ideas (local scripts)

Keep outside git or in `tools/` with no secrets:

1. `count_fmix.py` — scan `.sys` for M1 immediate count.  
2. `zstd_try_decompress.py` — on decrypted blob from lab capture.  
3. `rules_section_lister.py` — parse decrypted layout once header format is pinned.

Document results in `notes/pins/<date>/rules_sections.txt`. Parser blueprint: [`47_pbrules_binary_layout.md`](47_pbrules_binary_layout.md).

---

## 8. Cross-links

| Topic | Doc |
|-------|-----|
| Feature matrix | [`31`](31_cheat_feature_detection_matrix.md) |
| Third-party S1/S2 crypto/compressor conflict | [`22`](22_source_cross_reference.md) |
| IOCTL VM | [`06`](06_ioctl_handlers_full_walk.md) |

---

*Never mix hash constants or RVAs across different SHA256 driver builds.*