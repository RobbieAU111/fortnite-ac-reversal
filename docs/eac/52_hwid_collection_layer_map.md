# HWID & identity — collection layer map

**Who reads what** across driver, service, agent, and launcher — for reversal and DFIR. Detail per field: [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md).

---

## 1. Collection stack

```mermaid
flowchart TB
  subgraph r0 [Ring 0 driver]
    CPUID[CPUID leaves]
    PCI[PCIe / storage IOCTL path]
    Ndis[MAC permanent OID class]
  end
  subgraph svc [Service]
    TPM[TPM quote EacQuoteKey]
    Tel[Telemetry identity fields]
  end
  subgraph ag [Agent env_worker]
    WMI[WMI SMBIOS]
    Reg[MachineGuid registry]
    User[User-mode MAC/disk APIs]
  end
  subgraph launch [Launcher]
    SB[Secure Boot / VBS gates]
  end
  r0 --> svc
  ag --> svc
  launch --> svc
  svc --> Epic[HTTPS backend]
```

---

## 2. Field × collector matrix `[byte/inf]`

| Field class | Driver | Service | Agent | Launcher |
|-------------|--------|---------|-------|----------|
| CPUID / brand | **primary** `[byte]` fn ~`0x140272010` digest | via reports | — | — |
| TPM EK/AIK quote | — | **primary** | — | PCR boot `[byte]` |
| SMBIOS types 1–4, 17 | RSMB path `[byte]` | embed | **env_worker** | — |
| Disk serial / NVMe NGUID | IOCTL storage | embed | **env_worker** | — |
| MAC permanent | NDIS OID | embed | **env_worker** | VM OUIs |
| GPU LUID / VBIOS | DXGI class `[inf]` | embed | optional | — |
| `MachineGuid` | reg callback watch | embed | **env_worker** | — |
| Volume serials | — | embed | **env_worker** | — |
| Driver map VA | — | **ErrRpt_LastInitInfo1** | — | — |
| Epic device id | — | launcher cache `[ext]` | — | Epic launcher |

---

## 3. Reports carrying drift

| Opcode | Content |
|--------|---------|
| `REPORT_ENV_DRIFT` | Delta vs prior session composite |
| `REPORT_DRIVERS` | Kernel module snapshot |
| `HEARTBEAT` | Session continuity |

Flag **`0x1C`** — [`57`](57_flag_family_workbook.md).

---

## 4. Attestation path (service-only) `[byte]`

| Item | Location |
|------|----------|
| Magic | `0x1eac92f3` in attestation record |
| Registry | `Attestation\QuoteKeyStatus`, `EacQuoteKey` TPM path |
| Imports | `tbs.dll`, `ncrypt.dll` — **not** in agent |

RE: [`44_service_static_reversal.md`](44_service_static_reversal.md) §8 · backlog **R10**.

---

## 5. Persistence without “ban file”

| Artifact | Survives game uninstall? | Use |
|----------|--------------------------|-----|
| `ErrRpt_LastInitInfo1/2` | Often **yes** | cross-boot anchor |
| `ProductsInstalled` | yes | multi-title link |
| Shimcache / Amcache | yes | DFIR |
| TPM clear | destroys keys | may not clear server composite `[inf]` |

[`48`](48_errrpt_registry_reference.md) · [`36`](36_reports_bans_and_enforcement.md) §8.

---

## 6. Spoofer economics (research framing)

| Layer spoofed | What still correlates |
|---------------|------------------------|
| Disk serial only | CPUID, TPM, MAC, Epic account graph |
| MAC only | SMBIOS, GPU, behavioral |
| “Cleaner” only | Backend history, TPM, traces [`09`](09_cleaner_ban_traces.md) |

[`23`](23_spoofer_layers_fortnite_eac.md) · [`24`](24_driver_stack_hwid_fortnite.md).

---

## 7. Reversal tasks

```text
[ ] Trace CPUID collector in driver to IOCTL output buffer
[ ] Map env_worker WMI queries (strings)
[ ] Correlate REPORT_ENV_DRIFT size with field count on pin
[ ] Compare pre-ban vs post-ban telemetry field list [observed]
```

---

## 8. Cross-links

| Topic | Doc |
|-------|-----|
| Ban stickiness | [`36`](36_reports_bans_and_enforcement.md) |
| DMA physical read | [`02`](02_physical_memory_paths.md) |
| Traces | [`29`](29_fortnite_epic_eac_trace_catalog.md) §4 |

---

*Server fusion weights are not in client PE — treat as `[ext]`/`[inf]` only.*