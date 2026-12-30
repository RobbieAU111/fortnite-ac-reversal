# External source cross-reference

Notes consolidated from two public third-party EAC reversal write-ups, added
for completeness of the corpus. Provenance and caveats are listed per source;
claims that differ between sources are flagged as unresolved.

> These are third-party analyses, not byte-verified against a binary on this
> machine. Treat everything here as `[ext]` unless it is re-derived against a
> pinned image.

## Sources

| ID | Source | Notes |
|----|--------|-------|
| **S1** | `girther9399-gif/EAC-REVERSED-WRITEUP` | Static IDA analysis of a kernel driver build (base `0xFFFFF807C1E10000`, ~8 MB). AI-authored write-up; addresses are build-specific. |
| **S2** | `EntityRealm/EACKernelReversal` | Two-part analysis split into **OBS** (observed in an IDA database) and **TYP** (typical/industry) findings for an `EasyAntiCheat_EOS` snapshot. |

## S2 observed build identity **[OBS]**

`EasyAntiCheat_EOS.sys` (one snapshot — hashes change per update):

| Field | Value |
|-------|-------|
| Image base | `0x140000000` |
| Image size | `0x25A7000` |
| File size | `0x2558610` |
| MD5 | `5e24c2f5c8ffca3375122809cbf43110` |
| SHA256 | `89b8df395b4a6ae2768ea1d10c1016ab5f2479c55312b4fc39b0ede13fa41136` |

`EasyAntiCheat_EOS.exe` (the Ring-3 service / installer surface):

| Field | Value |
|-------|-------|
| PE image base | `0x400000` |
| Image size | `0x103000` |
| File size | `0xFFF28` |
| MD5 | `b46d788322465fde8dc2ff28c36eb2b0` |
| SHA256 | `4dd387928fc2ccb7efde696cb3024afb38c1831420e4339408f62d8df2656bdd` |

## Kernel driver — consolidated findings

### Import surface

- S2 **OBS**: the only named import in the PE import table is
  `FLTMGR.SYS!FltRegisterFilter` (minifilter registration). All other kernel
  APIs are resolved at runtime.
- S1 describes the same no-import-table property with an encrypted function
  pointer dispatch layer (see below).

### Obfuscation / packer

- **S2 OBS:** section names `HyperFast1`..`HyperFast4`; entry chains into a
  VM-style dispatcher; security-cookie init near entry; CFG/XFG guard slots
  present (`__guard_dispatch_icall_fptr`, `__guard_xfg_*`).
- **S1:** encrypted function-pointer table; per-slot multiply-XOR constants,
  e.g. `(enc * 0x936ACF702E4281A9) ^ 0xFA85638DCFA646E7` (attributed to a
  `PsGetCurrentProcess`-equivalent call). These constants are per-build.
- **S1:** rolling-XOR string obfuscation; API names only appear in RAM.

### Compression

- **S2 OBS:** Oodle 2 (RAD/Epic) symbols embedded (`oo2::OodleLZ_Decompress`,
  build path under `...\OodleDataCompression\...`), codec labels (`Kraken`,
  `Leviathan`, `Mermaid`, `Selkie`, `Hydra`, `Bitknit`, ...).
- **S1:** describes a Zstd (Zstandard) implementation with SSE2/AVX2 Huffman
  tiers.
- **Conflict:** S1 and S2 describe the compressor differently (Zstd vs Oodle).
  They are almost certainly different builds/analyses. Resolve per pinned
  binary; do not assume both are present in one image.

### Crypto

- **S1:** full P-256 ECC stack in the driver (field arithmetic, scalar multi,
  Montgomery reduction), SHA-1/MD5/SHA-224/256/384/512 hash suite, NTT.
- **S2 OBS/TYP:** fragments for Wintrust/Softpub certificate validation and
  `SOFTWARE\Microsoft\SystemCertificates\...` trust-store paths — code-signing
  verification of games/EAC/third-party modules.
- **S2:** the `.exe` imports `CRYPT32` (cert chain), `NCrypt*` (CNG key
  material), and `tbs` (TPM) — attestation/device-trust surface in user-mode.

### Detection surfaces (S2 TYP, S1 detail)

- **Minifilter** (`FltRegisterFilter`): file create/write/setinfo on game and
  EAC paths; staging of drivers/DLLs.
- **Process / thread / image-load callbacks:** process create notify, thread
  create notify (start address vs module list), image-load notify.
- **Object callbacks:** process/thread handle rights (e.g. `PROCESS_VM_*`).
- **VAD walk:** `MEM_PRIVATE` + executable + no file backing; RWX regions;
  image-not-in-module-list.
- **Handle-table walk:** openers holding `PROCESS_VM_READ/WRITE/OPERATION` or
  `PROCESS_ALL_ACCESS` on the game.
- **Driver enumeration:** loaded drivers, image paths, signatures; hidden
  module / PE scan; dispatch-table pointer range checks; SSDT checks.
- **Debug / timing:** `KdDebuggerEnabled`, DRx, CPUID hypervisor bit/vendor,
  RDTSC/CPUID timing, `KUSER_SHARED_DATA` tick cross-reference.
- **HWID:** SMBIOS, storage serials (`IOCTL_STORAGE_*` / ATA), permanent MAC
  (`OID_802_3_PERMANENT_ADDRESS`), TPM, GPU/EDID — composite fingerprint.

### S1 recreated function addresses (base `0xFFFFF807C1E10000`)

Representative subsystems from S1's function map (build-specific; not
portable):
- `DriverEntry` `0xFFFFF807C1F8B8F0`
- encrypted dispatch resolver `0xFFFFF807C1ED4320`
- telemetry assembler `0xFFFFF807C1E1DD80` (0x844 bytes)
- P-256 field mul `0xFFFFF807C1E21280`, scalar mul `0xFFFFF807C1E226E0`
- hash selector `0xFFFFF807C1E3A4C0`
- Zstd AVX2 Huffman `0xFFFFF807C1E13100`

## User-mode service telemetry (S2 OBS for the `.exe` snapshot)

### Endpoints (strings present in the binary)

```
https://api.epicgames.dev/telemetry/data/datarouter/api/v1/public/data
  ?AppVersion=1.0.0&AppEnvironment=Production&UploadType=sdkevents
  &AppID=EOSSDK.AntiCheatExt.Service&SessionId=

https://datarouter.ol.epicgames.com/datarouter/api/v1/public/data
  ?AppVersion=1.0.0&AppEnvironment=Production&UploadType=eteventstream
  &AppID=easyanticheat&SessionId=
```

### JSON envelope keys (strings)

`Events`, `EventName`, `Source`, `BuildTime`, `ProductId`, `SandboxId`,
`OSName`, `OSVer`.

### HTTP stack (strings / imports)

- libcurl-style strings (cookie jar template, `curl.haxx.se`), `WinHttp*` for
  proxy discovery, `Service/1.5.6`, `EOS/1.0.0`.
- User-Agent / Content-Type tokens present.

### Other `.exe` observations

- Service name string: `Easy Anti-Cheat Service (EOS)`.
- Embedded setup CLI help (`install`, `uninstall`, `repair`,
  `verify-installation`, `--version`, ...); default root
  `C:\Program Files (x86)\EasyAntiCheat_EOS`; cache `%AppData%\EasyAntiCheat`.
- Service control (`ADVAPI32` Create/Start/Query/Set/DeleteService), registry
  (`Reg*`), process enumeration (`K32EnumProcesses`,
  `K32GetModuleFileNameExW`), `IsDebuggerPresent`, file version resources.
- `gameid=` query key and `Spec ID Event03` string in the driver snapshot.
- EventName fragments including `AntiCheat.Error`, `GameHardError`,
  `GameTrust`, `Bugcheck`, `SandboxInfo`, `SandboxProcess`, and others (event
  taxonomy, not a 1:1 ban list).

## S1 function-map summary

S1 groups the driver into: P-256 crypto, NTT/Montgomery, Zstd compression,
hash suite, telemetry assembler, scanning/detection (process, module, VAD,
SSDT/dispatch checks), IOCTL dispatch, driver lifecycle, and utility (pool,
locks, work items). A representative set of those addresses is listed above;
see the S1 repository for the full table.

## S1 reported detection gaps (descriptive)

S1 enumerates gap categories: DMA hardware reads, kernel-to-kernel
`MmCopyMemory` reads without a process handle, handle pre-open before EAC
init, process-name whitelist impersonation, VAD-node manipulation,
thread-pool execution hijack, APC after-execution, signed-DLL exploit chains,
section-object/file swap, firmware-level serial spoofing, hypervisor-level
SMBIOS emulation, and timing windows. These are claims from a third-party
analysis and are not independently verified here.

## Open questions / conflicts to re-derive

1. **Compressor:** Zstd (S1) vs Oodle (S2) — different builds, resolve per pin.
2. **Import table:** both agree "no normal imports"; S2 observed a single
   `FltRegisterFilter` named import.
3. **Addresses:** S1 addresses (base `0xFFFFF807C1E10000`) and S2 hashes
   (base `0x140000000`) are from different snapshots; never mix them.
4. **Event taxonomy vs ban logic:** EventName fragments are not a detection
   list; treat them as telemetry labels to trace against the `.exe` code paths.

## Cross-links

- Ring0 RE: [`37_ring0_callbacks_minifilter.md`](37_ring0_callbacks_minifilter.md) · hash/rules [`38_fmix_dispatch_and_pbrules.md`](38_fmix_dispatch_and_pbrules.md)
- Master playbook: [`34_eac_reversal_master_playbook.md`](34_eac_reversal_master_playbook.md) · backlog [`41_reversal_research_backlog.md`](41_reversal_research_backlog.md)
- Kernel driver reference: [`18_kernel_driver_reference.md`](18_kernel_driver_reference.md)
- Manual mapper reference: [`19_manual_mapper_reference.md`](19_manual_mapper_reference.md)
- Hypervisor reference: [`20_hypervisor_reference.md`](20_hypervisor_reference.md)
- External aim reference: [`21_external_aim_methods_reference.md`](21_external_aim_methods_reference.md)
- HWID / traces: [`08_hwid_fingerprinting.md`](08_hwid_fingerprinting.md),
  [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md)
- Detection digest: [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md)
