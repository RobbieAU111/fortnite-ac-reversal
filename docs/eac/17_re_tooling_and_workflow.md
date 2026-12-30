# RE tooling and workflow

Practical workflow for reversing an EAC-EOS build. **Master program:** [`34_eac_reversal_master_playbook.md`](34_eac_reversal_master_playbook.md).

---

## 1. Build acquisition and pinning

1. Record Fortnite build + SHA256 of `FortniteClient-Win64-Shipping.exe`, `GameAssembly.dll`, `EasyAntiCheat_EOS.sys`, `EasyAntiCheat_EOS.exe`, `EasyAntiCheat_EOS.dll`, launcher EXE, and `prod-fn` deployment folder.
2. Write manifest to `notes/pins/<date>/manifest.txt` before disassembly.
3. Copy PEs to a local vault; keep dumps/PDBs out of git.

Paths: [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) §2–3.

---

## 2. Tool belt

| Tool | Use on EAC |
|------|------------|
| **IDA Pro / Ghidra** | Driver (~46 MiB), VMP regions — expect slow analysis |
| **x64dbg** | Service/agent user-mode only |
| **WinDbg** | Kernel: callbacks, IOCTL buffers, unload order |
| **PE-bear / pefile** | Section sizes, certs, import count (driver: 1 import) |
| **capstone + Python** | Opcode dumps per [`06`](06_ioctl_handlers_full_walk.md) reproduction notes |
| **Process Monitor** | Launcher file/reg/registry, service start |
| **API Monitor** | `DeviceIoControl`, pipe I/O (no prod accounts) |
| **WinObj / DeviceTree** | `\Device\EasyAntiCheat_EOS`, symlink |
| **signtool** | Pin signer thumbprints vs rules `0x32` |

---

## 3. Static analysis — driver (ordered)

1. Confirm **single IAT import** `FltRegisterFilter` [`01`](01_driver_load_and_init.md).
2. Locate **fmix** constant `0xFF51AFD7ED558CCD` — count sites (~1176) `[byte]`.
3. Find `DriverEntry` → device string → major function table.
4. Mark `IRP_MJ_DEVICE_CONTROL` — assume **VMProtect**, not a clean switch [`06`](06_ioctl_handlers_full_walk.md) · recovery [`45`](45_vmprotect_ioctl_recovery_notes.md).
5. List callback registrations (Ob, Ps load/create, Cm, minifilter).
6. Anchor **`0x22E047`** parser at `0x1400CC729` if RVAs match your hash; else re-search PE walk pattern.
7. String scan: error messages, blacklist fragments, WMI paths.

---

## 4. Static analysis — service & agent

**Service (`EasyAntiCheat_EOS.exe`):** full program [`44_service_static_reversal.md`](44_service_static_reversal.md) · registry [`48_errrpt_registry_reference.md`](48_errrpt_registry_reference.md)

- Imports: TPM (`tbs`, `ncrypt`), crypto, RPC/pipe APIs.
- Strings: telemetry keys, `ErrRpt_`, pipe name, `Global\EasyAntiCheat_EOSBin`.
- Map `main` → service loop → pipe accept.

**Agent (`EasyAntiCheat_EOS.dll`):**

- Search `REPORT_`, `HEARTBEAT`, `KICK` strings.
- Find timer/thread creation — map to seven workers (digest §2.4).
- Locate `pbrules` decrypt (AES-GCM, Zstd magic `0x28B52FFD`).
- Cross-reference `EnumWindows`, DXGI, WMI entry points.

---

## 5. Static analysis — launcher

- Extract full `launcher_error` / `game_error` tables [`29`](29_fortnite_epic_eac_trace_catalog.md) §9.
- Follow CDN download → hash compare → `CreateProcess` chain.
- Note **Everyone** SERVICE_START on EAC SCM ACE `[observed]` in [`09`](09_cleaner_ban_traces.md).

---

## 6. Dynamic analysis (VM only)

1. Snapshot VM → install Fortnite/EAC or copy pinned modules.
2. Kernel debugging on; break driver load.
3. Log **IOCTL codes** from service to device (user-mode break on `DeviceIoControl`).
4. Run one Creative session; on kick, note time + last telemetry flush.
5. Export `ErrRpt_*` and `prod-fn` hashes post-session.

Never capture on daily-driver + main Epic account.

---

## 7. Differential analysis

| Diff | Action |
|------|--------|
| Driver SHA256 changed | Re-walk `06` handler RVAs; re-count fmix sites |
| Agent DLL only changed | Re-xref workers + `REPORT_*` |
| `pbrules` only changed | Decode sections `0x20`/`0x21`/`0x80` — overlay/input rules |
| Launcher only | String diff `launcher_error.*` |

---

## 8. Documentation rules

- Tag claims: `[byte]` `[observed]` `[inf]` `[ext]`.
- One experiment = one `notes/` row — template in [`../../notes/README.md`](../../notes/README.md).
- External dossier filenames (`EAC_MASTER_DOSSIER.md`, etc.) are **provenance only** — not in this git repo.

---

## 9. Cheat-adjacent RE (optional)

If correlating detections with features:

- Internal: [`32_internal_cheat_research_guide.md`](32_internal_cheat_research_guide.md)
- External: [`33_external_cheat_research_guide.md`](33_external_cheat_research_guide.md)
- Matrix: [`31_cheat_feature_detection_matrix.md`](31_cheat_feature_detection_matrix.md)

Keep EAC RE rows separate from cheat feature rows in `notes/`.