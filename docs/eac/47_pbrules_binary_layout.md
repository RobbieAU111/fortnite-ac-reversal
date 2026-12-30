# `pbrules.bin` — binary layout (parser reversal)

**Transport:** CDN file → decrypt (AES-GCM + RSA) → **Zstd** payload (`0x28B52FFD` magic) `[byte]` digest §2.5.

**Section semantics:** [`38_fmix_dispatch_and_pbrules.md`](38_fmix_dispatch_and_pbrules.md) §4.2 · agent consumption [`39`](39_agent_workers_reversal.md) §5.

**Status:** Outer envelope and section **type ids** are corpus-backed; **per-record byte layout** below is a **parser blueprint** — confirm on decrypted blobs from your pin (`[inf]` until you publish `notes/` structs).

---

## 1. Acquisition

```text
%AppData%\Roaming\EasyAntiCheat\prod-fn\<deployment_id>\
  pbrules.bin
  (sibling CDN modules — hash in manifest)
```

Record **deployment id** with Fortnite build — rules can change without game EXE change [`36`](36_reports_bans_and_enforcement.md) §2.3.

---

## 2. Decryption pipeline (lab)

| Stage | Owner | RE note |
|-------|-------|---------|
| Download | Launcher / service | Authenticode on module package |
| RSA unwrap | Service/agent | Find private key use **in service** only |
| AES-GCM | Service/agent | IV+tag layout from BCrypt xrefs [`44`](44_service_static_reversal.md) |
| Zstd | Agent `telemetry_worker` / rules path | Magic `28 B5 2F FD` at payload start |

**Backlog R07:** section counts per deployment.

Do not commit decrypted rules containing live cheat signatures to public git — summarize counts only.

---

## 3. Logical layout (working model) `[inf]`

```text
DECOMPRESSED_PAYLOAD
  header                    ; version, total_len, section_count (hypothesis)
  section_directory[]       ; {type: u16, offset: u32, length: u32} *
  section_data_blob         ; concatenated or pointed by directory
```

**Validation steps when reversing:**

1. After Zstd, scan for **repeated u16** values matching known types `0x01`, `0x20`, `0x80`.  
2. Align strings in `0x01`/`0x02`/`0x40` — null-terminated UTF-8 or UTF-16.  
3. `0x03` entries often **32-byte** SHA256.  
4. `0x50` entries: `(pattern_len, mask_len, pattern[], mask[])` — correlate with driver sig scan [`06`](06_ioctl_handlers_full_walk.md).

---

## 4. Section types — parser priorities

| Type | Parse output | Research use |
|------|--------------|--------------|
| `0x01` | Process basename | Launch-time scan list |
| `0x02` | Full path | Rare path blocks |
| `0x03` | SHA256 | Module identity — beats rename |
| `0x04` | PE signature blob | Authenticode thumb |
| `0x10`–`0x11` | Driver hash/name | Launcher `error_forbidden_driver` |
| `0x20`–`0x21` | Window class/title | Overlay ESP research [`26`](26_eac_overlay_detection_surfaces.md) |
| `0x30`–`0x32` | Pattern / name / signer | BYOVD [`10`](10_cheat_architectures.md) |
| `0x40` | Arbitrary strings | Tool names |
| `0x50` | Masked byte sig | Code caves, packer fingerprints |
| `0x60` | Signer allow | Legitimate driver exceptions |
| `0x70`–`0x71` | SMBIOS/BIOS | VM / spoof detection |
| `0x80` | HID/driver names | External aim [`27`](27_aim_input_integrity_and_detection.md) |

---

## 5. Diff workflow (CDN-only update)

```text
[ ] SHA256 ciphertext pbrules.bin (both deployments)
[ ] Decrypt both in lab
[ ] Zstd decompress → compare size
[ ] Per-type record count delta
[ ] Export NEW 0x20/0x21/0x80 rows only
[ ] Correlate with ban wave timing [ext] community — optional
```

---

## 6. In-driver signature DB (separate container)

Driver IOCTL `0x22E063`/`0x22E067` uses **in-image** templates — not the same file as CDN `pbrules` but overlaps semantically [`38`](38_fmix_dispatch_and_pbrules.md) §4.4.

**Backlog R13:** intersection of `0x50` rules vs in-driver 41 sub-patterns.

---

## 7. Tooling sketch (`tools/`)

After header is pinned once:

```powershell
# Pseudocode — implement after notes pin defines header
# Parse-RulesSections.ps1 -DecompressedPath rules.zst.bin -OutDir notes/pins/date/
```

Until then: `hexdump` + strings + manual type clustering.

---

## 8. Cross-links

| Topic | Doc |
|-------|-----|
| RULES_UPDATE opcode | [`35`](35_service_agent_ipc_and_telemetry.md) |
| Traces | [`29`](29_fortnite_epic_eac_trace_catalog.md) §3 |
| Backlog | [`41`](41_reversal_research_backlog.md) R07, R13 |

---

*Publish struct layouts to `notes/` with SHA256 — keep this doc as methodology.*