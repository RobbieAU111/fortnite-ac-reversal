# Offsets and IL2CPP pipeline

## Current repository state

This repository holds research notes only. No offset **values** are stored in git — only this pipeline description.

**Internal cheat guide (uses this pipeline):** [`eac/32_internal_cheat_research_guide.md`](eac/32_internal_cheat_research_guide.md) §4.

## Pipeline overview

The offset workflow is:

```
script.json / dump.cs
        |
        v
metadata.json + methods.json + addresses.json
        |
        v
field resolution (class + field name -> RVA/offset)
        |
        v
offsets table (key -> { value, note })
```

## Fortnite offset workflow

1. Capture the current Fortnite build identifier and hashes of
   `GameAssembly.dll` and `FortniteClient-Win64-Shipping.exe`.
2. Dump IL2CPP metadata plus `script.json` or `dump.cs` for that exact build.
3. Parse metadata and methods; keep the generated metadata/methods alongside
   the offset table.
4. Resolve target classes/fields; store `{ key: { value, note } }` with values
   normalized to hex strings.
5. Write a versioned table keyed by build identifier and record the hashes in
   `notes/`.
6. Validate in a controlled environment: read-only first, bounded reads, and
   address sanity checks before any write path.

## Notes

- Never copy offset values across builds; each table is bound to one build
  identifier and its binary hashes.
- Record the build identifier and hashes in `notes/` for every derivation.
