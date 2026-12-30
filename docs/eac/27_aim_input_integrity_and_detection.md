# Aim methods, input integrity, and what “UD” actually means on EAC

**Scope:** Detection and measurement lens for **aim-assist / automated pointer movement** against Fortnite EAC-EOS. Math and control-loop reference lives in [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md); this doc explains **where signal is born**, why swapping input backends rarely yields durable “undetected” behavior, and how to run **isolated research** without treating vendor claims as fact.

**Not in scope:** step-by-step instructions to evade `input_worker`, kernel mouse injection, kmbox firmware, or server-side aim models on the live title.

---

## 1. Split the problem

“Aim” in external cheats is two coupled pipelines:

```
[read path]  camera + bones + entities  ----\
                                              +--> angular error --> smoothed deltas
[input path] mouse/HID/controller reports ---/
```

EAC observes **both**, plus **server replay** Fortnite already has:

| Observer | Sees |
|----------|------|
| `input_worker` (agent) | Pointer stream statistics, timing, device identity hints `[byte]` |
| `REPORT_INPUT_STATS` | Batched features to service / backend `[byte]` |
| Flag family **`0x1A`** | Input / macro integrity `[byte]` digest §2.4 |
| rules.bin **`0x80`** | Known **aimbot HID / mouse driver** names `[byte]` digest §2.5 |
| Kernel driver | Loads of forbidden mouse/filter drivers, handle opens to game |
| Epic game server | Aim snap vs. latency, LOS, recoil model — independent of client hook depth [`10_cheat_architectures.md`](10_cheat_architectures.md) §12 |

**Undetected (“UD”) is not a property of one API** (`SendInput` vs. `mouclass` vs. USB gadget). It is a **compound claim** over all rows in the table for a **pinned build** and your **play pattern**. Any guide that only discusses the input backend is incomplete.

---

## 2. Client-side input pipeline (EAC agent)

From digest §2.4:

| Worker | Period | Role |
|--------|--------|------|
| **`input_worker`** | continuous | Mouse/keyboard **statistics** — macro integrity, distributional anomalies `[byte]` |
| **`scan_worker`** | ~2s | Process/module/window rotation — catches **aimbot drivers** in memory |
| **`integrity_worker`** | ~2s | Hashes — less about aim directly unless hooking input APIs in-game |

**Opcodes:** `REPORT_INPUT_STATS` among `REPORT_*` family `[byte]`.

**rules `0x80`:** HID / mouse-class driver blocklist oriented toward public aimbot hardware/drivers `[byte]`. Pair with launcher `error_forbidden_driver` / `error_game_security_violation` paths.

---

## 3. Input backends vs. detection surface

See comparison table in [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) §4.2. Summary for **Fortnite EAC research planning**:

| Backend | Hides `LLMHF_INJECTED`? | Leaves different artifact |
|---------|-------------------------|---------------------------|
| `SendInput` / `mouse_event` | No (hooks see injected) | Desktop session tool; easy to correlate timing |
| Low-level hook synthesis | No | Hook chain introspection `0x14` if in wrong process |
| Kernel `mouclass` write | Often yes at flag level | **Driver** `0x15`, signing, callback dump IOCTL, rules `0x80` |
| Virtual HID / USB gadget | Device looks “real” | Enumeration timing, descriptor mismatch, rules `0x80`, vid/pid reputation |
| Hardware kmbox / serial bridge | Game PC sees “normal” mouse | **Input statistics** + human-model ML on server/client [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 10 |

**Research takeaway:** moving down the stack trades **user-mode injected flags** for **kernel or hardware footprints**. EAC’s Fortnite deployment pressures **both** tiers simultaneously on many accounts.

---

## 4. Statistical signals (why smoothing ≠ UD)

`input_worker` cares about **distributions**, not only APIs:

| Pattern | Typical signal |
|---------|----------------|
| Fixed cadence deltas | Macro-like constant Δt [`21`](21_external_aim_methods_reference.md) §4.4 |
| Zero jitter snap | Impossible wrist acceleration spectrum |
| Perfect recoil compensation | Repeatable vertical pattern vs. weapon fire events |
| Reaction time floor | Movement starts &lt; human median after target exposure |
| Flick-then-stop exactness | Residual angle == 0 every engagement |
| Occluded tracking | Server knows LOS; client still aims [`10_cheat_architectures.md`](10_cheat_architectures.md) §12 |

Smoothing, caps, and delay (`21` §5) change **how the signal looks**, not **whether** correlation exists. They are control-theory choices for **human-like motion studies**, not a guarantee against `REPORT_INPUT_STATS` or backend models.

---

## 5. Read–aim coupling (external-specific)

Even with a “clean” input device, external aim **correlates reads with motion**:

1. Broker IOCTL or DMA read burst on entity array  
2. Within one frame time, pointer delta aligns with angular error to a bone  
3. Repeat across kills with sub-ms regularity  

Kernel sees handle/physical-memory patterns (`0x12`, DMA § in digest §9). User-mode sees nothing of the read — but **input still reacts**.

**Isolation principle:** in research, decouple experiments:

| Experiment | Vary | Hold constant |
|------------|------|----------------|
| A | Input backend only | No game reads (move mouse in notepad) |
| B | Read path only | No automation (benchmark read IOCTL rate) |
| C | Full loop | Offline aim trainer or sanctioned test harness |

Only **C** belongs on a live Fortnite row — and should be last on the ladder.

---

## 6. Internal vs. external aim detection

| Model | Client sees | Primary flags |
|-------|-------------|---------------|
| **External** | Foreign process + broker + optional overlay | `0x1A`, `0x15`, `0x13`, handle strip |
| **Internal / memory aim** | In-process view angles / weapon hooks | `0x10`, `0x14`, `integrity_worker`, server LOS |

Internal aim can avoid **injected mouse** entirely (silent aim) — but trades for **memory integrity** and **server-side** stat checks. There is no free lane.

**Deep dive (memory writes, silent aim, VAD):** [`28_memory_aim_detection.md`](28_memory_aim_detection.md).

---

## 7. Research ladder for input-path claims

Use this when evaluating a vendor “UD aim method” or your own prototype — **same structure as [`ARCHITECTURE.md`](../ARCHITECTURE.md) §5**, specialized for input.

1. **Desktop sandbox** — Emit deltas from your control loop into a logger; compute autocorrelation, jerk, snap rate. No game.  
2. **Game not running** — Tool attached; verify no `EasyAntiCheat_EOS` hooks your test app.  
3. **Creative / private island** — Minimal players; full EAC; record `REPORT_*` if instrumented.  
4. **Public playlists** — Only after 1–3 documented; expect deferred bans to dominate [`07_ban_taxonomy.md`](07_ban_taxonomy.md).

Per row record: backend type, smoothing params, **`0x1A` / `0x80` flags**, kick timing, session count before enforcement.

---

## 8. Control-loop hygiene (measurement-friendly)

These items from [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) are listed for **repeatable instrumentation**, not evasion:

- **Fail closed** on bad camera reads (§10).  
- **Per-tick caps** and proportional smoothing (§5) — document distributions you produce.  
- **Sticky target** logic — reduces oscillation artifacts that are easy to fingerprint in replay.  
- **Single update per frame** — align with measured game tick / frame pacer.  
- **Swappable backend** — same controller code paths so A/B tests isolate the driver layer.

Publish **histograms** (Δangle vs. time, counts per tick) in `notes/`, not vague “feels legit.”

---

## 9. Overlay + aim together

Menus (FOV slider, bone selection) increase **`0x13` / `0x1B`** pressure [`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md). Pixel-based trigger bots tie **input** to **frame capture** [`10_cheat_architectures.md`](10_cheat_architectures.md) §12.

Feature matrix for research planning:

| Feature combo | Client flags (typical) |
|---------------|------------------------|
| Aim only, no draw | `0x1A`, broker `0x15` |
| ESP + aim | `0x13`, `0x1B`, `0x1A` |
| Trigger + colored ESP | `0x1B` ML + `0x1A` timing |

---

## 10. `REPORT_INPUT_STATS` — what gets batched `[inf]`

The agent runs **`input_worker`** continuously and periodically ships **`REPORT_INPUT_STATS`** over EACP `[byte]`. Treat these as **feature classes**, not public field names:

| Feature class | Intent |
|---------------|--------|
| Event timing | Delta between pointer events vs. frame boundaries |
| Magnitude distribution | Counts per tick, variance, max run length |
| Device identity | Handle to mouse / keyboard / raw input device |
| Injected vs. hardware ratio | When low-level path exposes `LLMHF_INJECTED` |
| Macro periodicity | FFT-like repetition in recoil compensation |
| Cross-session baseline | Drift from account’s historical human model `[inf]` |

Backend may score **sessions** without immediate kick — aligns with **deferred ban waves** [`07_ban_taxonomy.md`](07_ban_taxonomy.md).

---

## 11. Sensitivity and DPI (why your math can betray you)

Fortnite applies **mouse sensitivity**, **ADS multipliers**, and **raw input** settings. External aim that uses **wrong `counts_per_deg`** produces:

- Overshoot / oscillation → high-frequency flip-flop in deltas  
- Constant undershoot → sustained micro-corrections toward target  

Both look **non-human** in `0x1A` stats even when `LLMHF_INJECTED` is absent (kernel mouse path).

Record in test rows: in-game sens, targeting sens, raw input on/off, pointer precision off (Windows).

---

## 12. Controller / aim assist confusion

Fortnite **controller aim assist** is legitimate game code. Cheats that emulate **XInput** or virtual gamepads compete with:

- rules `0x80` driver list  
- device arrival timing (post-boot plug)  
- statistical assist radius vs. human stick noise  

Separate research track from mouse memory aim — [`28_memory_aim_detection.md`](28_memory_aim_detection.md) §10 trigger row.

---

## 13. Three aim architectures — one table

| | External mouse | Memory angle write | Silent / trace |
|---|----------------|-------------------|----------------|
| Read path | Broker/DMA | In-process or broker | Same |
| Write path | `SendInput` / HID / mouclass | `ControlRotation` etc. | Weapon trace |
| `input_worker` | Primary | Desync primary | Secondary |
| `integrity_worker` | Low | High | High |
| Server | Yes | Yes | **Highest** |
| Overlay | Optional HWND | Optional | Rare |

---

## 14. Checklist before trusting “UD aim” marketing

| Question | If “no”, treat claim as unproven |
|----------|----------------------------------|
| Pinned EAC CDN id + date? | |
| Isolated backend test (§7 step 1–2)? | |
| Reported `0x1A` / driver `0x80` flags? | |
| Session count &gt; 1 with same HWID? | |
| Server-side stat review (replay)? | |
| Separated read-path noise from input? | |

---

## 15. Cross-links

| Topic | Doc |
|-------|-----|
| Math, smoothing, backends | [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) |
| Memory / internal aim | [`28_memory_aim_detection.md`](28_memory_aim_detection.md) |
| kmbox / second PC | [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 10 |
| Driver broker matrix | [`25_external_cheat_driver_matrix.md`](25_external_cheat_driver_matrix.md) |
| Full digest | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) §2.4, §9 |
| Overlays | [`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md) |

---

*Input models and `pbrules` section `0x80` rotate on CDN — re-derive on each pin; deferred bans hide causality for weeks [`07_ban_taxonomy.md`](07_ban_taxonomy.md).*