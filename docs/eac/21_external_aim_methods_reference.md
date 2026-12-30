# External aim methods reference

Architecture and math reference for external aim-assist systems in a game
client. `[ext]`/`[inf]` — general game-programming and systems knowledge, not a
byte-verified analysis of any specific EAC build and not a ready-to-run title
bypass. Pair with `ARCHITECTURE.md` (external cheat model) and
`10_cheat_architectures.md` (detection surface per tier).

**Internal / memory aim** (writes to `ControlRotation` or weapon trace inside
the game process): see [`28_memory_aim_detection.md`](28_memory_aim_detection.md).
**Master index** for aim + overlay + traces: [`30_detection_and_traces_index.md`](30_detection_and_traces_index.md).

## 1. What "external" means

An external system keeps all logic **outside** the game process. It never
injects code into the title; it only:

- reads game state (camera, player bones, entity list) through an external
  read path (process memory broker, DMA, kernel driver), and
- writes player input through an external input path (relative mouse events,
  controller emulation, kernel mouse class, HID device).

Everything else — entity iteration, targeting, smoothing, prediction — runs in
your own process. This is what makes it "external" versus an internal hook.

```
[game process]                      [your external client]
  camera / entity / bone state  <--   read path (broker / DMA)
  input queue                  <--   input path (mouse / HID / controller)
```

## 2. Read path (state acquisition)

You need four things from the game each tick:

1. **Camera**: position, rotation (pitch/yaw), field of view, viewport size.
2. **Entity list**: local player, other players, health/visibility.
3. **Bones**: at minimum head and chest world-space positions per entity.
4. **View matrix**: world → clip-space transform for world-to-screen.

Common external read sources:

| Source | Notes |
|---|---|
| Process memory broker (kernel IOCTL) | Bounded reads; validate address + size; fail closed |
| DMA device (PCILeech class) | Device-level physical reads; needs IOMMU awareness |
| Game-overlay API / shared memory | Only if the title exposes it (rare) |

Keep reads **bounded and coalesced**: cache static module bases once, read the
entity list in one pass, and read only the fields you use. Spread work across
ticks so a single tick's read budget stays small.

## 3. Core math

### 3.1 World-to-screen

```c
// view: 4x4 row-major view-projection matrix, viewport: (w, h)
// returns false if the point is behind the camera
bool WorldToScreen(const vec3_t world, const mat4_t view,
                   int w, int h, vec2_t* out) {
    float x = world.x * view.m[0][0] + world.y * view.m[1][0]
            + world.z * view.m[2][0] + view.m[3][0];
    float y = world.x * view.m[0][1] + world.y * view.m[1][1]
            + world.z * view.m[2][1] + view.m[3][1];
    float z = world.x * view.m[0][2] + world.y * view.m[1][2]
            + world.z * view.m[2][2] + view.m[3][2];
    float wclip = world.x * view.m[0][3] + world.y * view.m[1][3]
                + world.z * view.m[2][3] + view.m[3][3];
    if (wclip < 0.01f) return false;           // behind camera
    float ndcX = x / wclip, ndcY = y / wclip;
    out->x = (ndcX * 0.5f + 0.5f) * w;
    out->y = (1.0f - (ndcY * 0.5f + 0.5f)) * h;
    return true;
}
```

### 3.2 Aim angles from two points

```c
// angle (pitch, yaw) in degrees to aim from `src` to `dst`
vec2_t CalcAngle(const vec3_t src, const vec3_t dst) {
    vec3_t d = { dst.x - src.x, dst.y - src.y, dst.z - src.z };
    float horiz = sqrtf(d.x * d.x + d.y * d.y);
    vec2_t a;
    a.pitch = -atan2f(d.z, horiz) * 57.29578f;   // -90..90
    a.yaw   =  atan2f(d.y, d.x) * 57.29578f;     // -180..180
    return a;
}
```

### 3.3 Shortest angular delta

```c
float NormalizeDelta(float delta) {
    while (delta >  180.0f) delta -= 360.0f;
    while (delta < -180.0f) delta += 360.0f;
    return delta;
}
```

Always wrap yaw deltas so the aim takes the short way around. Pitch is
clamped to `[-89, 89]` (the game's own clamp).

### 3.4 Field-of-view gate

Only consider targets inside a cone around the crosshair:

```c
float AngleBetween(vec2_t a, vec2_t b) {
    float dp = NormalizeDelta(a.yaw - b.yaw);
    float dt = a.pitch - b.pitch;
    return sqrtf(dp * dp + dt * dt);
}
// if (AngleBetween(crosshair, targetAngle) > fovDeg) skip;
```

## 4. Input path (applying movement)

### 4.1 The Windows input stack

Input travels through a layered stack. Where a method sits in the stack
determines what it looks like to everything above it:

```
user32 / low-level hooks          SendInput, mouse_event, WH_MOUSE_LL
   |  Raw Input (WM_INPUT)
win32k  ->  mouclass.sys          MOUSE_INPUT_DATA, pointer accounting
   |  port class driver
HID class driver / i8042prt       HID reports, PS/2 packets
   |
physical device / bus             USB, PS/2, virtual bus
```

- **Session/desktop layer (user32):** `SendInput`, `mouse_event`, and low-level
  hooks (`WH_MOUSE_LL`) inject or intercept relative motion above the class
  driver. They require desktop session access.
- **Class driver layer (`mouclass`):** the mouse class driver receives
  `MOUSE_INPUT_DATA` packets and feeds pointer state to win32k. A kernel path
  that writes packets at this layer bypasses user32 entirely.
- **HID/port layer:** the HID class driver or `i8042prt` reads reports from a
  device and translates them into class-driver packets.
- **Bus/device layer:** the physical device or a device presented on a bus
  (USB, virtual bus, controller) is the origin of the reports.

### 4.2 Method comparison

| Method | Layer | Requirements | Signal surface |
|---|---|---|---|
| `SendInput` / `mouse_event` | user32 | desktop session, normal user | per-event timing; `LLMHF_INJECTED` flag visible to low-level hooks |
| Low-level hook synth | user32 | desktop session | injected flag, hook chain inspection |
| Raw input synthesis | user32/win32k boundary | session access | synthetic `WM_INPUT` provenance |
| Kernel mouse class (`mouclass`) | class driver | kernel driver | no injected flag; driver-load and callback surface |
| Virtual HID / USB device | HID/bus | device stack, binding | device enumeration, VID/PID, timing, HID descriptor |
| Controller emulation | input stack | virtual gamepad driver | device enumeration, descriptor match |

Each step up the stack is easier to reach; each step down is harder to reach
but leaves a different artifact. The relevant design question is not "which
is undetected" — every layer has its own observable surface — but which layer
a given deployment can support cleanly.

### 4.3 Synthesizing relative movement

The math that converts a desired angle delta into a mouse delta is the same
regardless of backend:

```c
// counts_per_deg: horizontal sensitivity in mouse counts per degree
void AimStep(float targetPitch, float targetYaw, float curPitch, float curYaw) {
    float dp = NormalizeDelta(targetPitch - curPitch);
    float dy = NormalizeDelta(targetYaw   - curYaw);
    int mx = (int)lroundf(dy * counts_per_deg);
    int my = (int)lroundf(dp * counts_per_deg);
    if (mx || my) MoveMouseRelative(mx, my);   // your input backend
}
```

### 4.4 Input correlation signals

A detector can correlate input with game state across layers:

- **Timing vs. game state:** a movement delta arriving in the same tick as a
  target-acquire event, with sub-human reaction latency.
- **Injected-flag checks:** low-level hooks and some raw-input paths mark
  synthetic events; a detector comparing real device packets against
  injected events sees a mismatch.
- **Device provenance:** a device appearing post-boot, a virtual bus device,
  or a descriptor that doesn't match a real mouse.
- **Packet accounting:** total device packets vs. total pointer movement; a
  gap means something wrote into the path above the device.
- **Input statistics:** macro-like uniformity (identical deltas, constant
  cadence) versus human variance.

## 5. Smoothing, timing, and limits

Raw snap-to-target is the most visible signal. Common control strategies:

- **Proportional step:** move a fraction of the remaining delta per tick
  (`delta * smoothing`, smoothing in `1..20`). Higher = slower, more human.
- **Ease / curve:** scale step by a curve so the motion accelerates and
  decelerates instead of stepping uniformly.
- **Max speed cap:** clamp counts-per-tick so a sudden 120° flick can't happen
  in one frame.
- **Reaction delay:** wait `N` ms after acquiring a target before moving.
- **Dead zone:** ignore sub-degree residuals so the aim settles instead of
  jittering.
- **Per-tick budgeting:** at most one aim update per frame (e.g. ~8–16 ms).

```c
// proportional smoothing with a speed cap
void AimTick(vec2_t target, vec2_t current, float smoothing, int cap) {
    float fy = (smoothing > 0.0f) ? (1.0f / smoothing) : 1.0f;
    int mx = (int)lroundf(NormalizeDelta(target.yaw   - current.yaw)   * fy);
    int my = (int)lroundf(NormalizeDelta(target.pitch - current.pitch) * fy);
    mx = CLAMP(mx, -cap, cap);
    my = CLAMP(my, -cap, cap);
    if (mx || my) MoveMouseRelative(mx, my);
}
```

## 6. Target selection

Rank candidates inside the FOV of the crosshair, not the screen:

1. **Nearest to crosshair** (smallest angle) — stable, predictable.
2. **Nearest in world distance** — good for close-range engagements.
3. **Lowest health / threat priority** — optional weighting.
4. **Visibility / bone check** — skip occluded targets if a ray is available.

Stickiness: keep the current target until it dies, leaves FOV, or a better
target clears a score margin. This avoids target oscillation between two
equidistant entities.

```c
typedef struct { uintptr_t ent; vec2_t angle; float dist; float score; } cand_t;

int PickTarget(cand_t* cands, int n, uintptr_t cur) {
    int best = -1; float bestScore = -1e30f;
    for (int i = 0; i < n; i++) {
        float s = -cands[i].angle_dist - 0.01f * cands[i].dist;
        if (cands[i].ent == cur) s += 2.0f;        // stickiness margin
        if (s > bestScore) { bestScore = s; best = i; }
    }
    return best;
}
```

## 7. Prediction (moving targets)

Targets move between the read and the aim. Lead the aim point:

```c
// simple linear lead
vec3_t Predict(vec3_t pos, vec3_t vel, float travel_time) {
    return (vec3_t){ pos.x + vel.x * travel_time,
                     pos.y + vel.y * travel_time,
                     pos.z + vel.z * travel_time };
}
```

`travel_time` ≈ `distance / projectile_speed + input_latency`. Only worth it for
projectile weapons; hitscan needs no lead.

## 8. Feature set (external aim system)

What an external aim system usually exposes as toggles:

| Feature | What it does |
|---|---|
| Aim assist key (hold) | Only moves while a key is held |
| FOV circle / cone | Only targets within a configurable angle |
| Smoothing factor | Controls step size per tick |
| Max speed cap | Clamps counts per tick |
| Bone selector | Head / chest / pelvis aim point |
| Target visibility check | Skip occluded targets (needs a ray) |
| Sticky target | Lock to current target until lost |
| Trigger assist | Press fire when crosshair crosses a target |
| Prediction / lead | Aim ahead of moving targets (projectile) |
| Recoil compensation | Counter a weapon's recoil pattern (if state is readable) |
| Config profiles | Save/load feature toggles per weapon |

Keep each feature independent and default-off. A small config struct passed to
the tick function keeps the main loop simple:

```c
typedef struct {
    int   enabled;
    float fov_deg;
    float smoothing;
    int   max_counts_per_tick;
    int   bone;           // 0=head, 1=chest, ...
    int   sticky;
    int   lead;
} aim_cfg_t;
```

## 9. Input and update loop

```c
void AimLoop(aim_cfg_t* cfg) {
    for (;;) {
        if (!cfg->enabled || !KeyDown(cfg->key)) { Sleep(1); continue; }

        vec3_t camPos; vec2_t camAng;
        if (!ReadCamera(&camPos, &camAng)) { Sleep(4); continue; }

        cand_t cands[64]; int n = 0;
        ReadEntities(&camPos, &camAng, cands, &n, 64);   // fills in-FOV candidates
        if (!n) { Sleep(4); continue; }

        int idx = PickTarget(cands, n, cfg->current);
        if (idx < 0) { Sleep(4); continue; }
        cfg->current = cands[idx].ent;

        vec2_t tgt = cands[idx].angle;
        if (cfg->lead) tgt = LeadAngle(&cands[idx]);

        AimTick(tgt, camAng, cfg->smoothing, cfg->max_counts_per_tick);
        Sleep(8);   // one update per ~8 ms
    }
}
```

The read budget per tick should stay well under the frame time: read the
camera, read the entity array once, and derive angles from the already-read
bone positions.

## 10. Correctness and failure handling

- Validate every read: null pointers, zero sizes, out-of-range addresses →
  skip the tick rather than acting on stale data.
- Clamp counts per tick and total delta; never emit an unbounded jump.
- Fail closed on a bad camera read: do nothing.
- Stop the loop cleanly and release the input backend on shutdown.
- Keep the input backend swappable so the same control loop runs on
  `SendInput`, kernel mouse, or a virtual HID device.

## 11. Relationship to the rest of the corpus

- Read path + kernel broker: `ARCHITECTURE.md` §1, `18_kernel_driver_reference.md`.
- Detection surface per tier: `10_cheat_architectures.md`.
- **EAC input integrity & “UD” claims:** `27_aim_input_integrity_and_detection.md`
  (`input_worker`, `0x1A`, rules `0x80`, research ladder).
- **Memory / internal aim (writes in-process):** `28_memory_aim_detection.md`.
- **Overlay + capture (pairs with ESP):** `26_eac_overlay_detection_surfaces.md`.
- Emulation and analysis targets: `ARCHITECTURE.md` §3, `20_hypervisor_reference.md`.
- Per-build offsets/bones are not stored here; always derive them from a pinned
  binary and record the build identifier/hash in `notes/`.
