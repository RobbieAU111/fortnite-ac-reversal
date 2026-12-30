# Driver loading × external / internal cheat stacks

How **kernel driver loading** (techniques **L1–L3, A1–A5** from [`61`](61_driver_loading_techniques.md)) couples to **external** vs **internal** Fortnite cheat architectures — what each stack loads, when, and what EAC sees first.

**Guides:** external [`33`](33_external_cheat_research_guide.md) · internal [`32`](32_internal_cheat_research_guide.md) · driver tiers [`25`](25_external_cheat_driver_matrix.md) · matrix [`31`](31_cheat_feature_detection_matrix.md) · overview [`../ARCHITECTURE.md`](../ARCHITECTURE.md).

**Not operational:** no BYOVD/mapper walkthroughs for live Fortnite — lab planning and reversal only.

---

## 1. Do you need a cheat driver at all?

| Cheat model | Code runs in | Game memory read | Game memory write | Typical **cheat** driver |
|-------------|--------------|------------------|-------------------|-------------------------|
| **External (E1)** | Your process | Broker / DMA | Input only (mouse) | **Often yes** (read broker) |
| **External (E0)** | Your process | `ReadProcessMemory` | Input | **No** — blocked by Ob [`37`](37_ring0_callbacks_minifilter.md) |
| **Internal (E3)** | `Shipping.exe` | In-process pointers | In-process | **No** (user inject only) |
| **Internal + kernel inject** | Shipping after driver push | In-process | In-process | **Yes** (one-shot map/inject) |
| **DMA external (E5)** | Your PC + FPGA | Physical | Usually input device | **No Windows cheat .sys** |
| **HWID spoofer (S)** | Kernel hooks | N/A | N/A | **Yes** (spoof driver, not read) |

**EAC’s own driver (L2)** always loads for Fortnite regardless of cheat model.

---

## 2. External cheats — driver loading patterns

### 2.1 Stack diagram

```text
                    ┌─────────────────────────────────┐
                    │ EasyAntiCheat_EOS.sys (L2)       │  ← Epic, every session
                    └───────────────┬─────────────────┘
                                    │ Ob strip on OpenProcess
┌──────────────────┐    IOCTL/read   │
│ FortniteClient   │◄───────────────┼─── optional CHEAT broker .sys (A1/L1)
└──────────────────┘                 │         or DMA (no .sys)
        ▲                            │
        │ ESP overlay HWND           │
┌───────┴──────────┐                 │
│ External .exe   │─────────────────┘
└──────────────────┘
```

### 2.2 External tier × load technique

| External tier | Cheat driver technique | What gets loaded | Launcher / match detection |
|---------------|------------------------|------------------|----------------------------|
| **A — user RPM** | *None* | — | Handle `0x12`; RPM fails or partial [`25`](25_external_cheat_driver_matrix.md) |
| **B — signed helper** | **L1** (vulnerable-but-signed BYOVD) | `RTCore64`-class on list briefly | `error_forbidden_driver`, `0x15`, WDAC |
| **C — minimal read broker** | **A1** or **A2** | Manual-mapped **read-only** driver, no symlink | Pool, missing file, `REPORT_DRIVERS` |
| **D — test-signed SCM** | **L1** + **A3** boot | Full SCM image | **Launcher refuse** (`error_kernel_dse`) on legit FN |
| **E — DMA** | *No cheat driver* | FPGA bus master | PCIe / VM lanes [`02`](02_physical_memory_paths.md) |

### 2.3 Why externals push driver load **A1/A2**

| Problem | Without cheat driver | With broker driver (A1) |
|---------|----------------------|-------------------------|
| Read player position | `OpenProcess` + RPM stripped | `MmCopyVirtualMemory` / CR3 walk from kernel |
| Read at rate | N/A | Must throttle — `scan_worker` ~2s [`39`](39_agent_workers_reversal.md) |
| Device handle | — | `\\.\CheatDevice` opens = extra surface |

**Load timing:** cheat driver often loaded **before** Fortnite (boot or pre-launch). EAC **L2** loads **after** launcher passes preflight — both may coexist in kernel during match.

### 2.4 External features × extra driver risk

| Feature | Driver load impact |
|---------|-------------------|
| ESP only (overlay) | **No** cheat driver required — HWND `0x13` still applies [`26`](26_eac_overlay_detection_surfaces.md) |
| ESP + radar read | **C** tier broker |
| Aim (mouse) | Input path `0x1A` + optional **C** for read |
| Aim (read-only broker + SendInput) | **C** + user input |
| Spoofer **S** + external **C** | **Two** kernel images — high `0x15` / pool exposure [`25`](25_external_cheat_driver_matrix.md) |

---

## 3. Internal cheats — driver loading patterns

### 3.1 Stack diagram

```text
FortniteClient-Win64-Shipping.exe
  ├─ EasyAntiCheat_EOS.dll (agent)
  ├─ GameAssembly.dll
  └─ YOUR mapped DLL / manual map (inject)
        ↑
        │ delivery options:
        │  (1) User injector — no cheat driver
        │  (2) Kernel driver A1 — map + thread from outside
```

### 3.2 Internal delivery × driver

| Delivery | Cheat driver? | Load technique | Primary flags |
|----------|---------------|----------------|---------------|
| `LoadLibrary` + remote thread | No | User-mode only | `0x10`, rules `0x03` [`46`](46_injection_detection_reversal_map.md) |
| User manual map (reflective) | No | User **L3**/private RX | VAD `0x10`, RWX tell |
| Kernel inject (map DLL) | **Yes A1** | BYOVD maps image into game | `0x15` then `0x10`/`0x11` |
| Kernel thread hijack | **Yes A1** | Same | `0x11` + `0x12` |
| “Driver only for read, internal DLL separate” | **Yes C + inject** | Worst of both stacks [`28`](28_memory_aim_detection.md) §17 |

**Memory aim (M1–M6)** does not require a cheat driver once code is **in-process** [`49`](49_internal_aim_methods_catalog.md) — driver was only for **delivery**.

### 3.3 Internal-only vs kernel-assisted inject

| Aspect | Internal-only inject | Kernel-assisted inject |
|--------|----------------------|-------------------------|
| Cheat driver load | None | **A1/A2** before game |
| Bypass Ob on **write** | N/A (already inside) | Driver writes from outside |
| Module list | Unknown DLL | Still unknown DLL — same `0x10` |
| Typical marketing label | “UD internal” | “kernel injector” |

EAC does **not** treat kernel-delivered internal as “safer” — you add **`0x15`** before **`0x10`**.

---

## 4. Combined stacks (market bundles)

| Stack ID | Components | Cheat driver loads | Detection order (typical) |
|----------|------------|--------------------|---------------------------|
| **X1** | External overlay + user RPM | 0 | Strip → overlay `0x13` |
| **X2** | External + **C** read broker | 1× **A1** | Launcher BYOVD → `0x15` → `0x1A` if aim |
| **X3** | External + DMA + kmbox | 0 Windows cheat .sys | DMA + `0x1A` |
| **I1** | Internal inject only | 0 | `0x10` → `0x14` / `0x1A` |
| **I2** | **A1** kernel inject + internal aim | 1× **A1** | `0x15` → `0x10` → server |
| **I3** | Internal ESP + Present hook | 0 | `0x14` + `0x13` internal |
| **H1** | **S** spoofer + **X2** external | 2× kernel (spoof + cheat) | env drift + driver list |
| **H2** | **S** + **I1** internal | 1× spoof only | Drift + inject flags |

Document **stack ID** in every `notes/` row [`25`](25_external_cheat_driver_matrix.md) §Recommended research matrix.

---

## 5. Timeline: EAC L2 vs cheat driver

```text
Boot
  │ optional: cheat A1/A2 or spoofer S loaded (BAD for launcher if forbidden)
  ▼
User starts Fortnite
  ▼
Launcher preflight ──► blocks forbidden drivers, VM, DSE, debug
  ▼
EasyAntiCheat_EOS.exe + L2 driver load (ErrRpt_LastInit*)
  ▼
Agent in game ──► scan_worker sees foreign drivers / modules
  ▼
Match ──► REPORT_* + server
  ▼
Exit ──► EAC driver unload; cheat driver may remain if not paired unload
```

**Research rule:** note whether cheat driver was loaded **before** or **after** `ErrRpt_LastInitTime` [`48`](48_errrpt_registry_reference.md).

---

## 6. Driver loading choice — detection tradeoffs (research framing)

| Goal | External | Internal |
|------|----------|----------|
| Avoid module list in **game** | Prefer **C** broker outside process | Inject unavoidable |
| Avoid kernel entirely | Overlay-only (no read) or accept RPM fail | User inject only |
| Avoid `0x1A` | Impossible if aim automates mouse | Memory aim trades for `0x14`/`0x10` |
| Avoid launcher block | No BYOVD before launch | No debug attach |
| Lowest IOCTL surface | DMA **E** or minimal **C** | No cheat driver |

There is **no** stack that avoids EAC **L2** on official Fortnite.

---

## 7. IOCTL / handle surfaces by stack

| Stack | Opens `\\.\EasyAntiCheat_EOS`? | Opens cheat `\\.\` device? | IOCTL to cheat driver from game PID? |
|-------|-------------------------------|----------------------------|--------------------------------------|
| X2 | No (game) | Broker process only | **Avoid** — fingerprint [`25`](25_external_cheat_driver_matrix.md) |
| I2 | No | Mapper tool | N/A |
| I1 | No | No | No |

EAC driver IOCTL is **service-only** [`42`](42_ioctl_to_agent_correlation.md).

---

## 8. Internal vs external — same driver, different use

One **A1**-mapped broker can support:

| Use | External | Internal |
|-----|----------|----------|
| Read game memory | Primary | Optional (often redundant after inject) |
| Write inject shell | Rare | Primary for kernel injectors |
| Spoof disk/MAC | **S** tier, not cheat | Same hooks break env coherence |

Splitting **read driver** vs **inject driver** = two loads = higher enumeration risk.

---

## 9. Lab notes template (per stack)

```text
stack_id:                 (X2 / I1 / H1 / …)
cheat_model:              external | internal | hybrid
cheat_driver_technique:   none | L1 | A1 | A2 | DMA
cheat_driver_load_time:   before_launch | after_eac_L2 | mid_match
eac_l2_errrpt_time:       (from registry)
forbidden_driver_launch:  Y/N
first_report_flag:        0x??
kick_phase:               launcher | lobby | match | deferred
fortnite_build_sha256:
eac_deployment_id:
```

---

## 10. Cross-links

| Topic | Doc |
|-------|-----|
| Technique IDs L/A | [`61_driver_loading_techniques.md`](61_driver_loading_techniques.md) |
| Load artifacts | [`60_driver_load_traces_and_forensics.md`](60_driver_load_traces_and_forensics.md) |
| External aim | [`21`](21_external_aim_methods_reference.md) · [`27`](27_aim_input_integrity_and_detection.md) |
| Internal aim | [`49`](49_internal_aim_methods_catalog.md) · [`28`](28_memory_aim_detection.md) |
| Feature matrix | [`31`](31_cheat_feature_detection_matrix.md) |

---

*Stack labels (X1, I2, …) are corpus-local for `notes/` — align with tier letters in [`25`](25_external_cheat_driver_matrix.md).*