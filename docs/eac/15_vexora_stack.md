# Vexora stack vs doc 59

Reference: [`59_cheat_architectures.md`](./59_cheat_architectures.md) (Part 16 detection summary).  
Upstream mirror: [jhon2f/fortnite-ac-reversal](https://github.com/jhon2f/fortnite-ac-reversal) (`docs/59_cheat_architectures.md`, `FORTNITE_EAC_COMPLETE.md`, `STATUS.md`).  
EAC kernel pins: [`EAC_KERNEL_REFS.md`](./EAC_KERNEL_REFS.md) + [`eac/`](./eac/).  
`VX_AC_REV_PIN_BUILD` / ping `reserved` = `VX_DRIVER_BUILD_ID`; mapper runs `VxPingBrokerAtSalt()` after load; client requires matching `VX_DRIVER_BUILD_ID`, `VxCapsDoc59ClientSessionOk()` (SCM broker + first-opener bind).

### Scale / ban reality (read this)

Nothing here guarantees “no bans” at 5k+ users. EAC also scores **gameplay**, **reports**, and **client** artifacts—not only the kernel broker. This stack only controls **broker shape** ([doc 59](https://github.com/jhon2f/fortnite-ac-reversal/blob/main/docs/59_cheat_architectures.md)): buffered IOCTLs, no notify callbacks, SCM on-disk load, per-process device auth. Operational hygiene that avoids *self-inflicted* failures:

| Risk | Mitigation in-tree |
| --- | --- |
| Identical staged `.sys` every load | Per-map `g_VxStageNonce` patch (24 random bytes) + random salt/service name + `mapper####` staging dir |
| Identical embed paths | Client extract under `%TEMP%\\vexora####\\p…` per session |
| Obvious rage / exploit toggles | Defaults + `operational_safe_clamp()` on config load (FOV/smooth caps, exploit flags forced off) |
| Mapping while EAC/FN already up | Preflight blocks games **and** EAC usermode; `map.bat` / client bootstrap no longer use `--no-blockers` |
| Stale `Vx########` services | Double `--unload-vexora` in `map.bat`, extended purge in `unload_all_previous_vexora_drivers` |

`--no-blockers` / `--unsafe` remain for local debugging only. Bump `VX_DRIVER_BUILD_ID` and rebuild driver+mapper+client when the loader contract changes.

## What Vexora is

| Layer | Doc 59 category | Vexora component |
|-------|-----------------|------------------|
| Memory read | **Kernel driver (manual-mapped)** or **SCM-loaded broker** | `VexoraDrv.sys` — IOCTL broker, not BYOVD primitives |
| Game process | **External** (no inject) | `vexora-fn.exe` — never maps a DLL into Fortnite |
| Drawing | **External overlay** | DXGI transparent window + ImGui (stream proof optional) |
| Input | User-mode (`SendInput` / rotation writes) | Aim/trigger in client — **not** kmbox tier |

Vexora is **not**: in-process manual map, BYOVD cheat driver (`RTCore64`, `iqvw64e`, etc.), DMA, hypervisor, or UEFI bootkit.

## Driver contract (`driver/ARCHITECTURE.md`)

Matches **kernel memory broker** expectations from Part 1 / Part 2:

- No `PsSet*Notify` / `ObRegisterCallbacks` (Part 16 — callback enumeration).
- No usermode IOCTL surface for MSR / physical RAM (Part 1 — BYOVD catalog).
- `METHOD_BUFFERED` IOCTLs only (`shared/vexora_protocol.h` v3 + `VX_CAP_*`); not EAC `0x22E0xx` / `METHOD_NEITHER` (docs `eac/21`, `eac/27`).
- First client opener binds IOCTLs (`VX_CAP_CLIENT_BOUND`, doc `eac/21` `AuthorizedEprocess` analogue).
- Reads: CR3 walk → attach (avoid `MmCopyVirtualMemory` on read hot path, Part 5.4).
- **Preferred load:** `map.bat` → BYOVD **only for DSE window**, payload via **SCM** + on-disk `.sys` (Part 1 environment — image path).
- **Avoid for FN:** stock `kdmapper` + `iqvw64e.sys` (Part 1 iqvw64e), public `LnvMSRIO` / loldrivers entries (WDAC, Part 1.5 launcher).

## Client / overlay

- Part 2 injection table does not apply — no game VAD / LDR / thread start anomalies from Vexora.
- Part 1.5 launcher may still block **tool names** (Cheat Engine, WinDbg, CPU-Z, WinIO, …) — `vex_mapper --check` scans for these.
- Part 12: behavioral server-side risk remains for aim stats; client-side read path is separate from EAC VAD walks.

## Single exe (default)

`client\bin\vexora-fn.exe` embeds **VexoraDrv.sys**, **LnvMSRIO.sys** (BYOVD), and the mapper bootstrap. Run **as Administrator on desktop** (Fortnite/EAC closed): `map.bat` or first launch maps, then start Fortnite. Rebuild with `client\build_client.bat`.

Standalone mapper tools remain: `map.bat`, `mapper\bin\vex_mapper.exe`, `tools\bin\vx_probe.exe`.

**Windows 11 26H2 (build 263xx)** shares the 24H2/25H2 ntoskrnl servicing branch (26100–263xx). The embedded BYOVD mapper resolves `g_CiOptions` dynamically (no pinned build table). `VexoraDrv` uses `Ps*` APIs, not manual `_EPROCESS` RVAs ([I3r1h0n/eprocess_offsets](https://github.com/I3r1h0n/eprocess_offsets) documents the 26100+ layout for reference). `hypermap` scrubs PiDDB/PoolBig via pattern resolve when the host is not an exact `kBuilds` PE stamp.

## Mapper workflow (EAC-aware)

NtQuery / bcdedit hygiene is **launch gating only** — EAC can still correlate BYOVD, `ci` tamper, and unsigned images ([`eac/23_historical_bypass_surface_kernel.md`](./eac/23_historical_bypass_surface_kernel.md)). Default load order minimizes **`g_CiOptions=0`**:

1. `mapper\bin\vex_mapper.exe --check` — CI/HVCI, games, kernel AC, forbidden tools (doc 1.5).
2. `map.bat` (admin) — **emulated manual map** (no CiOptions zero) → **DSE+SCM fallback** if needed; `--dse-scm-only` for old behavior.
3. After map: `vex_mapper --ci-query` — NtQuery must be **EAC-OK** before Fortnite (`--emulate-ci` / `fix_eac_dse.bat` if not).
4. `tools\bin\vx_probe.exe` — ping + `VX_CAP_*` (expect `scm cr3 nocb` on SCM path).
5. Launch game only after audit passes — unsigned broker in kernel often still triggers Epic kernel/DSE errors (Part 1.6 strings).

## Verify alignment

```text
vx_probe → protocol v3, caps 0x... (CR3_READ | NO_CALLBACKS | ON_DISK_SCM | CLIENT_BOUND)
```

Manual map path sets `VX_CAP_MANUAL_MAP` — higher risk per Part 1 manual-map indicators and Part 17 timeline.