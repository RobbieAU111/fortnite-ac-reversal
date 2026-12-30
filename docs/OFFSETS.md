# Offsets and IL2CPP pipeline

## Important provenance note

The files in `offsets/rob_run_*` and `tools/il2cpp/` were recovered from a prior workspace targeting **ROB RUN**, not Fortnite. They are included as a working example of the pipeline:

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

Do not use the `rob_run_*` values as Fortnite offsets. They are an example schema and resolution flow.

## Pipeline components

- `parse_script.js` — reads a dump `script.json`, writes `metadata.json`, `methods.json`, `addresses.json` (metadata/method arrays and named addresses).
- `parse_script277.js` — same parser for the second dump build (`b27672270`).
- `parse_dump.js` — parses a `dump.cs`-style C# dump into classes, fields, and methods.
- `parse_uc.js` / `extract_uc.js` — extract offset tables from captured UnKnoWnCheaTs posts.
- `parse_sdk245.js` — parse an SDK header/text dump into namespace-qualified constants.
- `resolve.js` — resolve field names against metadata/methods to produce offset values.
- `cmpkeys.js` — compare an offset header's declared keys against the JSON table.
- `meta.js`, `mfind.js`, `mi.js`, `q.js` — lookup helpers for TypeInfo metadata, methods, and quick searches.

## Fortnite offset workflow

1. Capture the current Fortnite build identifier and `GameAssembly.dll` / `FortniteClient-Win64-Shipping.exe` hashes.
2. Dump IL2CPP metadata + `script.json` or `dump.cs` for that exact build.
3. Run the parser; keep the generated metadata/methods alongside the offset table.
4. Resolve target classes/fields with the resolver; store `{ key: { value, note } }` normalized to hex string.
5. Write a versioned file `offsets/fortnite/<build-id>.json` and record hashes in `notes/`.
6. Validate in a controlled environment: read-only first, bounded reads, address sanity checks before write paths.

## Current repo state

`offsets/rob_run_offsets.json` contains keys such as `battle_entities`, `battle_camera`, `battle_input`, `char_private`, `private_random`, `private_spread`, `input_look`, spread/recoil pointers, and GC/IL2CPP helpers. It demonstrates the naming and note style that Fortnite tables should follow.
