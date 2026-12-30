# Notes — experiment log

Raw findings live here. **Do not commit** dumps, keys, or full offset tables — SHA256 + build id only.

**Corpus entry:** [`../docs/eac/00_START_HERE.md`](../docs/eac/00_START_HERE.md)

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
Layer under test (internal 1–5 or external read/overlay/input):
Objective:
Setup:
Observed flags / launcher errors:
Outcome (kick / ban delay / clean):
Artifacts (paths + hashes):
Follow-up:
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
notes/pins/<YYYY-MM-DD>/manifest.txt   # SHA256 per PE + deployment-id
```

Playbook: [`../docs/eac/34_eac_reversal_master_playbook.md`](../docs/eac/34_eac_reversal_master_playbook.md)

## Pinned references

- Digest: [`../docs/eac/13_fortnite_eac_detections_digest.md`](../docs/eac/13_fortnite_eac_detections_digest.md)
- Traces: [`../docs/eac/29_fortnite_epic_eac_trace_catalog.md`](../docs/eac/29_fortnite_epic_eac_trace_catalog.md)