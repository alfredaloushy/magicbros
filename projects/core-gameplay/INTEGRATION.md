# Shared integration contract — core and LAN prototype

Core gameplay owns authoritative mechanics. Other projects adapt input and
presentation; they should not reimplement damage, movement or spell outcomes.

## Inputs and state

`PlayerCommand` carries movement (X for run, Y for dash direction), an absolute
`aim_world` target, held `cast`, and single-tick `jump`, `dash`, `switch` and
optional absolute `select`. Both adapters use `BufferedInput`: write movement,
aim and edge actions into `command`, set `held_cast` from held controls, and call
`press_cast()` on a fresh cast press. `take_tick()` emits one command and clears
pending edges/presses while retaining held input. This preserves a press/release
that occurs between simulation ticks. Reset the buffer on focus loss or
disconnected control ownership.

`Simulation::step` runs one fixed 1/120 second tick by default. `Tuning.tick` is the
step duration; use the same duration for any adapter accumulator. Renderer
frequency does not change the step. Both adapters use `FixedClock`, which caps
frame stalls to 100ms and catch-up work to 240 ticks per frame, discarding excess
backlog. Reset the clock on pause. Invalid times are ignored. Initial tuning is
validated; local commands are sanitized before entering the schedule.

`Simulation::snapshot()` supplies actor state, body bounds and position, projectile
state, arena platforms, transient effects and bounded diagnostic counters. It
clones this small world for the prototype, not a production networking format.
Bevy `Entity` values are process-local and **must not be used as network IDs**.
`Actor.slot` identifies host/player 1 (0) and client/player 2 (1) in LAN mode.
In solo practice slot 1 is the dummy. `generation` increments at respawn; the LAN
host rejects remote commands from an older generation.

`Simulation::duel()` removes the dummy input source. `step_players([host, remote])`
sanitizes independent commands and advances the same shared schedule once. The
network project serializes explicit DTOs over TCP; there is no replay, rollback,
prediction or lockstep claim. Bevy Entity values remain process-local.

## Art and animation

- World units: Y up, camera canvas 1280 × 720, origin at arena center.
- Player collision: width 32, height 54; position is the center, feet are Y minus 27.
- Platform colliders are solid `center`/`half` rectangles. Art may extend beyond
  collision only when readability remains clear.
- Fireball collision radius is currently 7; blast radius is configured in tuning.
- Fireball flight uses the Godot-exported `art-animation/exports/spells/`
  `fireball-flight-v1` atlas: 96 frames at 12 FPS, 64 x 48 source pixels per
  frame, head pivot (40, 24), facing right. The exported world scale is 1.25
  after in-game user feedback. Cosmetic size does not alter collision.
  Sample with remaining projectile lifetime and stable ID, rotating around the
  head pivot using velocity. Reflections keep the flame with a teal return ring.
  PNG/JSON are the portable handoff; raw RGBA and generated Rust constants embed
  the same pixels into both current desktop renderers.
- `EffectKind::FireballLaunch { direction, slot, generation }` is emitted once
  per confirmed Fireball cast, with 0.18s authoritative remaining time. Sample
  `fireball-launch-v1` once: sixteen 64 x 56 frames, pivot (28, 28), scale 1,
  rotate along cast aim. Attach to the current living matching-generation
  caster at body position + cast direction * 23. The prepared core
  sheds into the release. Do not delay projectile spawning,
  infer launch from existing shots, restart on receipt, or replay on reflection.
  Immediate surface hits can retain the cosmetic launch after the shot is gone.
- While alive with Fireball selected, draw `fireball-ready-v1` at current hand
  and aim: 96 looping frames, 64 x 56, pivot (32, 28), scale 1. Use
  `(floor(tick * tuning.tick * 24) + slot * 17) % 96` for shared phase.
  Nearby motes gather into a tiny pilot core while aiming, without a charge
  requirement, extra network state or windup. Spawning remains on the cast tick.
- Fireball impacts use `fireball-impact-v1`: 44 frames, 80 x 80, pivot (40, 40),
  source radius 32. Scale by the effect's actual blast radius / 32, normalize
  its authoritative lifetime and play once. The fast burst remains 0.28s;
  cosmetic residue extends the effect record to 1.10s. Damage/knockback still
  happen once at contact. Terrain and actors occlude the impact artwork.
- `Actor.fire_hit_left` is a host-controlled 0.65s cosmetic timer, started only
  after positive Fireball damage passes protection. It refreshes on another
  hit and clears on defeat/respawn. Use the `fireball-hit-v1` overlay (20 frames,
  64 x 96, body-center pivot (32, 64), scale 1) and the warm hit flash to show
  the struck actor. Clothing flecks and the overlay move with the current body
  position; impact residue stays at the world-space blast location. Do not infer
  hits from overlapping art. This is not a burn,
  stun or damage-over-time mechanic. Protocol v4 carries the timer.
- Use `Actor.aim`, body velocity/grounded, dash state, health, hit flash, protection
  and generation to select animation. Cosmetics must not modify collision.
- `Actor.air_dash_available` is a single charge restored by ground/platform contact
  or respawn. Dash cooldown is independent and still applies after landing. A dash
  that launches from the ground consumes the flight's charge; walls/ceilings and
  cooldown expiry do not refill it. Include this field in future replicated state.
- `Actor.slow_left` is the remaining Gust slow duration. While positive, run and
  dash speeds use `Tuning.gust_slow_speed_multiplier` (0.70). Dash duration stays
  fixed, reducing its reach by 30% for a fully slowed dash. The multiplier updates
  each tick, including mid-dash application/expiry. Outside the initial Gust launch,
  jump, dash cooldown and airborne-charge rules remain unchanged.
  In-range Gust hits carry `Hit.slow_duration` (1.0 second);
  protected/dead targets ignore it, repeats refresh without stacking, and defeat
  and respawn clear it. Replicate remaining duration with authoritative state.
- `Actor.gust_launch_left` is the initial forced-launch timer (0.2 seconds).
  Gust sets `Hit.launch` and carries an absolute launch velocity in `Hit.impulse`:
  aim X × 850, aim Y × 850 with a minimum upward speed of 500. Applying it replaces
  body velocity, clears previous impulses, cancels the active dash and clears
  grounded state. Movement is ballistic under gravity during this timer, ignoring
  steering/jump/dash inputs while still permitting casting. Terrain collision
  remains active. Both launch/slow timers clear on defeat/respawn; protection
  blocks application. Other hits retain additive impulse behavior. Replicate this
  timer alongside velocity to avoid clients steering out of the authoritative hit.
- `EffectKind::Gust { direction }` now draws `gust-burst-v1`: 48 frames,
  128 x 208, body pivot (12, 104), 0.60s, source radius 96. Scale by actual
  effect radius / 96, rotate along recorded aim, and sample authoritative age
  once. The broken pressure front, loose swirls and dense mystical motes replace
  placeholder arcs. `GUST_VISUAL_TIME` is cosmetic: motion decelerates and
  dissipates over 0.60s after the instant cast, without repeating any hit.
  The core's cone/range and immediate cast behavior remain unchanged.
- During positive `gust_launch_left`, draw `gust-hit-v1` on the current living
  actor at scale 1: sixteen 72 x 80 frames, body pivot (36, 40). Normalize
  elapsed progress by tuned `gust_launch_time`; a zero duration disables it.
  The first 45% of that timer adds a mint tint unless an actual damage flash
  takes priority. Protection, expiry, defeat and respawn use the existing
  authoritative timer; no new presentation inference or protocol field is needed.
- `EffectKind` describes Fireball launches, explosions and Gust direction/range. Replace
  the placeholder renderer, preserving those gameplay dimensions.
- Establish an in-motion pixel density test before producing full sprite sets.

## Multiplayer

Fireball clashes are always active in the shared simulation. `Snapshot.clashes`
contains host-created clash state; protocol v4 sends only position, remaining
lifetime and visual seed. The per-actor damage history stays private to the
host. Clients reconstruct render-only clashes and do not simulate their hits.

The smaller Fireballs are visual. The expanding wave deals `fire_damage * 0.5`
once per reached actor, including both casters, without push or self-damage
reduction. Normal protection blocks it. Its 0.35s radius curve reaches 128
world units and matches the art. Residue cannot apply later damage.

- Implemented in `projects/multiplayer`: one authoritative host and one client;
  host or client departure ends the prototype session.
- Player slots, monotonic projectile IDs, input sequence acknowledgements and
  respawn generation accompany explicit state DTOs. No Entity bits cross the wire.
- Core `ProjectileIds` allocates each Fireball's u64 ID; reflection preserves it.
- Host resolves all movement/collision, casting, reflection, damage and respawn
  at 120Hz. Client sends controls at up to 60Hz, receives full state at 30Hz, and
  renders it without its own combat simulation or prediction.
- `Session` handles practice/host/join modes, neutral input on focus loss, stale
  input clearing, protocol validation and ended-session status. LAN hosts continue
  ticking when unfocused; the solo practice pause behavior remains.
- See [PROTOCOL.md](../multiplayer/PROTOCOL.md) for framing, queue bounds,
  sequencing/generation rules, ownership, timeout and connection lifecycle.
- Keep original caster and current owner separately. Reflections preserve the
  former and change the latter. The first return targets the original caster.
  Provisional counter-return rule: when that original caster uses Gust, return to
  the previous owner so the spell flies away from the defender. Review this rule
  before finalizing multiplayer combat; kill attribution remains unresolved.
- A generation change should reset interpolation/prediction at respawn. Clear
  stale input, projectile visuals and old damage feedback on that transition.
  Current clients replace complete state and do not interpolate/predict yet.
- Existing Godot netcode may inform behavior but is not the Bevy network backend.

## UI and audio

- Local HUD reads health, selected spell, cast/dash cooldowns and respawn delay.
  Snapshot includes tuning so health-bar fractions and tick labels remain correct.
- Show the temporary slow timer on affected actors and local HUD. The G key
  changes the practice dummy spell only; it is not a release gameplay control.
- Opponent health is shown temporarily after damage (`health_reveal`). Fireball
  hand motes now provide a visual cue when that spell is selected.
- Future touch controls must output the same `PlayerCommand` in world coordinates.
- Current effects/counters support simple visuals/debugging. Add stable event IDs
  or a per-tick event stream before audio, network replay or prediction to avoid
  duplicated sounds and effects. Do not treat cumulative diagnostic counters as
  the final gameplay event API.

## Mobile builds

- Validate the full Bevy renderer adapter before Android/iOS work. The software
  runner is a desktop test aid and is not the mobile rendering architecture.
- Replace the CPU preview texture with native sprites/VFX before performance work.
- Keep the same gameplay unit scale and tick rules when adapting camera/viewport.
- Test touch ergonomics, app pause/resume, aspect ratios, safe areas and local
  network permissions on devices. No device performance claim exists yet.

## Change discipline

Document changes to this contract here and update the corresponding project brief.
Tune values in `src/tuning.rs`; avoid copying mechanics constants into adapters.
Current prototype decisions are listed in the core README and should be reviewed
before release features build on them.
