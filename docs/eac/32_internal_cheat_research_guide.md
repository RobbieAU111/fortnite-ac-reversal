# Internal cheat — research & development guide (Fortnite / UE / IL2CPP)

**Canonical guide** for understanding how **in-process** cheats are structured, what Fortnite’s stack looks like, and how **EAC-EOS** detects them. This is **reversal and lab architecture**, not a live-title bypass manual.

**Pair with:** [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) (feature → flags) · [`28_memory_aim_detection.md`](28_memory_aim_detection.md) (aim-specific) · [`../OFFSETS.md`](../OFFSETS.md) (offset pipeline).

**External alternative:** [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md).

**Kernel driver loading (inject-only vs kernel-assisted I1/I2, vs external brokers):** [`62_driver_loading_for_external_internal_stacks.md`](62_driver_loading_for_external_internal_stacks.md).

---

## 1. What “internal” means here

All cheat logic runs **inside** `FortniteClient-Win64-Shipping.exe` (same virtual address space as the game). That includes:

- Reading `GameAssembly.dll` / engine state via pointers (no cross-process broker).  
- **Hooks** on game or engine functions.  
- **Memory aim** (writes to control rotation or weapon traces).  
- **Internal Present** or slate draws (ESP without a second process HWND).

```
┌─────────────────────────────────────────────────────────┐
│ FortniteClient-Win64-Shipping.exe                        │
│  ├─ EOSSDK + EasyAntiCheat_EOS.dll (agent)               │
│  ├─ GameAssembly.dll (IL2CPP)                            │
│  ├─ UE4/UE5 modules (renderer, world, input)            │
│  └─ YOUR MODULE (manual-mapped or loaded — detectable)    │
└─────────────────────────────────────────────────────────┘
```

---

## 2. Prerequisites (order matters)

| Step | Topic | Doc |
|------|--------|-----|
| 1 | EAC mental model (workers, flags) | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) §2.4 |
| 2 | Injection artifacts | [`19_manual_mapper_reference.md`](19_manual_mapper_reference.md) · digest §5 · kernel vs user delivery [`62`](62_driver_loading_for_external_internal_stacks.md) §3 |
| 3 | IL2CPP offset workflow | [`../OFFSETS.md`](../OFFSETS.md) |
| 4 | Testing ladder | [`../ARCHITECTURE.md`](../ARCHITECTURE.md) §5 |
| 5 | Log experiment rows | [`../../notes/README.md`](../../notes/README.md) |

Do **not** start with offsets on a live account. Pin binaries and use a **disposable VM** until you understand `0x10` / `0x14` reporting.

---

## 3. Process entry — how code lands in the game

Each path trades convenience for a **different EAC artifact set**:

| Method | Loader visibility | Typical EAC signal |
|--------|-------------------|-------------------|
| `LoadLibrary` remote thread | PEB `Ldr` entry | rules `0x03`, `0x10` |
| Manual map (user) | No `Ldr` link | Private exec VAD, `0x10` |
| Manual map (kernel) | No `Ldr` + driver | `0x15` + `0x10` |
| Thread hijack / APC | Alien start address | `0x11` |
| Reflective loader | RWX transition | `0x10`, patterns `0x50` |
| Section map / herpaderping | TXF / CoW tricks | digest §5 #5–7 |

**Research default:** study detection on **mapped images in a lab process** that is not Fortnite before attaching to shipping.

Deep table: [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 2 · [`19_manual_mapper_reference.md`](19_manual_mapper_reference.md) §3 detection.

---

## 4. IL2CPP runtime (Fortnite)

Fortnite uses **IL2CPP** — managed types compile to native code in `GameAssembly.dll` with metadata in `global-metadata.dat`.

### 4.1 Modules to name in your pin

| Module | Role |
|--------|------|
| `FortniteClient-Win64-Shipping.exe` | EXE, EOSSDK, anti-cheat entry |
| `GameAssembly.dll` | IL2CPP game logic |
| `UE4/UE5-*.dll` | Engine (names vary by UE version) |

### 4.2 Resolution workflow (no offsets in repo)

1. Record **build id** + SHA256 of `GameAssembly.dll`.  
2. Produce `dump.cs` / `script.json` for **that build only**.  
3. Resolve `Class::Field` → native offset via metadata pipeline in [`../OFFSETS.md`](../OFFSETS.md).  
4. Store `{ key → { value, note } }` under `notes/` — **never** commit stale offsets to git.

### 4.3 API surface you will reference in research

| API family | Use |
|------------|-----|
| `il2cpp_domain_get`, `il2cpp_class_from_name` | Class lookup |
| `il2cpp_class_get_fields`, `il2cpp_field_get_offset` | Field offsets |
| `il2cpp_runtime_invoke` | Call managed methods from native shell (high hook risk) |

Prefer **direct struct reads** at resolved offsets over heavy invoke from cheat DLL — fewer hook points, still fully visible to integrity if your DLL is mapped.

### 4.4 Engine concepts (aim / ESP)

| Concept | Research role |
|---------|----------------|
| `UWorld` / level | Actor iteration |
| `APlayerController` | Local player, `ControlRotation` |
| `APlayerCameraManager` | Camera POV, FOV |
| `USkeletalMeshComponent` | Bone transforms |
| Line trace APIs | Visibility checks |

UE object layout changes every major patch — treat names as **stable ideas**, not addresses.

---

## 5. Internal feature pipeline (logical layers)

Build research prototypes in **layers** so you know which EAC worker fires when:

```
[1] Bootstrap    — attach / map, find GameAssembly base
[2] Resolve      — offsets + global pointers (GWorld, etc.)
[3] Read loop    — entities, bones, camera each tick
[4] Feature      — ESP math, aim writes, triggers
[5] Present hook — optional draw (moves pressure to 0x14)
```

| Layer | Break alone in lab? | EAC pressure |
|-------|---------------------|--------------|
| 1 | Yes — empty DLL map | `0x10` |
| 2 | Yes — read-only | `0x12` if external handle used |
| 3 | Read-only in-process | Lower until suspicious pattern |
| 4 | Memory aim | `0x1A`, server |
| 5 | Draw | `0x14`, optional `0x13` if wrong |

---

## 6. World loop (read-only research)

Pseudocode shape for **understanding**, not drop-in code:

```text
each tick:
  camera = read local PlayerController / CameraManager
  for actor in level (filtered to players):
    bones = read mesh component transforms
    if not on_screen(camera, bones.head): continue
    store for ESP or targeting
```

**Performance:** batch reads; avoid per-bone syscalls; respect page boundaries (EAC can fault on nonsense pointers in telemetry).

**Visibility:** ray trace vs. bone-only — server may know LOS even when client skips trace.

---

## 7. Hooks — when you need them

| Hook target | Feature | Detection |
|-------------|---------|-----------|
| `IDXGISwapChain::Present` | Internal ESP/menu | `0x14`, vtable integrity |
| Input stack | Block / filter input | `0x14`, `0x1A` |
| `GetViewPoint` / trace | Silent aim class | `0x14` + server |
| IL2CPP method prologue | Call original + edit | `.text` hash in game DLL if patched |

**Discipline:** trampoline in **separate RX mapping**, not RWX pool; restore bytes for A/B tests against `integrity_worker` (~2s).

---

## 8. Memory aim (internal)

Writes angles or fire direction **without** external mouse. Full detection lens: [`28_memory_aim_detection.md`](28_memory_aim_detection.md).

| Style | Writes | User sees |
|-------|--------|-----------|
| Legit snap | `ControlRotation` | Crosshair moves |
| Smooth | interpolated rotation | Smooth move |
| Silent | trace / fire vector | Crosshair may not track |

**Always assume:** `input_worker` compares pointer idle vs. view change; **server** validates hits.

External math still applies for angle error: [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) §3–5 (read path differs).

---

## 9. EAC inside your process — what runs against you

Agent: `EasyAntiCheat_EOS.dll` in the same process `[byte]`.

| Worker | Internal relevance |
|--------|-------------------|
| `scan_worker` | Module list, windows owned by suspicious PIDs |
| `integrity_worker` | `.text` hashes — game + agent + selected system DLLs |
| `input_worker` | Pointer vs. view correlation |
| `capture_worker` | Screenshots — internal ESP pixels |
| `pipe_worker` | Ships `REPORT_*` to service |

**Flag families you will hit first:** `0x10`, `0x11`, `0x14` — see [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md) §3.

**Usermode stubs:** 8× `Nt*VirtualMemory*` hooks in System32 EAC DLL — relevant if your injector uses syscalls from outside; internal direct reads still leave **VAD** evidence if injected from outside.

**Game errors:** `corrupted_memory`, `module_forbidden`, `tool_forbidden`, `violation` — local kick strings.

---

## 10. Development environments (recommended)

| Environment | Use |
|-------------|-----|
| **UE sample / older UE game** without EAC | IL2CPP / hook practice |
| **Fortnite offline / private island** | Full agent, last step |
| **Live pubs** | Avoid for development — deferred bans |

**Anti-debug:** debugging live EAC session triggers `error_debugger` / `0x17` — use dumps and trace logging instead.

---

## 11. Build & engineering hygiene

- **One build id per binary** — automate hash check at startup.  
- **Separate projects:** injector · core logic · render — so you know which layer tripped flags.  
- **No string artifacts** — ImGui window titles / class names hit rules `0x20`/`0x21` ([`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md)).  
- **Crash handling** — WER dumps in [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) leak module lists.

---

## 12. Checklist before a test row

```text
[ ] Fortnite + GameAssembly SHA256 recorded
[ ] EAC deployment folder hash under prod-fn
[ ] Injection method documented (stack I1 vs I2 — [`62`](62_driver_loading_for_external_internal_stacks.md))
[ ] Offset table version matches game SHA256
[ ] Layer under test (1–5) identified
[ ] Expected REPORT_* / flag family hypothesized
[ ] Legitimate overlays (Discord/NVIDIA) noted
[ ] Outcome: flags / kick / ban delay
```

---

## 13. Where detail lives (no duplication)

| Topic | Canonical doc |
|-------|----------------|
| Injection catalog | digest §5 · `19` |
| Manual map steps | `19` |
| Memory aim detection | `28` |
| Overlay (internal Present) | `26` §9 |
| Aim math | `21` |
| Feature × flag matrix | `31` |
| All local traces | `29` |
| Ban timing | `07` |

---

*Internal research only — violating Epic ToS on live services risks account and hardware enforcement.*