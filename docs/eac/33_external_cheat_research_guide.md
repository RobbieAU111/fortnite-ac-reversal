# External cheat — research & development guide

**Canonical guide** for **out-of-process** cheat architecture on Fortnite-class clients: broker read path, overlay, and input. Detection depth lives in linked docs — this is the **single linear path**.

**Internal alternative:** [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md).

---

## 1. Architecture

```
FortniteClient-Win64-Shipping.exe
        ▲ read (and optional write) via broker
        │
[cheat.exe] ──IOCTL──► [kernel broker.sys]
        │
        ├─► DXGI/ImGui HWND overlay (second process)
        └─► input: SendInput / mouclass / HID / kmbox
```

No code in the game process → **`0x10` inject** pressure lower; **broker**, **overlay**, and **input** pressure higher.

---

## 2. Read path

| Tier | Mechanism | Doc |
|------|-----------|-----|
| Kernel IOCTL broker | Service issues IOCTL to EAC device pattern; your driver is separate | [`25_external_cheat_driver_matrix.md`](25_external_cheat_driver_matrix.md) · [`03_ioctl_surface.md`](03_ioctl_surface.md) |
| DMA | Physical memory | [`02_physical_memory_paths.md`](02_physical_memory_paths.md) · digest §9 |
| Usermode handle | Stripped by Ob callbacks | digest §2.1 |

**Offsets:** same IL2CPP pipeline as internal — [`../OFFSETS.md`](../OFFSETS.md) — but reads go through broker with **bounded size** and validated addresses.

**Schema:** version table keyed by build id; never mix builds.

---

## 3. Overlay (ESP / menu)

Second-process **topmost layered HWND** + D3D11 — full detection: [`26_eac_overlay_detection_surfaces.md`](26_eac_overlay_detection_surfaces.md).

Workers: `scan_worker` (`0x13`) · `capture_worker` (`0x1B`).

---

## 4. Aim (external)

Math and backends: [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md).

EAC input integrity: [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md) (`input_worker`, `0x1A`, rules `0x80`).

**Not the same as memory aim:** [`28_memory_aim_detection.md`](28_memory_aim_detection.md).

---

## 5. Driver hygiene

BYOVD, manual map, signing: [`10_cheat_architectures.md`](10_cheat_architectures.md) Part 1 · [`24_driver_stack_hwid_fortnite.md`](24_driver_stack_hwid_fortnite.md).

**Driver loading × external stacks (tiers A–E, X1–X3):** [`62_driver_loading_for_external_internal_stacks.md`](62_driver_loading_for_external_internal_stacks.md) · techniques [`61`](61_driver_loading_techniques.md) · matrix [`25`](25_external_cheat_driver_matrix.md).

Launcher blocks many issues before match — keys in [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) §9.

---

## 6. Testing ladder

[`../ARCHITECTURE.md`](../ARCHITECTURE.md) §5 — external rows: broker without game → overlay lab without game → read-only Creative → features.

---

## 7. Matrix & index

- Feature → flags: [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md)  
- Navigation hub: [`30_detection_and_traces_index.md`](30_detection_and_traces_index.md)  
- Traces: [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md)