# Master index — aim, overlay, memory, and Fortnite traces

One-page routing for the expanded Dec 2026 corpus. Read [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) first for the full pipeline mental model.

---

## 1. Aim (all architectures)

| Doc | Contents |
|-----|----------|
| [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md) | W2S math, smoothing, input backends (`SendInput` → mouclass → HID) |
| [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md) | `input_worker`, `0x1A`, `REPORT_INPUT_STATS`, UD checklist |
| [`28_memory_aim_detection.md`](28_memory_aim_detection.md) | Internal/silent aim, UE touchpoints, injection × integrity |

**EAC flag families:** `0x1A` input · `0x10` inject/VAD · `0x14` hooks · `0x80` HID drivers · server replay (non-flag).

---

## 2. Overlay / ESP drawing

| Doc | Contents |
|-----|----------|
| [`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md) | `0x13` HWND, `0x1B` capture, rules `0x20`/`0x21`, D3D11 external vs internal Present |

**Workers:** `scan_worker` (~2s) · `capture_worker` (gated).

---

## 3. Traces (local Fortnite + Epic + EAC)

| Doc | Contents |
|-----|----------|
| [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) | **Master** paths, registry, logs, `prod-fn`, launch timeline, launcher errors, DFIR |
| [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) | Cleaner inventory, community ban notes, Parts 5–8 |
| [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md) | Live HWID collectors (what cleaning logs does **not** fix) |

---

## 4. Supporting layers

| Doc | Contents |
|-----|----------|
| [`10_cheat_architectures.md`](10_cheat_architectures.md) | DMA, GPU, kmbox, launcher errors, injection indicators |
| [`25_external_cheat_driver_matrix.md`](25_external_cheat_driver_matrix.md) | Broker driver vs EAC IOCTL surface |
| [`23_spoofer_layers_fortnite_eac.md`](23_spoofer_layers_fortnite_eac.md) | `env_worker` drift vs spoof |
| [`07_ban_taxonomy.md`](07_ban_taxonomy.md) | EOS reason codes, scopes, deferred bans |

---

## 5. Suggested reading order by task

**Reversing EAC overlay rules:** 13 §2.4 → 26 → pull `pbrules` `0x20`/`0x21` on pin.

**Reversing input stats:** 13 §2.4 → 27 → 21 §4–5.

**Internal/memory aim:** ARCHITECTURE §2 → 28 → 19 manual map → 10 Part 2.

**DFIR / “what’s on disk”:** 29 → 09 → 08 (if HWID question).

**External cheat full stack:** ARCHITECTURE §1 → 25 → 26 + 27.

---

## 6. Worker × flag quick reference `[byte]`

| Worker | Period | Flag high-byte |
|--------|--------|----------------|
| scan_worker | ~2s | `0x10`–`0x13`, `0x16` |
| integrity_worker | ~2s | `0x14`, game text |
| env_worker | ~30s | `0x1C` |
| input_worker | continuous | `0x1A` |
| capture_worker | gated | `0x1B` |

---

*Index only — all handler names and paths must be re-verified on your pinned build.*