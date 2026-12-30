# Cheat feature × EAC detection matrix

**Driver loading by stack (external broker vs internal inject):** [`62_driver_loading_for_external_internal_stacks.md`](62_driver_loading_for_external_internal_stacks.md).

**Purpose:** Route from **player-visible cheat capability** → **EAC subsystem** → **flag/rules family** → **deep doc** → **local traces**. Structural for the Dec 2026 pin; refresh on each CDN/game update.

**Use with:** [`30_detection_and_traces_index.md`](30_detection_and_traces_index.md) · [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md)

---

## 1. Cheat tiers (architecture)

| Tier | Code runs where | Read path | Typical features | Primary docs |
|------|-----------------|-----------|------------------|--------------|
| **E0** External usermode | Cheat `.exe` | `OpenProcess` (stripped) / none | Trigger-only pixel bot | 27, 26 |
| **E1** External + broker | Cheat + `.sys` IOCTL | Kernel `READ_MEM` class | ESP, external aim | 25, 21, 27, 26 |
| **E2** External + DMA | Second device / PCIe | Physical memory | ESP, aim, radar | 10 Part 6–7, 02, 13§9 |
| **E3** Internal inject | Inside shipping.exe | In-process | Memory aim, hooks | 28, 19, 10 Part 2 |
| **E4** Kernel cheat / HV | Ring -1 broker or HV | EPT / shadow | Stealth read/write | 10, 20, 05 |
| **E5** Hardware input | kmbox / serial | None on game PC | Aim only | 10 Part 10, 27 |
| **S** Spoofer only | Driver filter / registry | N/A | HWID change | 23, 24, 08, SPOOFING |

**Fortnite stacks rarely stay in one tier** — matrix below assumes **dominant** pressure.

---

## 2. Feature matrix (main table)

| Feature | Tier | Workers / layer | Flags / rules | Server? | Doc |
|---------|------|-----------------|---------------|---------|-----|
| **Internal dev (whole stack)** | E3 | all workers | mixed | Yes | [32](32_internal_cheat_research_guide.md) |
| **External dev (whole stack)** | E1 | broker+overlay+input | mixed | Yes | [33](33_external_cheat_research_guide.md) |
| **ESP boxes (HWND)** | E1 | `scan_worker`, `capture_worker` | `0x13`, `0x1B`, rules `0x20`/`0x21` | Rare | [26](26_eac_overlay_detection_surfaces.md) |
| **ESP (internal draw)** | E3 | `integrity_worker`, `scan_worker` | `0x14`, `0x10` | Rare | [26](26_eac_overlay_detection_surfaces.md) §9 |
| **External aim (mouse)** | E1/E5 | `input_worker` | `0x1A`, rules `0x80` | **Yes** | [21](21_external_aim_methods_reference.md) [27](27_aim_input_integrity_and_detection.md) |
| **Memory aim / silent** | E3 | `integrity`, `input_worker`, inject | `0x10`–`0x14`, `0x1A` | **Yes** | [28](28_memory_aim_detection.md) |
| **Triggerbot (pixel)** | E0/E1 | `input_worker`, `capture_worker` | `0x1A`, `0x1B` | Yes | [27](27_aim_input_integrity_and_detection.md) [26](26_eac_overlay_detection_surfaces.md) |
| **No recoil macro** | E1/E5 | `input_worker` | `0x1A` | Yes | [27](27_aim_input_integrity_and_detection.md) |
| **Kernel read (broker)** | E1 | Driver IOCTL, Ob callbacks | `0x12`, `0x15`, launcher driver errors | Inf | [25](25_external_cheat_driver_matrix.md) [03](03_ioctl_surface.md) |
| **Manual map driver** | E1/E4 | `PsLoadImage`, `DRIVER_LIST` | `0x15`, rules `0x30`–`0x32` | — | [19](19_manual_mapper_reference.md) [04](04_kernel_module_integrity.md) |
| **BYOVD exploit** | E1 | Launcher preflight, WDAC | `error_forbidden_driver`, rules `0x10`–`0x11` | — | [10](10_cheat_architectures.md) Part 1 |
| **DMA card** | E2 | Kernel PCIe/ECAM | DMA fingerprint §2.1 digest | Inf | [02](02_physical_memory_paths.md) [10](10_cheat_architectures.md) |
| **HWID spoofer** | S | `env_worker` | `0x1C`, drift vs last session | **Yes** | [23](23_spoofer_layers_fortnite_eac.md) [08](08_hwid_fingerprinting.md) |
| **Dbg / RE tools** | — | Launcher scan, `pbrules` `0x01` | `0x17`, `error_debugger` | — | [13](13_fortnite_eac_detections_digest.md) §4 |
| **VM / HV lab** | — | Launcher + driver HV checks | `0x18`, `error_virtual` | — | [69](69_ring_minus1_hypervisor_tutorial.md) · [20](20_hypervisor_reference.md) |
| **TPM / attestation** | — | Service `tbs`/`ncrypt` | Attestation registry | Yes | [08](08_hwid_fingerprinting.md) |
| **Account / device ban** | — | Backend | EOS reason 9–10 | **Yes** | [36](36_reports_bans_and_enforcement.md) · [07](07_ban_taxonomy.md) |

---

## 3. Flag family decoder `[byte]`

High byte of `REPORT_FLAG` ids (agent → service):

| Family | Topic | Example triggers |
|--------|--------|------------------|
| `0x10` | Module / VAD / inject | Manual map, reflective DLL |
| `0x11` | Thread | Start address outside module |
| `0x12` | Handle | Forbidden cross-process access |
| `0x13` | Window / overlay | Blacklisted class/title, topmost ESP PID |
| `0x14` | Hook / integrity | `.text` patch, inline hook |
| `0x15` | Driver / signature | BYOVD, unsigned mapped driver |
| `0x16` | Parent process | Suspicious launcher tree |
| `0x17` | Debug | Debugger, HW breakpoints |
| `0x18` | VM / hypervisor | CPUID HV, VM MAC |
| `0x19` | Registry / BCD | test signing, debug boot |
| `0x1A` | Input | Macro stats, desync |
| `0x1B` | Frame capture | Screenshot ML / dup |
| `0x1C` | Env drift | SMBIOS/MAC/disk vs last report |
| `0x1D` | Remote module load | Service pushes module to agent |

**Severity:** 0 info · 1 soft · 2 hard · 3 fatal — see [26](26_eac_overlay_detection_surfaces.md) §12.

---

## 4. `pbrules.bin` section → cheat mapping

| Type | Hits |
|------|------|
| `0x01` / `0x02` | CheatEngine, Process Hacker, mappers (process/path) |
| `0x03` / `0x04` | Known cheat DLL SHA / PE sig |
| `0x10`–`0x11` | Driver name/hash in kernel |
| `0x20` / `0x21` | Overlay ImGui / menu class & title |
| `0x30`–`0x32` | BYOVD & cheat driver patterns |
| `0x40` / `0x50` | Strings & byte patterns (mappers, ImGui) |
| `0x60` | Signer allow (legit overlays) |
| `0x70` / `0x71` | SMBIOS spoof tools |
| `0x80` | Aimbot HID / mouse filter drivers |

Decrypt pipeline: digest §2.5 · on-disk copy under `prod-fn` [29](29_fortnite_epic_eac_trace_catalog.md) §13–14.

---

## 5. Kernel IOCTL → research use (inferred names)

Device: `\Device\EasyAntiCheat_EOS` · **per-EPROCESS** auth after session bind [03](03_ioctl_surface.md).

| IOCTL | Inferred role | Cheat-relevant |
|-------|---------------|----------------|
| `0x22E04B` | Session auth | Who may IOCTL |
| `0x22E00F` | Read mem class | Service reads game |
| `0x22E01F` / `0x22E05B` | VAD query | Detect unlinked images |
| `0x22E023` | Driver list | BYOVD enumeration |
| `0x22E053` | Callback dump | Kernel hook audit |
| `0x22E043` | HWID read class | Fingerprint channel |
| `0x22E047` | PE section resolver | Integrity baselines |

Full RVA table: [03](03_ioctl_surface.md).

---

## 6. Launcher blockers (never reaches match)

| Symptom key | Often means |
|-------------|-------------|
| `error_forbidden_driver` | rules `0x30`+ or heuristic driver |
| `error_kernel_dse` / `error_kernel_modified` | test signing / patch |
| `error_virtual` | VM / HV |
| `error_debugger` | Analysis tooling |
| `error_patched` | EAC file tamper |
| `error_dotlocal` | DLL hijack prep |
| `error_unrecognized_blacklisted_driver` | Heuristic cheat driver |

Full lists: [29](29_fortnite_epic_eac_trace_catalog.md) §9 · [10](10_cheat_architectures.md) Part 1.6.

---

## 7. Traces when something fires

| Event | Look locally |
|-------|----------------|
| Session played | Prefetch, Amcache, `FortniteGame\Saved\Logs` |
| EAC init | `ErrRpt_LastInitInfo1/2`, `ProductsInstalled` |
| Kick / crash | `ErrRpt_GameCrash*`, `Saved\Crashes\*.dmp` |
| Rules update | `prod-fn` folder mtime, new `pbrules` hash |
| Ban wave days later | No local ban file — account/login [07](07_ban_taxonomy.md) |

Master catalog: [29](29_fortnite_epic_eac_trace_catalog.md).

---

## 8. “UD” claim vs reality (scorecard)

| Claim | Must show evidence |
|-------|-------------------|
| “Kernel mouse = UD” | No `0x15`/`0x80`; still `0x1A` + server |
| “Memory aim = no input flags” | `0x1A` desync + `0x10` inject |
| “Stream proof overlay” | `0x13` HWND; `0x1B` may still fire |
| “DMA = invisible” | PCIe lane in digest §2.1 |
| “Clean traces = unban” | Live HWID [08](08_hwid_fingerprinting.md) |
| “One session clean = UD” | Deferred waves [07](07_ban_taxonomy.md) |

---

## 9. Suggested experiment ID scheme (`notes/`)

```text
FN-EAC-<tier>-<feature>-<buildhash8>-<nn>
  tier: E0|E1|E2|E3|S
  feature: ESP|AIM-MEM|AIM-EXT|OVL|DRV|ENV
```

Log: workers that fired (opcode names), severity, launcher errors, trace paths touched — template in [`../../notes/README.md`](../../notes/README.md).

---

*Matrix is navigational — verify every cell on your pin before citing in reports.*