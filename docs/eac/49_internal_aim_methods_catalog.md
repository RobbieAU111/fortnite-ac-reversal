# Internal aim methods — catalog (research)

**Scope:** Named **in-process** aim techniques for UE / Fortnite-class (IL2CPP) clients and how they map to EAC signals. **Not** offsets, hooks, or live-Fortnite implementation steps.

**Deep dives:** [`28_memory_aim_detection.md`](28_memory_aim_detection.md) · [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md) · input/server [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md) · matrix [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md)

**External** (mouse/HID only): [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md)

---

## 1. Definition

| Term | Write path |
|------|------------|
| **Internal / memory aim** | Changes **view**, **weapon direction**, or **trace** inside `FortniteClient-Win64-Shipping.exe` (after inject/manual map) |
| **Not internal** | Kernel/DMA **read** + **external mouse** — no in-process aim write |

`pbrules` type **`0x80`** targets **aimbot HID / mouse filter drivers** (external class), not memory aim itself [`38_fmix_dispatch_and_pbrules.md`](38_fmix_dispatch_and_pbrules.md).

---

## 2. Write-path methods (core)

| ID | Method | What changes | Crosshair / camera | Primary EAC / server |
|----|--------|--------------|--------------------|-------------------------|
| **M1** | **View-angle write** | `APlayerController::ControlRotation` (or equivalent) | Moves with aim | `0x10`, `0x1A` desync, integrity |
| **M2** | **Smooth view write** | Same as M1, interpolated per tick | Smooth move | Same + human-like timing still scorable |
| **M3** | **Camera manager write** | `APlayerCameraManager` pose / blend / FOV | Camera follows | `0x10`, `0x14` if hooked |
| **M4** | **Engine input API call** | `APawn::AddControllerYawInput` / pitch (call game code) | Usually moves view | Inject/VAD (`0x10`); not “external mouse” |
| **M5** | **Silent / trace aim** | Weapon **fire direction**, socket transform, or **trace start/end** without matching control rotation | May **not** track crosshair | **Server LOS** highest; `0x14` if hooks in `.text` |
| **M6** | **`GetViewPoint` / projection hook** | Weapon/trace code sees **fake view**; renderer may differ | World-to-screen vs. shots **desync** | `0x14` hook + server inconsistency |
| **M7** | **Spread / recoil compensation** | Patches or writes recoil curve, compensates rotation each shot | Visible pull-down | `0x1A` macro patterns; server spread model |
| **M8** | **Aim lock** | Hard-set rotation to bone world angle each frame | Snap or smooth | `0x1A` + server snap timing |
| **M9** | **Prediction** | Lead target in angle space before write (M1/M5) | N/A | Server travel-time validation |
| **M10** | **Triggerbot (internal)** | Read “under crosshair” target; set fire / click in-game | No aim move required | `0x1A` time-to-shot; optional `0x1B` if pixel path |

Source tables: [`28`](28_memory_aim_detection.md) §2, §10 · [`32`](32_internal_cheat_research_guide.md) §7–8 · [`27`](27_aim_input_integrity_and_detection.md) §13.

---

## 3. How the write is applied (mechanism layer)

| Mechanism | Notes | Detection emphasis |
|-----------|--------|---------------------|
| **Raw pointer write** | Heap/data structs (player, weapon) | May skip **game `.text`** hash briefly; **VAD** + behavior remain |
| **IL2CPP / native call** | Invoke compiled game methods from foreign module | Still requires **in-process** code → `0x10` |
| **Inline hook / trampoline** | Redirect trace, input, or Present | `integrity_worker` **~2s** on `.text` → `0x14` |
| **JIT / RWX trampoline** | Separate executable mapping | RWX VAD, `0x10` reflective class |

Injection prerequisites: [`46_injection_detection_reversal_map.md`](46_injection_detection_reversal_map.md).

---

## 4. Read path (shared with external)

Internal aim still needs **targets** each tick:

| Data | UE concept |
|------|------------|
| Camera | `PlayerController` / `PlayerCameraManager` |
| Actors | `UWorld` level iteration |
| Bones | `USkeletalMeshComponent` transforms |
| Visibility | Client ray trace (server may disagree) |
| Fire timing | Weapon `Fire` / RPC cadence |

Loop shape: [`32`](32_internal_cheat_research_guide.md) §6. Math (angles, W2S): [`21`](21_external_aim_methods_reference.md) §3–5 — **read** may still use broker until fully in-process.

---

## 5. Method × EAC worker (quick)

| Worker | Sees internal aim via |
|--------|------------------------|
| `scan_worker` | Unknown modules, suspicious windows |
| `integrity_worker` | Hooked `.text` in game / `GameAssembly.dll` |
| `input_worker` | View delta **without** mouse counts (`0x1A`) |
| `capture_worker` | Crosshair vs. outcome (`0x1B`) indirect |
| Driver (via service) | `REPORT_VAD`, external handle strip |

Flag families: **`0x10`** module/VAD · **`0x11`** thread · **`0x14`** integrity/hook · **`0x1A`** input · plus **server** replay [`36`](36_reports_bans_and_enforcement.md).

---

## 6. Internal vs external (one row per architecture)

| | External mouse | Internal (M1–M4) | Silent (M5–M6) |
|---|----------------|------------------|----------------|
| Write | HID / `SendInput` / driver | Memory / calls | Trace / hook |
| `0x1A` | Primary | Desync primary | Lower mouse signal |
| `0x10`/`0x14` | If inject for ESP | High | High |
| Server | Yes | Yes | **Highest** |

Full table: [`27`](27_aim_input_integrity_and_detection.md) §13.

---

## 7. Common bundled stacks (market labels)

| Label | Usually means | Detection order (typical) |
|-------|---------------|---------------------------|
| **Internal legit** | M1 or M2 | `0x10` → `0x1A` → server |
| **Internal silent** | M5 ± M6 | `0x14` / `0x10` → server LOS |
| **Kernel + internal** | Kernel inject + M1/M5 | `0x15` → `0x10` |
| **DMA + mouse** | **Not** internal — external read | DMA + `0x1A` |

[`28`](28_memory_aim_detection.md) §17.

---

## 8. Research ladder (Fortnite + full EAC)

1. UE sample / no EAC — IL2CPP + angle math only  
2. Offline / private island — full agent  
3. Document `REPORT_*` / `0x1A` with **A/B**: same math external vs M1  

[`00_START_HERE.md`](00_START_HERE.md) §6 · [`27`](27_aim_input_integrity_and_detection.md) §7.

---

## 9. What this repo does **not** contain

- Live **Fortnite offsets** or `GameAssembly` RVAs (see `docs/OFFSETS.md` → [`32`](32_internal_cheat_research_guide.md) §4)  
- Hook bytes or injectors for production use  
- Evasion recipes for `input_worker` or server replay  

Pin build + deployment id for any lab row [`41_reversal_research_backlog.md`](41_reversal_research_backlog.md).

---

*Catalog is taxonomy for reversal and controlled lab notes — methods are public game-hacking concepts mapped to corpus detection tags.*