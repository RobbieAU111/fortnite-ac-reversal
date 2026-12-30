# VMProtect IOCTL recovery notes (driver RE)

**Problem:** On pinned `EasyAntiCheat_EOS.sys`, **no plaintext `IoControlCode` dwords** appear in `.text`, and the table at `0x14031CB30` is a **VM opcode dispatch**, not an IOCTL jump table [`06_ioctl_handlers_full_walk.md`](06_ioctl_handlers_full_walk.md) §“Why dispatch is VM-encoded”.

**Goal:** Recover **which native code runs for which IOCTL** on **your** SHA256 — for documentation and correlation, not circumvention.

**Related:** fmix prologue [`38_fmix_dispatch_and_pbrules.md`](38_fmix_dispatch_and_pbrules.md) · backlog **C02**.

---

## 1. Evidence summary `[byte]`

| Fact | Implication |
|------|-------------|
| 15 IOCTLs `0x22E007`–`0x22E06B` decoded from `CTL_CODE` uniform fields | Function codes stable **across pins** until Epic renumbers |
| Handler “RVAs” are mid-function **VMP re-entry labels** | IDA function boundaries mislead — use byte prologues in `06` |
| 71/115 sparse table entries → shared epilog `0x1400CA0C5` | Unmatched VM opcodes no-op |
| Dispatcher reads `IoControlCode` only **after** fmix + decrypt ~45 globals | User-mode hooks on early dispatch miss state |
| Three handlers share one 14 KiB `.pdata` giant | Cross-refs share VM bytecode |

---

## 2. Recovery strategies (ordered)

### 2.1 Trust byte walk where already proven

For pin **matching** corpus SHA256:

1. Use handler VA / first-16-bytes table in [`06`](06_ioctl_handlers_full_walk.md).  
2. Re-derive with `pefile` + `capstone` script (reproduction note in `06` references external corpus files — re-run on vault copy).

If SHA256 differs, **re-search** PE-section walk pattern for `0x22E047` (`41 69 CE 1E 88 FF FF` prologue) instead of reusing RVAs.

### 2.2 Dynamic IOCTL → RIP log (preferred on new pins)

**Setup:** kernel debugger + service running + break not on every IOCTL (performance).

1. User-mode: `bp nt!NtDeviceIoControlFile` with filter — caller module `EasyAntiCheat_EOS.exe`.  
2. Log `IoControlCode` (9th argument on x64 — verify ABI) + return to caller.  
3. Kernel: optional `bp EasyAntiCheat_EOS+0x877c5` (dispatch prologue — **RVA drifts**) on match.  
4. Single-step is impractical through VM — instead note **last native RIP** before `ret` from handler tail for each code.

Build table: `IOCTL → native tail signature (16 bytes)`.

### 2.3 Semantic tagging without full de-VM

Match handler internals to **known primitives** from `06`:

| IOCTL | Tag if you see… |
|-------|------------------|
| `0x22E047` | PE section name walk, `IMAGE_SECTION_HEADER` stride `0x28` |
| `0x22E06B` | Module list stride `0x128`, inline strlen |
| `0x22E063`/`0x22E067` | 0x100-byte mask template on stack |
| `0x22E01B` | Per-byte decrypt loop writing callback pointer |
| `0x22E043` | Constant ping / minimal work |

Tagging is enough for [`42_ioctl_to_agent_correlation.md`](42_ioctl_to_agent_correlation.md).

### 2.4 VMProtect analyst tooling (legal lab only)

| Approach | Notes |
|----------|-------|
| Trace from known native **re-entry** (`0x1400C79C0` class) | Dump VIP transitions — tedious |
| Dump decrypted `.rdata` globals at dispatch entry | Compare across two IOCTLs — see which slots differ |
| Plugin / scripts for VMP 3.x | Version must match packer on driver |

Corpus does **not** ship a devirtualizer output — record YOUR traces in `notes/`.

### 2.5 Differential pin diff

When Epic ships new `.sys`:

1. `Count-FmixSites.ps1` — M1 count drift? [`tools/README.md`](../../tools/README.md)  
2. Diff `.text` section size — large growth → new VM bytecode  
3. Re-log IOCTL→RIP table — expect handler **labels** to move, **semantics** often stable

---

## 3. Anti-patterns (wasted time)

| Trap | Why |
|------|-----|
| Searching immediate `0x22E04B` in `.text` | Encrypted — zero hits expected |
| Treating `0x14031CB30` as `switch(ioctl)` | VM internal opcodes |
| Defining one IDA function per handler RVA | Shared giants + interior labels |
| Fuzzing IOCTL gaps | Default epilog — no signal [`06`](06_ioctl_handlers_full_walk.md) bypass surface |

---

## 4. `0x22E04B` session path

Listed as VM handler template consuming KEY3 `0x7D138C06E585A82F` per `06` — **session rolling**.

**RE priority R01:** WinDbg on service — capture **input/output buffer sizes** and first QWORDs **without** publishing secrets.

---

## 5. Correlation to detections

Handlers tie to enforcement:

| IOCTL area | Detection domain |
|------------|------------------|
| `0x22E06B`, `0x22E063/067` | Driver list, kernel signatures |
| `0x22E01B`, `0x22E053` | Callbacks, handles |
| `0x22E047` | Section hashes for integrity |
| `0x22E05B` | Path scan primitive |

See [`37_ring0_callbacks_minifilter.md`](37_ring0_callbacks_minifilter.md).

---

## 6. Cross-links

| Topic | Doc |
|-------|-----|
| Full handler table | [`06`](06_ioctl_handlers_full_walk.md) |
| IOCTL summary | [`03`](03_ioctl_surface.md) |
| Master playbook P0 | [`34`](34_eac_reversal_master_playbook.md) §4 |

---

*VMProtect version and bytecode change per driver build — treat corpus RVAs as hypotheses until re-proven.*