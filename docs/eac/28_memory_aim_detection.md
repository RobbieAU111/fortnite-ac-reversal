# Memory aim (internal) — architecture and EAC detection

**Scope:** How **in-process / memory-based** aim works in UE/Fortnite-class clients, and which **EAC-EOS** layers observe it. **Full internal stack:** [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md). Pair with [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) and [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md).

**Not in scope:** offsets, shellcode, hook stubs, or evasion on live Fortnite.

---

## 1. Names people use

| Term | Meaning |
|------|---------|
| **Memory aim** | Adjust **view / control rotation** by **writing game memory** (or calling game code) instead of sending mouse packets |
| **Silent aim** | Bullets or traces align to target while **on-screen crosshair** may lag or stay still — server-visible mismatch risk |
| **Aimbot (internal)** | Same pipeline inside `FortniteClient-Win64-Shipping.exe` after inject or manual map |
| **External aim** | Mouse/HID path only; reads are external ([`21`](21_external_aim_methods_reference.md)) |

Memory aim is **not** “more UD than external” — it trades **input_worker / `0x1A`** pressure for **`0x10` / `0x14` / integrity** pressure and **stronger server correlation**.

---

## 2. Mental model (Unreal / Fortnite)

Fortnite ships as **UE + IL2CPP** (`GameAssembly.dll`). Aim-relevant state typically flows:

```
Player input (mouse) --> PlayerController --> Pawn rotation / camera manager
                              |
                              +--> weapon fire direction / spread compensation
```

**Memory-aim variants** (research categories, not implementation recipes):

| Variant | What mutates | User-visible camera |
|---------|----------------|---------------------|
| **View-angle write** | `ControlRotation` / camera rotation on local `PlayerController` or `PlayerCameraManager` | Moves with cheat |
| **Smooth view write** | Same, interpolated per tick | Smoothed snap |
| **Silent / magic bullet class** | Fire direction, socket transform, or trace start/end without matching control rotation | May not move crosshair |
| **Hooked `GetViewPoint` / projection** | Returns altered view to weapon code only | ESP/world-to-screen can disagree with true view |

All variants require a **stable read path** to entity/bone transforms (same as external) plus a **write path** into game structs or **execution** of game functions.

---

## 3. How code gets in-process (prerequisite artifacts)

Memory aim implies **internal** delivery:

| Delivery | EAC-relevant artifacts |
|----------|-------------------------|
| LoadLibrary + thread | PEB `Ldr`, `pbrules` `0x03` module hash |
| Manual map | Private executable VAD, no `VadImageMap`, missing module list entry [`13`](13_fortnite_eac_detections_digest.md) §5 |
| Reflective / RWX pool | RWX regions, `0x10` inject family |
| Kernel manual map + thread hijack | `0x11` thread, `0x12` handle, kernel driver `0x15` |
| Legitimate mod (rare on FN) | Signed mod still policy-banned on live |

EAC **`scan_worker`** and **`integrity_worker`** rotate through these without waiting for you to fire a shot.

---

## 4. Client detection map (EAC agent + driver)

| Layer | Mechanism | Memory-aim signal |
|-------|-----------|-------------------|
| **Module list** | `REPORT_MODULE_LIST`, rules `0x03`/`0x04` | Unknown DLL in shipping process |
| **VAD walk** | `REPORT_VAD`, IOCTL `GET_VAD` `[byte]` | Private RWX, unbacked exec, `SEC_IMAGE` anomalies |
| **Game `.text` hash** | `integrity_worker` | Patched engine or game code if hooks land in image |
| **Hooks** | Flag `0x14`, usermode `Nt*VirtualMemory*` stubs in System32 EAC DLL | Inline hooks on input, render, or trace functions |
| **Thread start** | `0x11` | Thread start outside known modules |
| **Callbacks** | `REPORT_CALLBACKS` | Unexpected thread/process notify consumers |
| **Handle** | Ob callbacks `0x12` | External tool holding game handle (for write primitives) |
| **Game errors** | `corrupted_memory`, `module_forbidden`, `violation` | Integrity failures reported to user |
| **Input worker** | `0x1A` | **Still runs** — camera can move without matching mouse deltas |
| **Screenshot** | `0x1B` | Crosshair vs. hit outcome (indirect) |

**Key point:** hiding mouse injection does **not** remove detection. Silent aim often **increases** server-side signal (§6).

---

## 5. Input vs. memory desync (`input_worker`)

External aim tries to align **mouse packets** with **angular error**. Memory aim can:

- Move view angles **without** proportional `MOUSE_INPUT_DATA`, or  
- Move mouse **and** angles (redundant, more noise).

`input_worker` correlates **pointer statistics** with **in-game aim changes** when the agent can observe both `[inf]`. Patterns include:

| Pattern | Signal |
|---------|--------|
| View delta with **zero** recent mouse counts | Non-device aim |
| View delta **inconsistent** with sensitivity curve | Synthetic steps |
| Perfect tracking while pointer idle | Classic silent-aim tell (client); server sees hits |

Compare [`27`](27_aim_input_integrity_and_detection.md) §4 — statistical rules apply to **both** architectures.

---

## 6. Server-side detection (Fortnite authority)

The server owns **hit validation**, **latency compensation**, and **replay**. Memory aim that lands shots without legitimate aim paths triggers:

| Class | Example |
|-------|---------|
| **LOS / occlusion** | Damage while server believes target not visible [`10_cheat_architectures.md`](10_cheat_architectures.md) §12 |
| **Snap timing** | Aim delta faster than tick + ping budget |
| **Spread model** | Tight grouping incompatible with weapon stats |
| **View consistency** | Replication of control rotation vs. reported shots |

Client-side “UD memory aim” claims that **only** cite kernel or mouse paths **ignore this row**.

---

## 7. Feature matrix: memory vs external

| Pressure | External mouse aim | Memory aim |
|----------|-------------------|------------|
| `0x1A` input stats | High | Medium–high (desync) |
| `0x10` / VAD / modules | Low (if no inject) | High |
| `0x14` hooks | Low external | High internal |
| Broker / DMA `0x15` | High if kernel read | High if kernel inject |
| Server replay | High | High |
| Overlay `0x13` | If ESP HWND | If ESP internal or external |

---

## 8. Research methodology

1. **Static:** list flag families in agent strings for `integrity`, `VAD`, `MODULE`, `corrupted_memory` on your pin.  
2. **Dynamic (VM):** break in on `REPORT_*` opcodes; log severity when only view writes occur (synthetic test harness, not live policy evasion).  
3. **A/B:** same targeting math via external mouse vs. internal write — compare which `REPORT_*` opcodes fire first.  
4. **Always log build hash** and CDN `pbrules` id in `notes/`.

---

## 9. UE / IL2CPP touchpoints (structural, no offsets)

Fortnite builds on Unreal Engine with **IL2CPP** (`GameAssembly.dll`). Memory aim research categories map to **engine concepts**, not static RVAs:

| Concept | Aim relevance |
|---------|----------------|
| `APlayerController::ControlRotation` | Where mouse input accumulates into view |
| `APlayerCameraManager` | Camera pose, FOV, blend targets |
| `APawn::AddControllerYawInput` / pitch | Legitimate API path cheaters mimic via calls |
| `UWorld` + level actor iteration | Finding targets (parallel to external entity loop) |
| `USkeletalMeshComponent` bone transforms | World-space aim points |
| Weapon fire / trace | `LineTraceSingle`, spread seeds, `Fire` RPC timing |

**Invocation detection:** calling game methods from a foreign module still requires **your code in-process** — same VAD/module issues as raw writes.

**IL2CPP metadata:** `il2cpp_class_get_methods`, field offsets from `global-metadata.dat` — updating every patch; stale offsets → crashes → WER dumps in [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md).

---

## 10. Aim feature decomposition vs. detection

| Feature | Memory mechanism | Primary detection |
|---------|------------------|-------------------|
| **Legit aim** | Write `ControlRotation` each tick | `0x10`, integrity, `0x1A` desync |
| **Silent aim** | Alter trace endpoints / weapon aim vector | Server LOS + `corrupted_memory` if hooks patched |
| **Aim lock** | Hard-set rotation to bone angle | Input stats + server snap |
| **Triggerbot** | Read crosshair target + `Click` / fire flag | `0x1A` time-to-shot; pixel `0x1B` if screen-based |
| **No recoil** | Patch recoil curve / compensate rotation writes | `0x1A` pattern; server recoil model |
| **Prediction** | Lead target in angle space | Server validates travel time |
| **Visibility-only** | Skip if bone not on screen | Less input signal; still inject |

---

## 11. Injection indicators × memory aim (from corpus) `[byte/inf]`

[`10_cheat_architectures.md`](10_cheat_architectures.md) Part 2 + digest §5 — each enables memory aim:

| # | Technique | Flag / signal |
|---|-----------|----------------|
| 1 | LoadLibrary | `0x10`, rules `0x03` |
| 2 | Reflective DLL | RWX VAD |
| 3 | Manual map | Unlinked image |
| 4 | Process hollowing | `.text` hash mismatch |
| 5–7 | TxF / phantom DLL tricks | Section hash anomalies |
| 8 | Early-bird APC | APC queue inspection |
| 9 | Atom bombing | Global atom + APC |
| 10 | COM hijack | Registry callback |
| 11 | Shadow mapping | Cross-proc section map |
| 12 | Thread hijack | `0x11`, RIP outside module |
| 13 | Ghost writing | ROP context |
| 14 | Mapped file inject | Exec VAD not `SEC_IMAGE` |

**Transient R/W→X:** region writable at T, executable at T+2s — unpackers and **JIT trampolines** for hooks.

---

## 12. `integrity_worker` behavior (timing)

~**2s jittered** passes `[byte]`:

- Agent **self-hash** + **game module `.text`** (and selected PE sections) vs. baked baselines  
- Mismatch → `REPORT_FLAG` / `corrupted_memory` / kick lane  
- Inline hook in **shipping.exe** or `GameAssembly.dll` changes bytes → detected on next pass unless sophisticated restore (which itself is hook-shaped)

Memory aim that **only** writes to **data** sections (player structs in heap) may evade **code** hash until game updates — but **VAD** and **behavior** lanes remain.

---

## 13. Usermode `Nt*` hooks (EAC drop-in DLL)

Corpus: **8× `Nt*VirtualMemory*`** stubs in `eac_usermode_*.dll` under System32 — inline hook on loader path `[byte]` digest §5.

Implications for memory aim:

- `NtWriteVirtualMemory` / `NtReadVirtualMemory` from **external** tools into game may be watched  
- **Internal** writes use direct pointers — no syscall — but **who allocated the writer** still shows in module/VAD scans  
- Dual-mode cheats that syscall from injected DLL hit **both**

---

## 14. Kernel driver role (not “silent” for kernel cheats)

`EasyAntiCheat_EOS.sys` `[byte]`:

| Subsystem | Memory-aim angle |
|-----------|------------------|
| Ob callbacks | Blocks external handle writes into game |
| Load image | Flags unsigned/injected images |
| IOCTL `READ_MEM` / `GET_VAD` | Service inspects game layout from kernel |
| Integrity on **drivers** | Catches brokering driver used to inject |

Kernel **inject + memory aim** stacks broker detection (`0x15`) **and** internal flags.

---

## 15. Anti-debug × development trace

Digest §5: **11 continuous** anti-debug probes (PEB, `NtQIP`, HW breakpoints, RDTSC, kernel debugger, `ThreadHideFromDebugger`, DRx in kernel on game threads, …).

Debugging memory aim on a live EAC session **changes** the environment → `error_debugger` / in-game violation. Use **dumped** sessions or offline UE target for hook development.

---

## 16. `game_error` and user-visible outcomes

Local strings (not exhaustive): `corrupted_memory`, `module_forbidden`, `tool_forbidden`, `violation`.

These are **client adjudication** steps — often immediate kick; may still ship `REPORT_*` before exit for backend scoring.

---

## 17. Combined stacks (common market bundles)

| Stack | Detection order (typical) |
|-------|---------------------------|
| Kernel read + external mouse | `0x15` → `0x1A` |
| Kernel inject + memory aim | `0x15` → `0x10` → server |
| Internal + overlay HWND | `0x10` → `0x13` → `0x1B` |
| DMA read + kmbox mouse | DMA PCIe → `0x1A` ML |
| Internal silent + no overlay | `0x10`/`0x14` → server LOS |

Plan research pins per **stack row**, not per feature toggle.

---

## 18. Measurement checklist (memory aim row)

| Metric | Tooling |
|--------|---------|
| First `REPORT_MODULE_LIST` delta | Agent trace / ETW if available |
| Time to `REPORT_VAD` flag | Stopwatch vs. inject |
| Game `.text` hash fail delay | ~integrity_worker period |
| WER dump created? | `Saved\Crashes` |
| `input_worker` flag without mouse move | Reproduce in Creative |
| Server ban delay | 7–30d wave `[inf]` |

---

## 19. Cross-links

| Topic | Doc |
|-------|-----|
| External math / smoothing | [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) |
| Input integrity | [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md) |
| Injection catalog | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) §5 |
| Internal cheat model | [`ARCHITECTURE.md`](../ARCHITECTURE.md) §2 |
| Manual map artifacts | [`19_manual_mapper_reference.md`](19_manual_mapper_reference.md) |
| Overlay + capture | [`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md) |
| Fortnite traces (dumps, logs) | [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) |
| Injection table | [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 2 |

---

*GameAssembly layout and offsets rotate every build — this doc is structural, not a field map.*