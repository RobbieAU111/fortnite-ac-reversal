# Decision trees — which doc / action next

Companion to [`63_help_hub_everything.md`](63_help_hub_everything.md). Follow branches; leaf = doc or `notes/` action.

---

## 1. Top-level goal

```text
What are you doing?
├─ Reverse EAC binaries ──────────────► §2
├─ Map cheat feature → detection ─────► §3
├─ DFIR / traces on a PC ─────────────► §4
├─ Understand ban / kick ─────────────► §5
├─ Driver load / external vs internal ► §6
├─ Learn / reverse hypervisor (ring -1) ► §9
└─ Lost / need full map of corpus ► §10
```

---

## 2. Reverse EAC binaries

```text
Which binary?
├─ EasyAntiCheat_EOS.sys
│   ├─ First time? → 01 → 03 → 06 → 37 → 38
│   ├─ IOCTL confusing? → 45 + Procmon (service)
│   └─ Load/unload? → 59 + 60 + Audit-DriverLoadTraces.ps1
├─ EasyAntiCheat_EOS.exe → 44 → 35 → 53
├─ EasyAntiCheat_EOS.dll → 39 → 57 → 42
├─ Launcher / EAC wrapper → 40 → 54
└─ Shipping.exe (EOS only) → 43

Have SHA256 in notes/pins/?  NO → 34 §2 manifest first
```

---

## 3. Cheat feature → detection

```text
Feature?
├─ External aim → 21 → 27 → 25 (tier) → 62 stack X2/X3
├─ Internal / memory aim → 49 → 28 → 32 → stack I1/I2
├─ Overlay / ESP → 26 → 31 row overlay
├─ Inject / manual map → 46 → 19
├─ Kernel cheat driver → 61 → 10 Part 1 → 25
├─ DMA → 02 → 10 → stack X3
└─ Spoofer only → 23 → 24 → stack S / H1

Ready for live FN? → ARCHITECTURE §5 ladder — step 5+ only with notes row
```

---

## 4. DFIR / traces

```text
Question?
├─ "Did Fortnite/EAC run?" → 29 §10 timeline + Prefetch/Amcache in 09
├─ "Last driver load?" → 48 ErrRpt + 60 + Audit script
├─ "All paths to grep" → 29 full catalog
├─ "Cleaner scope" → 09 Parts 2–3 (know limits vs HWID)
└─ "Network to Epic" → 29 §5 SRUM + 53 endpoints
```

---

## 5. Ban / kick

```text
Symptom?
├─ Cannot start game → 54 launcher_error key → 40 probe class
├─ Kicked mid-match → 36 §2–3 + 07 EOS reason (if visible)
├─ Login banned days later → 36 deferred + 56 inference
├─ Alt account banned same PC → 08 HWID scope [ext]
└─ PartyKickPlayerCheating only → 07 observed telemetry ≠ full AC event

Looking for local ban file? → STOP — 36 §8
```

---

## 6. Driver load × cheat model

```text
Cheat model?
├─ External
│   ├─ Need game memory read? NO → overlay X1 (26)
│   ├─ Need read? YES → broker required? → 62 §2 → 61 A1/L1
│   └─ DMA? → 02, no Windows cheat .sys
├─ Internal
│   ├─ User inject only → 32, 46, stack I1
│   └─ Kernel inject → 61 A1 + 32, stack I2
└─ Spoofer + cheat → 62 H1/H2 (avoid unless researching double-load)

EAC L2 always loads for FN — separate from cheat driver (61 §2)
```

---

## 7. Hypervisor / VM (ring -1)

```text
Goal?
├─ HV encyclopedia (TLFS, exits, EAC pipeline) → 71
├─ Reverse EAC HV/VM on a pin → 72 + 41 R15–R24
├─ Learn VMX/SVM + EPT concepts → 69 §3–§9 → 20 code shapes
├─ “Ring 0 hypervisor” / HV .sys vs root → 70 → 37 + 61
├─ Map EAC launcher block (VMware) → 54 error_virtual → 51 §4 → 66 lab VM
├─ Map in-game virtual flag → 57 0x18 → 13 digest HV row
├─ Reverse driver CPUID/vmcall path → 69 §14 → 06 + 37 on pinned .sys
├─ Cheat tier E4 economics (page split) → 10 Part 5 → 31 E4 row
├─ Posture baseline (Hyper-V/VBS) → Get-HvPostureBaseline.ps1 → notes HvBaseline
└─ DMA FPGA (NOT VMX) → 25 §DMA → 02 — do not use 69

Building lab HV on FN machine? → STOP — offline hardware only (69 §17)
```

---

## 8. Corpus navigation (“everything”)

```text
Need?
├─ Route one goal → 63 §1 or §4 symptom table
├─ Every topic lane (tables) → 74
├─ Per-PE strings/IOCTL/backlog → 73
├─ Live test steps L1–L6 → 75
├─ Numbered list 00–75 → 58 §2
├─ FAQ / pitfalls → 64
└─ Graph prereqs → 67
```

---

## 9. Evidence quality fork

```text
Claim source?
├─ Carved from my vaulted PE → tag [byte] + SHA256 in notes
├─ My lab run → [observed] + TestId row
├─ Structural guess → [inf] — do not promote to [byte] without pin
└─ Epic public API / policy → [ext] — cite 07 / docs

Publishing? → 68_evidence_and_notes_standards.md
```

---

## 10. Cross-links

| Topic | Doc |
|-------|-----|
| Evidence rules | [`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md) |
| Doc graph | [`67_document_dependency_map.md`](67_document_dependency_map.md) |
| FAQ | [`64_faq_and_reversal_pitfalls.md`](64_faq_and_reversal_pitfalls.md) |

---

*Trees are navigation only — ground truth stays in pinned `notes/`.*