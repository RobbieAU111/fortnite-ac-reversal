# Tools

## `tools/il2cpp/`

Reference scripts recovered from the ROB RUN IL2CPP workspace. They expect sibling `script.json`, `dump.cs`, or metadata JSON inputs and are not wired to Fortnite paths yet.

| Script | Purpose |
|--------|---------|
| `parse_script.js` | `script.json` → metadata/methods/addresses |
| `parse_script277.js` | second dump build variant |
| `parse_dump.js` | `dump.cs` → classes/fields/methods |
| `parse_uc.js`, `extract_uc.js` | offset extraction from forum captures |
| `parse_sdk245.js` | SDK header/text constants |
| `resolve.js` | field-name resolution to RVAs/offsets |
| `cmpkeys.js` | header key parity check |
| `meta.js`, `mfind.js`, `mi.js`, `q.js` | metadata/method lookup helpers |

Run with Node.js. The scripts contain legacy absolute paths from the original workspace; change paths or pass inputs as arguments before running against a Fortnite dump.

## Missing (next additions)

- EAC driver static-analysis scripts (dispatch table, IOCTL handler map, import hash resolver).
- Service/launcher trace collection script (registry, files, named objects, services).
- Offset validation harness with bounded read checks.
