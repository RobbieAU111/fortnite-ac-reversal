# Document dependency map

**Prerequisites** between major docs (read arrows left → right). Hub: [`63_help_hub_everything.md`](63_help_hub_everything.md).

---

## 1. Core spine

```mermaid
flowchart LR
  Z[00 START_HERE] --> D[13 digest]
  D --> G[50 glossary]
  D --> ENF[36 enforcement]
  D --> PB[34 playbook]
  PB --> D01[01 driver init]
  D01 --> D03[03 IOCTL]
  D03 --> D06[06 IOCTL walk]
  D06 --> D45[45 VMP]
  D01 --> D37[37 ring0]
  D38[38 fmix/pbrules] --> D47[47 pbrules layout]
  PB --> D44[44 service]
  D44 --> D35[35 IPC]
  PB --> D39[39 workers]
  D39 --> D42[42 IOCTL timeline]
```

---

## 2. Driver load cluster

```mermaid
flowchart TB
  D61[61 techniques L/A] --> D62[62 ex/in stacks]
  D62 --> D25[25 ext matrix]
  D61 --> D60[60 traces DFIR]
  D60 --> D48[48 ErrRpt]
  D59[59 lifecycle] --> D60
  D19[19 manual map] --> D46[46 injection map]
```

---

## 3. Cheat architecture cluster

```mermaid
flowchart TB
  ARCH[ARCHITECTURE] --> D32[32 internal]
  ARCH --> D33[33 external]
  D32 --> D49[49 aim catalog]
  D49 --> D28[28 memory aim]
  D33 --> D21[21 ext aim]
  D21 --> D27[27 input integrity]
  D26[26 overlay] --> D31[31 matrix]
  D31 --> D32
  D31 --> D33
```

---

## 3b. Hypervisor cluster

```mermaid
flowchart LR
  D71[71 master compendium] --> D72[72 EAC HV RE]
  D71 --> D69[69 tutorial]
  D69[69 tutorial M0-M12] --> D20[20 VMCS EPT ref]
  D69 --> D70[70 ring0 HV bridge]
  D70 --> D37[37 EAC ring0 callbacks]
  D70 --> D61[61 cheat driver load]
  D69 --> D51[51 anti-debug HV]
  D20 --> D10[10 Part 5 economics]
  D51 --> D54[54 error_virtual]
  D31[31 E4 HV row] --> D69
```

---

## 4. Traces & bans cluster

```mermaid
flowchart LR
  D29[29 trace catalog] --> D09[09 cleaner]
  D29 --> D60
  ENF[36 enforcement] --> D07[07 taxonomy]
  D08[08 HWID] --> D52[52 layer map]
  D23[23 spoofer] --> D24[24 driver HWID]
```

---

## 5. Help meta layer (read anytime)

| Doc | Depends on nothing |
|-----|-------------------|
| [`63`](63_help_hub_everything.md) | — |
| [`74`](74_universal_topic_atlas.md) | optional 13 |
| [`73`](73_eac_binary_surface_encyclopedia.md) | 16 |
| [`64`](64_faq_and_reversal_pitfalls.md) | optional 13 |
| [`65_decision_trees.md`](65_decision_trees.md) | 63 |
| [`68_evidence_and_notes_standards.md`](68_evidence_and_notes_standards.md) | notes README |
| [`66`](66_lab_vm_checklist.md) | 17 |
| [`58`](58_expanded_corpus_index.md) | full roster |

---

## 6. Number bands (mnemonic)

| Range | Theme |
|-------|--------|
| 00–09 | Entry, kernel base, bans, traces, cleaner |
| 10–19 | Cheat tiers, aim ref, kernel ref, mapper |
| 20–29 | Hypervisor **20+69**, external matrix, overlay, **29** traces |
| 30–39 | Indices, guides, matrix, **34** playbook, workers |
| 40–49 | Launcher, IPC, VMP, errors, aim catalog |
| 50–59 | Glossary, catalogs, telemetry, errors, lifecycle |
| 60–62 | Driver load traces / techniques / stacks |
| 63–68 | **Help**, FAQ, trees, lab, map, evidence |
| 69 | Ring -1 hypervisor tutorial |
| 70 | Ring 0 HV bridge |
| 71–72 | HV master + EAC reversal |
| 73–75 | Binary encyclopedia, topic atlas, ladder |

---

## 7. Maintenance

When adding **70+**:

1. Link from [`58`](58_expanded_corpus_index.md) §2.  
2. Add row to [`63`](63_help_hub_everything.md) §1 if user-facing.  
3. Update this map if new **hard** prerequisite.

---

*Mermaid renders in GitHub / many MD viewers; ASCII fallback in [`65_decision_trees.md`](65_decision_trees.md).*