# Cheat, emulator, and spoofer — overview

Short sketches only. **Full linear guides:**

| Model | Canonical doc |
|-------|----------------|
| **Internal** (inject, IL2CPP, hooks, memory aim) | [`eac/32_internal_cheat_research_guide.md`](eac/32_internal_cheat_research_guide.md) |
| **External** (broker, overlay, input) | [`eac/33_external_cheat_research_guide.md`](eac/33_external_cheat_research_guide.md) |
| **Feature → EAC flags** | [`eac/31_cheat_feature_detection_matrix.md`](eac/31_cheat_feature_detection_matrix.md) |
| **Navigation** | [`eac/00_START_HERE.md`](eac/00_START_HERE.md) · [`eac/74_universal_topic_atlas.md`](eac/74_universal_topic_atlas.md) |

---

## 1. External cheat (summary)

```
[FortniteClient-Win64-Shipping.exe]  ← read via broker
[user-mode client] --IOCTL--> [kernel broker .sys]
        ├─ overlay HWND (ESP)
        └─ input path (mouse / HID / kmbox)
```

Detection: broker `0x15`, overlay `0x13`/`0x1B`, input `0x1A`. See guide **33**. Driver load patterns: [`eac/62_driver_loading_for_external_internal_stacks.md`](eac/62_driver_loading_for_external_internal_stacks.md).

---

## 2. Internal cheat (summary)

Code runs inside the shipping process: injection → IL2CPP resolution → read loop → features (aim, ESP via Present hook). Detection: `0x10`–`0x14`, integrity, server replay. See guide **32**. When a cheat driver is involved (kernel inject), see **62**.

Offsets: [`OFFSETS.md`](OFFSETS.md) (pipeline only; no values in repo).

---

## 3. Emulator research

- **Android emulator target** — not desktop Fortnite; document HV/brand strings separately.
- **Analysis VM** — unpack EAC user-mode; record VM detection for launcher `error_virtual`.

---

## 4. Spoofer

[`SPOOFING.md`](SPOOFING.md) · [`eac/23_spoofer_layers_fortnite_eac.md`](eac/23_spoofer_layers_fortnite_eac.md) · [`eac/24_driver_stack_hwid_fortnite.md`](eac/24_driver_stack_hwid_fortnite.md)

---

## 5. Testing ladder

Full playbook (L1–L6, Procmon, session ritual): [`eac/75_observation_ladder_and_session_playbook.md`](eac/75_observation_ladder_and_session_playbook.md).

1. Static PE map (driver, service, agent)  
2. User-mode only (no game)  
3. Kernel VM  
4. Broker / inject lab without Fortnite  
5. Creative / private island with EAC  
6. Public playlists only with logged `notes/` rows  

Record Fortnite build hash, `GameAssembly` hash, EAC `prod-fn` deployment hash every row.