# EAC overlay detection — surfaces, rules, and research methodology

**Scope:** How Fortnite EAC-EOS reasons about **extra-game windows and frame capture**, for reversal and controlled research. `[byte]`/`[inf]`/`[ext]` tags match the rest of the corpus; re-pin the agent (`b.dll`) and `pbrules.bin` on your build before treating opcode names as exact.

**Not in scope:** operational recipes to hide cheat overlays on live Fortnite. Use offline targets, dummy HWND labs, and the testing ladder in [`ARCHITECTURE.md`](../ARCHITECTURE.md) §5.

**Related:** [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) (flag families `0x13`/`0x1B`), [`10_cheat_architectures.md`](10_cheat_architectures.md) (capture-card / frame ML), [`ARCHITECTURE.md`](../ARCHITECTURE.md) §1 (external overlay in the cheat model).

---

## 1. Mental model

Most external cheats draw ESP/menu in a **second process** with a **topmost transparent HWND** (D3D11/DXGI swapchain or GDI). Fortnite itself renders in `FortniteClient-Win64-Shipping.exe`. EAC does not need to hook the game renderer to care about overlays: it already has **continuous user-mode visibility** into the desktop session.

```
[Fortnite shipping exe]     full-screen / borderless swapchain
        |
        |  (no inject required for overlay-tier pressure)
        v
[EAC agent b.dll]  scan_worker (~2s)  ---->  HWND / class / title / Z-order / owning PID
        |                                      rules.bin types 0x20–0x21
        |  capture_worker (gated)    ---->  DXGI dup / Win.Graphics.Capture frames
        v
[service]  REPORT_FLAG (0x13xx / 0x1Bxx)  -->  telemetry --> rules CDN refresh
```

Overlays are **high-leverage, low-privilege** artifacts: unlike a kernel broker, a transparent window is observable from user mode with standard Win32 APIs and show up in **screenshot** paths.

---

## 2. Where detection runs

| Layer | Component | Overlay-relevant work |
|-------|-----------|------------------------|
| Launcher | `FortniteClient-Win64-Shipping_EAC_EOS.exe` | Active process scan (e.g. mapper/overlay tools named in strings); environment gates before game |
| Agent | `EasyAntiCheat_EOS.dll` (`b.dll`) | **`scan_worker`**: rotating module/window/process scan `[byte]` |
| Agent | `capture_worker` | **DXGI Desktop Duplication** and/or **Windows.Graphics.Capture** when rules/request screenshot fire `[byte]` |
| Rules | `pbrules.bin` | **Window class** `0x20`, **window title** `0x21`; string/pattern sections `0x40`/`0x50`; ImGui/framework fingerprints `[inf]` from [`10_cheat_architectures.md`](10_cheat_architectures.md) §13 |
| Kernel | `EasyAntiCheat_EOS.sys` | Indirect: handle strip, module/VAD inject flags if overlay process also maps suspicious images |

**Flag family:** high-byte **`0x13`** = window/overlay; **`0x1B`** = frame capture / screenshot correlation `[byte]` in digest §2.4.

**Severity:** soft flags may batch into telemetry; hard/fatal lanes tie to kick or `REPORT_FLAG` with severity 2–3 (see digest §2.4).

---

## 3. Win32 overlay artifacts (what scan_worker can see)

These are **structural** observations — not a checklist to “fix” on live anti-cheat.

### 3.1 Window enumeration surface

Typical external overlay stack:

1. `CreateWindowEx` / register class  
2. `WS_EX_LAYERED | WS_EX_TRANSPARENT | WS_EX_TOPMOST` (click-through + always on top)  
3. `SetLayeredWindowAttributes` or DWM extended frame into client  
4. DXGI swapchain on that HWND (`DXGI_SWAP_CHAIN_DESC` hooked to same size as game resolution)  
5. Optional: `SetWindowDisplayAffinity(WDA_EXCLUDEFROMCAPTURE)` (“stream proof”) `[ext]` Win10 2004+

**Agent-visible fields:**

| Signal | API / source | Why it matters |
|--------|----------------|----------------|
| Class name | `GetClassName`, `WNDCLASSEX.lpszClassName` | Matched by rules `0x20` (known ImGui/DirectX host classes, cheat menu templates) `[inf]` |
| Title | `GetWindowText` | Rules `0x21` (literal titles, branding) |
| Owner PID | `GetWindowThreadProcessId` | Cross-check with process name/path rules `0x01`/`0x02` |
| Ex style | `GetWindowLong(GWL_EXSTYLE)` | Layered + transparent + topmost cluster is common on ESP hosts |
| Bounds | `GetWindowRect` | Fullscreen-sized HWND not owned by game process |
| Z-order | `GetWindow` / enumeration order | Topmost sibling above game window |
| DWM | `DwmGetWindowAttribute` | Cloak, extended frame, affinity flags |
| Affinity | `GetWindowDisplayAffinity` | `WDA_EXCLUDEFROMCAPTURE` still leaves HWND metadata; capture path may use alternate APIs `[observed]` |

### 3.2 Process + module coupling

Overlay alone is a window; cheat clients usually also load:

- **Graphics:** `d3d11.dll`, `dxgi.dll`, `d3dcompiler_*.dll`  
- **UI:** Dear ImGui strings in `.rdata` (rules byte patterns) `[inf]`  
- **Broker:** companion `.sys` or DMA tooling (different flag families `0x15`, `0x12`)

`scan_worker` rotates scans — a HWND may be sampled on one tick, the owning module list on another. Correlation happens in the service/back end, not only in one syscall.

### 3.3 Legitimate overlays (false-positive research)

Document baseline behavior before labeling detections:

| App | Typical class/title pattern | Notes |
|-----|----------------------------|--------|
| Discord overlay | Epic-signed / Discord-owned | Often allow-listed or low severity `[inf]` |
| NVIDIA GeForce overlay | NVIDIA container | In-game overlay injection path differs from external HWND ESP |
| Xbox Game Bar | `Windows.UI.Core.CoreWindow` family | WGC-capable |
| OBS / Streamlabs | Projector windows | Fullscreen projector can mirror game bounds |
| Moonlight Engine | Listed in tool corpus | [`10_cheat_architectures.md`](10_cheat_architectures.md) — launcher may treat as suspicious surface |

Your research row should record **which legitimate overlays were enabled** during each capture.

---

## 4. Frame capture path (`capture_worker`, `0x1B`)

When triggered (rules update, `REQUEST_SCREENSHOT`, or internal heuristics `[inf]`):

1. **Desktop Duplication API** — duplicate output, read back frames, run classifiers / hash compares `[byte]`  
2. **Windows.Graphics.Capture** — WinRT capture session on window or monitor `[byte]`  

**Detection angles:**

| Technique | Intent |
|-----------|--------|
| Pixel/ML classifiers | Colored ESP boxes, corner brackets, FOV circles [`10_cheat_architectures.md`](10_cheat_architectures.md) §12 |
| Geometry vs. game HUD | Non-engine UI primitives aligned to world objects |
| Affinity bypass | `WDA_EXCLUDEFROMCAPTURE` blocks *some* capturers; agent may use paths that still see composited desktop `[observed]` — do not assume one Win32 flag neuters `0x1B` |
| Timing | Capture gated to combat states or random intervals reduces trivial A/B for cheaters; for RE, log **when** captures fire vs. match phase |

**Telemetry opcode:** `REPORT_SCREENSHOT` in agent → service framing `[byte]` digest §2.4.

---

## 5. rules.bin window rules (types `0x20`–`0x21`)

From digest §2.5:

| Type | Payload role |
|------|----------------|
| `0x20` | Window **class** deny/flag list |
| `0x21` | Window **title** deny/flag list |

Operational properties:

- **CDN-updated** without a Fortnite patch (`pbrules.bin` inside packed module).  
- **Additive** to static PE string scans (ImGui, mapper stubs) in `0x40`/`0x50`.  
- Renaming your window class **only** helps until the next rules push — backend correlation uses PID, path, and module hashes too.

Research task: on each pin, extract `0x20`/`0x21` entries and diff against prior pin (see [`17_re_tooling_and_workflow.md`](17_re_tooling_and_workflow.md)).

---

## 6. Overlay architectures vs. pressure

| Architecture | Draw path | Primary EAC pressure |
|--------------|-----------|----------------------|
| External transparent HWND + D3D11 | Separate process | `0x13` enumeration, `0x1B` capture, process/module rules |
| Internal Present hook / swapchain hook | In-process | `0x10` inject/VAD, `integrity_worker` `.text` hashes, `0x14` hooks |
| GPU-only read (no HWND) | CUDA/NVAPI sibling | GPU process allow-list [`10_cheat_architectures.md`](10_cheat_architectures.md) §11 — **no** classic overlay, different tier |
| Second PC + capture card | No local HWND on game PC | Input anomaly tier — overlay doc less relevant |
| “Stream proof” affinity | Same as row 1 + affinity | May reduce *third-party* capture; **not** a safe research conclusion for EAC’s own worker |

---

## 7. Research methodology (offline-first)

### 7.1 HWND lab (no Fortnite)

Build a minimal D3D11 layered window on a disposable VM:

1. Log every `WNDCLASSEX` field and final `HWND` properties.  
2. Run a **stand-in** user-mode scanner that mirrors public EAC behaviors: `EnumWindows`, record class/title/exstyle/rect/PID.  
3. Toggle one variable per experiment: class string, title, affinity, borderless size match, topmost off/on.  
4. Export CSV for diffing when you later compare to real agent captures (`REPORT_*` logs if available).

### 7.2 With EAC attached (controlled)

Follow [`ARCHITECTURE.md`](../ARCHITECTURE.md) §5:

1. Pin binary hashes; note Discord/OBS/NVIDIA overlay state.  
2. Start session with **no** custom overlay → baseline flag rate.  
3. Add **benign** fullscreen topmost window (e.g. solid color, no cheat strings) → observe `0x13` soft flags only vs. hard.  
4. Only then test representative ImGui class strings from **public** leaks/PoCs — record opcode and severity.  
5. If `capture_worker` fires, archive frame hash / size / timing; do not publish raw screenshots containing account IDs.

### 7.3 What to log per test row

| Field | Example |
|-------|---------|
| Build | Fortnite + EAC CDN id |
| Overlay variant | external D3D11 / internal hook / none |
| Class / title | exact Unicode strings |
| Affinity | default vs. exclude-from-capture |
| Legitimate overlays | Discord on/off |
| Flags | `0x13xx` / `0x1Bxx` codes, severity |
| Outcome | kick, deferred ban, clean session |

Store rows under `notes/` per [`notes/README.md`](../../notes/README.md).

---

## 8. DXGI / D3D overlay implementation detail

External ESP commonly uses:

```
RegisterClassEx → CreateWindowEx (layered/topmost)
  → D3D11CreateDeviceAndSwapChain(hwnd)
  → Render loop: ImGui_ImplDX11_NewFrame → draw lines/text → Present(1, 0)
```

**Detection-relevant choices:**

| Choice | Observable |
|--------|------------|
| Borderless HWND = primary monitor size | `GetWindowRect` matches `FortniteClient` bounds; different PID |
| `DXGI_SWAP_EFFECT_DISCARD` + vsync off | High Present rate; CPU-GPU load in cheat process |
| Shared texture / duplication | Extra DXGI objects; rare for simple ESP |
| Internal hook `Present` / `ResizeBuffers` | No foreign HWND — shifts to `0x14` / integrity in **game** process |

**Fortnite** commonly runs **fullscreen exclusive** or **borderless**; overlays usually target **borderless desktop overlap**, not in-swapchain injection.

---

## 9. Internal overlay (in-process ImGui)

Some internals hook:

- `IDXGISwapChain::Present`  
- `WNDPROC` on game HWND  
- UE slate / viewport draw (`UCanvas` / custom render passes)

**Trade:** no `0x13` foreign window — **instead** `integrity_worker` on hooked vtable sites, module scan finds ImGui `.rdata`, and `REPORT_VAD` on trampolines.

Compare [`28_memory_aim_detection.md`](28_memory_aim_detection.md) §17 stacks.

---

## 10. `capture_worker` request paths

Service may push **`REQUEST_SCREENSHOT`** or rules **`RULES_UPDATE`** with capture bit `[byte]` digest §2.4.

Gating variables (research hypotheses `[inf]`):

- Randomized interval  
- Combat / elimination events  
- Suspicious `0x13` soft flag threshold  
- Backend-fed rule id from prior telemetry wave  

When capture fires, local artifacts may include **thumbnail buffers** in process memory (dump risk) and **`REPORT_SCREENSHOT`** frame metadata on wire — not necessarily a user-visible file.

---

## 11. Whitelist economics

Rules ship **signer whitelist** section `0x60` `[byte]`. Overlays signed by major vendors (GPU, OS components) behave differently from unknown ImGui host EXEs in `%TEMP%`.

Document **Discord / NVIDIA / Xbox** state on every pin — false baseline ruins A/B.

---

## 12. Flag severity reference `[byte]` digest

| Severity | Typical overlay/input outcome |
|----------|-------------------------------|
| 0 info | Telemetry only |
| 1 soft | `REPORT_FLAG` batch |
| 2 hard | Kick / match end |
| 3 fatal | `HARD_KILL` / terminate |

Map your captured `0x13xx` / `0x1Bxx` low bits to this table on each build.

---

## 13. Common myths (research sanity)

| Claim | Reality for EAC research |
|-------|---------------------------|
| “Stream proof = invisible” | Affinity affects some APIs; agent capture + HWND metadata remain |
| “Rename window = UD” | rules `0x20`/`0x21` + module `0x03` + path `0x02` overlap |
| “Match game resolution only” | Fullscreen foreign PID is itself a signal |
| “Hide behind game Z-order” | Topmost ESP **requires** topmost; hiding defeats click-through ESP |
| “No overlay = no ESP” | GPU read + second machine still ESP; different detection tier |

---

## 14. Cross-links

| Topic | Doc |
|-------|-----|
| Flag families & workers | [`13_fortnite_eac_detections_digest.md`](13_fortnite_eac_detections_digest.md) §2.4, §9 |
| ImGui / pattern rules | [`10_cheat_architectures.md`](10_cheat_architectures.md) §12–13 |
| External cheat diagram | [`ARCHITECTURE.md`](../ARCHITECTURE.md) §1 |
| Aim without overlay (input ML) | [`27_aim_input_integrity_and_detection.md`](27_aim_input_integrity_and_detection.md) |
| Memory aim (no HWND) | [`28_memory_aim_detection.md`](28_memory_aim_detection.md) |
| Trace cleanup (overlay app logs) | [`09_cleaner_ban_traces.md`](09_cleaner_ban_traces.md) |
| Master trace catalog | [`29_fortnite_epic_eac_trace_catalog.md`](29_fortnite_epic_eac_trace_catalog.md) |

---

*Window rules and capture classifiers change on CDN cadence — treat opcode IDs as structural, refresh `pbrules.bin` each pin.*