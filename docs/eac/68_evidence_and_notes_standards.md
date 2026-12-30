# Evidence tags & `notes/` standards

How to record findings so the corpus stays trustworthy. Template: [`../../notes/README.md`](../../notes/README.md).

---

## 1. Tags (required on new claims)

| Tag | When |
|-----|------|
| `[byte]` | Reproduced from **your** vaulted PE/registry at stated SHA256 |
| `[observed]` | Your lab capture (kick time, flag id, registry readout) |
| `[inf]` | Reasonable structure; **not** re-proven on your pin |
| `[ext]` | Epic/EOS public API, policy, or third-party with URL in [`22`](22_source_cross_reference.md) |

**Forbidden:** tag `[byte]` from another person’s dump without matching SHA256 on your vault copy.

---

## 2. Minimum metadata (every pin)

```text
date:
fortnite_shipping_sha256:
gameassembly_sha256:          (if internal research)
easyanticheat_sys_sha256:
easyanticheat_exe_sha256:
easyanticheat_dll_sha256:
launcher_eac_eos_sha256:
prod_fn_deployment_id:
pbrules_sha256:               (optional)
windows_build:
```

Store under `notes/pins/<YYYY-MM-DD>/manifest.txt` [`34`](34_eac_reversal_master_playbook.md) §2.

---

## 3. TestId convention

```text
FN-EAC-<tier>-<feature>-<buildHash8>-<nn>

tier: E0|E1|E2|E3|E5|S  (see 31 / ARCHITECTURE)
feature: AIM|ESP|INJ|DRV|REV|DFIR|...
buildHash8: first 8 hex of shipping SHA256
nn: sequential 01, 02, …
```

Add **stack_id** from [`62`](62_driver_loading_for_external_internal_stacks.md) when cheat-related: `X2`, `I1`, etc.

---

## 4. What to commit vs keep local

| OK in git | Keep local only |
|-----------|-----------------|
| Doc prose with tags | Full PEs, decrypted `pbrules` |
| SHA256, counts, RVA **on pin** | Session tokens, `entId` |
| Redacted EVTX summaries | Live telemetry JSON |
| `manifest.txt` hashes | Offset tables for live FN |

---

## 5. Closing backlog items ([`41`](41_reversal_research_backlog.md))

1. Reproduce on **one** SHA256.  
2. Write RVAs / buffer sizes to `notes/pins/.../R01.txt` (example).  
3. Summarize **one paragraph** into canonical doc — link, don’t duplicate tables.  
4. Mark row in `41` as closed in your fork or notes index (repo `41` stays open until merged).

---

## 6. Citing corpus docs

- Prefer **relative links** already in repo.  
- When telling a human: **doc number + title** (e.g. doc **60** driver traces).  
- Parent chat off-repo dossiers: [`22`](22_source_cross_reference.md) — not proof alone.

---

## 7. Anti-patterns

| Bad | Good |
|-----|------|
| “EAC always bans in 24h” | “observed kick at T+18m, deferred login ban day 9, n=1 [observed]” |
| RVA without SHA256 | RVA + file SHA256 + deployment id |
| Paste full driver in issues | Hash + size + signer thumb |

---

## 8. Cross-links

| Topic | Doc |
|-------|-----|
| Help hub | [`63`](63_help_hub_everything.md) |
| FAQ | [`64`](64_faq_and_reversal_pitfalls.md) |
| ErrRpt readout | [`48`](48_errrpt_registry_reference.md) |

---

*Standards apply to human notes and AI-assisted edits alike.*