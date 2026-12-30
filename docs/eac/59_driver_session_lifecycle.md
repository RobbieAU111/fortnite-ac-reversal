# Driver session lifecycle (transient kernel)

**Fact:** On current Fortnite EAC-EOS layout, `EasyAntiCheat_EOS.sys` is **not** a persistent `Services\*.sys` SCM service — it loads for the play session and unloads afterward [`09`](09_cleaner_ban_traces.md).

**Anchors:** `ErrRpt_LastInitInfo1/2` persist the **last** kernel mapping in registry [`48`](48_errrpt_registry_reference.md).

---

## 1. Timeline

```text
T0  Epic Launcher starts EasyAntiCheat_EOS.exe (user-mode SCM)
T1  Launcher preflight (launcher_error.*)
T2  Service opens \\.\EasyAntiCheat_EOS
T3  NtLoadDriver / section map via Global\EasyAntiCheat_EOSBin [inf]
T4  SESSION_AUTH class IOCTL (0x22E04B) — backlog R01
T5  IOCTL bursts — module list, VAD, callbacks
T6  Agent mapped into FortniteClient-Win64-Shipping.exe
T7  Match play — periodic IOCTL + REPORT_* steady state
T8  Game exit — driver unload, ErrRpt_* updated
```

Detail: [`29`](29_fortnite_epic_eac_trace_catalog.md) §24 · [`42`](42_ioctl_to_agent_correlation.md).

---

## 2. RE breakpoints (lab)

| Phase | WinDbg / Procmon |
|-------|------------------|
| Load | `DriverEntry` on EasyAntiCheat_EOS.sys |
| Auth | Service `DeviceIoControl` `0x22E04B` |
| Peak | Histogram IOCTLs during match |
| Unload | `DriverUnload`, `ErrRpt_LastUnloadDuration` |

---

## 3. Implications

| Topic | Note |
|-------|------|
| DFIR | No permanent driver service key — use ErrRpt + Prefetch |
| Cheat dev | Kernel driver cheat **still** loaded image notify window |
| IOCTL RE | Capture only while game+service alive |

---

## 4. Cross-links

| Topic | Doc |
|-------|-----|
| Load/init bytes | [`01`](01_driver_load_and_init.md) |
| **All load traces / DFIR** | [`60`](60_driver_load_traces_and_forensics.md) |
| Playbook §8 | [`34`](34_eac_reversal_master_playbook.md) |

---

*Unload ordering vs agent teardown is pin-specific — trace once per build.*