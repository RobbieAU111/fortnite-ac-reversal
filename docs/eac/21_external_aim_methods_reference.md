# External aim methods reference

Architecture and math reference for external aim-assist systems in a game
client. `[ext]`/`[inf]` — general game-programming and systems knowledge, not a
byte-verified analysis of any specific EAC build and not a ready-to-run title
bypass. Pair with `ARCHITECTURE.md` (external cheat model) and
`10_cheat_architectures.md` (detection surface per tier).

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

External input options, from lowest to highest signal:

| Method | How | Notes |
|---|---|---|
| `SendInput` / `mouse_event` | Relative mouse deltas to the OS | Imports `user32`; per-event timing visible |
| Raw input / low-level hook | Intercept or synthesize at the input stack | Broad signature |
| Kernel mouse class (`mouclass`) | Writes `MOUSE_INPUT_DATA` into the mouse path | Sees no injected-driver flags |
| Virtual HID / USB device | Emulated mouse hardware | Islaned from the host's input stack |
| Controller emulation | Virtual gamepad input | Match the title's supported input |

The math that converts a desired angle delta into a mouse delta:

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
- Emulation and analysis targets: `ARCHITECTURE.md` §3, `20_hypervisor_reference.md`.
- Per-build offsets/bones are not stored here; always derive them from a pinned
  binary and record the build identifier/hash in `notes/`.
