# Notes — experiment log

Raw findings live here. **Do not commit** dumps, keys, or full offset tables — SHA256 + build id only.

**Corpus entry:** [`../docs/eac/63_help_hub_everything.md`](../docs/eac/63_help_hub_everything.md) · [`../docs/eac/74_universal_topic_atlas.md`](../docs/eac/74_universal_topic_atlas.md) · ladder [`../docs/eac/75_observation_ladder_and_session_playbook.md`](../docs/eac/75_observation_ladder_and_session_playbook.md) · evidence [`../docs/eac/68_evidence_and_notes_standards.md`](../docs/eac/68_evidence_and_notes_standards.md)

---

## Standard row

```text
Date:
TestId: FN-EAC-<E0|E1|E2|E3|S>-<FEATURE>-<buildHash8>-<nn>
Host / VM:
Windows build:
Fortnite build:
GameAssembly SHA256:
EAC deployment id (prod-fn folder):
Injection / tier:
stack_id:                      (X1|X2|I1|I2|H1 — doc 62)
cheat_driver_technique:        (none|L1|A1|A2 — doc 61)
Layer under test (internal 1–5 or external read/overlay/input):
Objective:
Setup:
Observed flags / launcher errors:
Outcome (kick / ban delay / clean):
Artifacts (paths + hashes):
Follow-up:
```

---

## Hypervisor / VM baseline row (`HvBaseline`)

For [`../docs/eac/69_ring_minus1_hypervisor_tutorial.md`](../docs/eac/69_ring_minus1_hypervisor_tutorial.md) lab — not a Fortnite ladder TestId unless combined with a feature test.

```text
Date:
Label: HvBaseline | CpuidNotes
Machine role: bare-metal lab | Hyper-V host | nested VM (describe)
tools/Get-HvPostureBaseline.ps1 → notes/pins/<date>/hv_baseline.txt attached? Y/N
CPUID leaf 1 ECX (hex):
CPUID 0x40000000 vendor string (if present):
hypervisorlaunchtype_bcd:
Hyper-V optional feature state:
VBS status (from script):
Change vs prior baseline (what toggled):
third_party_hv_driver_seen: (Y/N — see doc 70; name SHA256 if lab sample only)
microsoft_hv_stack: (Y/N — hvloader, winhv, etc.)
Tag: [observed] only unless tied to pinned EAC RE [byte]
```

---

## Internal cheat row (extra)

```text
Delivery: LoadLibrary | manual map | kernel map | ...
Offsets table id (notes filename):
Hook sites (if any):
integrity_worker kick? Y/N

See also [`../docs/eac/39_agent_workers_reversal.md`](../docs/eac/39_agent_workers_reversal.md) and IOCTL timeline [`../docs/eac/42_ioctl_to_agent_correlation.md`](../docs/eac/42_ioctl_to_agent_correlation.md).

**Full doc map:** [`../docs/eac/58_expanded_corpus_index.md`](../docs/eac/58_expanded_corpus_index.md) · **Glossary:** [`../docs/eac/50_master_glossary_and_taxonomy.md`](../docs/eac/50_master_glossary_and_taxonomy.md).
REPORT_* opcodes seen:
```

Guide: [`../docs/eac/32_internal_cheat_research_guide.md`](../docs/eac/32_internal_cheat_research_guide.md)

---

## External cheat row (extra)

```text
Broker driver hash:
Overlay class/title (if any):
Input backend:
```

Guide: [`../docs/eac/33_external_cheat_research_guide.md`](../docs/eac/33_external_cheat_research_guide.md)

---

## EAC reversal pin manifest

```text
notes/pins/<YYYY-MM-DD>/manifest.txt   # copy from notes/pins/manifest.template.txt
```

Playbook: [`../docs/eac/34_eac_reversal_master_playbook.md`](../docs/eac/34_eac_reversal_master_playbook.md)

## Pinned references

- Digest: [`../docs/eac/13_fortnite_eac_detections_digest.md`](../docs/eac/13_fortnite_eac_detections_digest.md)
- Traces: [`../docs/eac/29_fortnite_epic_eac_trace_catalog.md`](../docs/eac/29_fortnite_epic_eac_trace_catalog.md)