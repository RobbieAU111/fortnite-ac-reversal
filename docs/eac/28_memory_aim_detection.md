# Memory aim (internal) — architecture and EAC detection

**Scope:** How **in-process / memory-based** aim works in UE/Fortnite-class clients, and which **EAC-EOS** layers observe it. Pair with external input aim in [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) and [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md).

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

## 9. Cross-links

| Topic | Doc |
|-------|-----|
| External math / smoothing | [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) |
| Input integrity | [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md) |
| Injection catalog | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) §5 |
| Internal cheat model | [`ARCHITECTURE.md`](../ARCHITECTURE.md) §2 |
| Manual map artifacts | [`19_manual_mapper_reference.md`](19_manual_mapper_reference.md) |

---

*GameAssembly layout and offsets rotate every build — this doc is structural, not a field map.*