# Spell animation lab

Standalone Godot authoring project, started on 2026-12-01 at the user's request.
**Fireball flight and its trail are finished and integrated into the game.**
The user accepted the organic motion and requested final polish and integration.
The final effect keeps the short pixel flame, bright core and drifting embers.
After an in-game review, the user requested a larger effect: gameplay presentation
now uses a 1.25x visual scale. Character animation is set aside for now.

From the repository root:

```sh
./projects/art-animation/spell-godot.sh          # edit Fireball in Godot
./projects/art-animation/spell-godot.sh --play   # run the flight workshop
./projects/art-animation/spell-godot.sh --check  # import and script checks
./projects/art-animation/spell-godot.sh --capture # GPU still in ignored art cache
./projects/art-animation/spell-godot.sh --export  # bake verified game-ready frames
./projects/art-animation/spell-godot.sh --impact  # edit the impact separately
./projects/art-animation/spell-godot.sh --play-impact # flight/hit/residue preview
./projects/art-animation/spell-godot.sh --export-impact # bake impact + player hit
./projects/art-animation/spell-godot.sh --capture-impact # GPU phase captures
./projects/art-animation/spell-godot.sh --launch # edit the independent hand effect
./projects/art-animation/spell-godot.sh --play-launch # air gather / release / flight
./projects/art-animation/spell-godot.sh --export-launch # bake the hand clip
./projects/art-animation/spell-godot.sh --export-ready # bake the aiming loop
./projects/art-animation/spell-godot.sh --capture-launch # GPU transition phases
./projects/art-animation/spell-godot.sh --gust # edit the Gust burst
./projects/art-animation/spell-godot.sh --play-gust # wind / launch / return workshop
./projects/art-animation/spell-godot.sh --export-gust # bake wave + player wind
./projects/art-animation/spell-godot.sh --capture-gust # target and return GPU captures
```

The workshop shows a 5x native study and a moving preview at the 1.25x game scale.
Space pauses, R restarts, 1 selects quarter speed and 2 selects normal speed.
The 480 x 270 canvas scales with nearest-neighbor filtering to a 1440 x 810
window. Each flame cell is one native pixel; the flame updates at 12 frames
per second. The `@tool` script also animates inside the 2D editor.

`fireball.tscn` is the independent effect. Select its root to edit radius,
tail length, ember count/trail length/lifetime, animation rate and six palette
colors. `fireball.gd` draws the
animated silhouette and detached embers; `workshop.gd` owns preview travel
and controls. Preview travel speed is an authoring aid, not gameplay tuning.

The final source uses a seven-pixel radius, a warm white/yellow/orange/red
palette and a 20-pixel flame tail (shortened from 30, then 24 after user feedback).
Fourteen ember emitters keep the separate 24-pixel travel envelope and 0.65s
base lifetime. The user found the evenly spaced paired paths artificial, so
each emitter now has an independent birth offset and period. Each new fragment
varies its lifetime, reach, drift, curl, size and cooling, with drag and small
gaps between births. Sparks draw behind the flame and emerge from its edges.
Seeded variation makes restart and captures repeatable, with varied paths across
an eight-second loop. Births wrap around the loop so live fragments cross its seam
without a reset. Subtle asymmetric flame edges, breathing and core movement add
variation beyond the original one-second flicker. The ember trail stays compact.

`export_fireball.gd` renders the source scene to a transparent **96-frame atlas**
at 12 FPS. Each frame is 64 x 48, with a head pivot at (40, 24). The exporter
verifies hard alpha, unclipped borders, a bright fixed head and exact matching
poses at zero/eight seconds. The PNG, raw RGBA pixels, JSON handoff and generated
Rust constants live in `../exports/spells/fireball-flight-v1.*`. Raw pixels keep
the desktop harness and Bevy adapter dependency-free and independent of working
directory; the Rust compiler embeds them in both executables.

The shared game renderer rotates around the head pivot to follow projectile
velocity, samples frames using authoritative remaining lifetime and varies the
starting phase by stable projectile ID. Gust returns retain the flame and add a
teal ring. The game-scale preview reads `WORLD_SCALE` from `fireball.gd`, and
the exporter carries that value into the runtime constants and JSON metadata.

Godot import/export checks and GPU render inspection pass. Core and full Bevy
checks cover animation, aiming/pivots and matching LAN snapshot presentation.
Bevy owns collision, flight speed, damage and timing.

## Impact and player-hit baseline

The user found the baseline explosion clean and requested organic residue and
visible fire-hit feedback on the player. `fireball_impact.tscn` now has a quick
flash and expanding flame burst over the original 0.28 seconds, followed by
individually timed, flickering ember fragments that drift and cool away. The
whole cosmetic clip lasts 1.10 seconds and exports 44 frames at 80 x 80 with
pivot (40, 40). The game scales it to the existing authoritative blast radius
and draws it behind solid platforms and characters.

`fireball_hit.tscn` adds 0.65 seconds of small uneven flame licks and sparks
around a struck wizard, including glowing flecks attached to its clothing.
The entire overlay follows the actor's current position as they move. Its
20 frames are 64 x 96, pivot (32, 64), at one world
unit per native pixel. The game briefly warms the existing hit flash to orange
and places the overlay on the actor's current position. The host starts the
timer only on confirmed positive Fireball damage, refreshes it on another hit,
and clears it on defeat/respawn. This adds no burn damage or gameplay status.
Protected hits and Gust do not start the effect.

`--play-impact` shows the flight, burst, player response and residue together.
Space pauses, R replays, 1/2 select slow/normal playback, and the slider scrubs
the aftermath. The target moves after contact to demonstrate that clothing
embers stay with the player while impact-site residue stays behind. This
workshop is an art preview; the game decides actual hits.
`--export-impact` bakes both clips with hard-alpha, border and transparent-ending
checks. PNG/RGBA/JSON/Rust exports live under `../exports/spells/`.
`--capture-impact` captures three GPU-rendered review phases to the ignored cache.

These are integrated baselines for further adjustment.

## Casting and launch — accepted integrated baseline

`fireball_ready.tscn` gathers motes while a living mage aims with Fireball
selected. The user chose this over a windup. Different particles wander, curl,
and accelerate toward an irregular flickering core at the current hand/aim.
The four-second loop exports 96 frames at 24 FPS, 64 x 56, pivot (32, 28), via
`--export-ready`. Hard alpha, borders and the exact zero/four-second seam pass.
Both renderers derive phase from authoritative tick time plus a player-slot
offset, so LAN agrees without another state field. Gust selection or defeat
hides the gathering. There is no charge requirement or gameplay delay.

`fireball_launch.tscn` is the separate 0.18s release, independent of the wizard
rig. It starts from the small prepared core, grows quickly, then curls uneven
flame lobes toward the departing shot and sheds short cooling sparks. The
initial wedge and compressed gathering were rejected as artificial. The latest
aiming-to-release transition was accepted as the baseline after in-game review.

`--play-launch` shows the isolated effect at 4x beside the existing flight at
game scale. Space pauses, R replays, 1/2 select quarter/normal speed, and the
slider scrubs from aiming-time gathering through clean flight. This does not add a cast
windup: the game still spawns and sweeps the projectile immediately.

`--export-launch` uses the shared one-shot exporter: sixteen 64 x 56 frames,
hand pivot (28, 28), one world unit per pixel, facing right. PNG/RGBA/JSON/Rust
files are `../exports/spells/fireball-launch-v1.*`. Border, hard-alpha, visible
onset and completely transparent ending checks apply. Captures show onset,
gathering, release, trailing sparks and the clean end.

The core emits one `FireballLaunch` effect per confirmed cast, carrying cast
aim, caster slot, respawn generation and remaining time. The shared renderer
attaches it to the current body plus a 23-unit hand offset along cast aim,
rotates its pixels with that aim, and samples authoritative age once without
looping. Defeat/respawn suppress stale overlays. Protocol v4 carries these
effects in normal snapshots, including shots consumed by immediate impacts;
late snapshots retain their age and old projectiles cannot invent a release.
Gust reflection creates no Fireball launch. Damage, cooldowns, collision,
accepted flight scale and clashes are unchanged.

## Fireball-on-Fireball clash — accepted normal combat

The user approved this mechanic for the actual game. Fireballs now clash by
default in solo and LAN combat: both originals are consumed, the central burst
sends twelve smaller visual Fireballs outward, and a 0.35s shockwave expands to
128 units. Each player reached takes half a normal Fireball hit once, including
the casters (12.5 HP with current tuning). Spawn protection applies. The smaller
Fireballs remain cosmetic; the wave adds no push or recursive explosions.

`spell-godot.sh --play-clash` opens the two-shot authoring preview; Space, R and
1/2 control pause, replay and slow/normal speed. `--clash` opens its source scene.
`fireball_clash.gd` reuses the flight/impact assets; `fireball_clash_wave.gd` owns
the wave clip. `--export-clash` bakes 20 transparent 144 x 144 wave frames, pivot
(72, 72), source radius 64, into `fireball-clash-wave-v1.*`. `--capture-clash`
saves three native GPU phases to the ignored review cache.

The normal game launch is `projects/core-gameplay/run.sh --bevy`. Clashes are
part of the shared simulation, with protocol v4 sending presentation state to
LAN clients. The host alone tracks once-only wave hits. Both peers need the
same revision. The Godot workshop previews art; actual combat is decided in Bevy.

## Gust — pixel-cloud rework draft

The user requested a visual rework on 2026-12-11: imitate a gust of wind with
pixel-art cloud streams. The first six-stream draft was rejected as unnatural.
The user identified the earlier Gust artwork as the reference: preserve its
palette without copying image pixels, fade streams faster from beginning to
end, and ease the ending. `gust_burst.gd` now draws five independent curved
cloud ribbons with staggered release and the original four-color mint-white /
mint / teal / shade palette. Each rear dissolves early; the remaining short
wisps decelerate smoothly toward zero velocity as their thickness disappears.
The five paths are editable in `STREAMS`; radius and palette are exported.
Timing remains 48 frames over 0.60s. No reference image pixels are used.

`--play-gust` opens the new source draft; Space pauses, R replays, 1/2 change
speed and the slider scrubs. Godot import and native GPU capture pass, with
early/middle/ending images inspected. User motion review is pending. This draft has
not been exported into the game: the existing `gust-burst-v1` atlas and
body-attached `gust-hit-v1` retain the accepted baseline described below.
Review the source motion before exporting and checking solo/LAN presentation.

## Gust — previous accepted mystical-wind baseline

The user chose pale mint-white highlights plus stronger teal. The integrated
atlas has one restrained broken pressure front, five loose open
swirls and 144 independently timed motes with mint-white glints. The requested
direction is mystical wind with fewer waves and denser particles, retaining
the original loose swirls. The tight curls and single uniform shockwave were
rejected as robotic. The user accepted the denser particles and longer slowing
finish as the baseline in Godot. This describes the previous source and the
currently integrated atlas; the source is now the cloud-stream draft above.

Wave travel, swirl motion and particle drift strongly decelerate toward rest
over 0.60s, allowing the wind to linger and dissipate after the initial rush.
Only the cosmetic `GUST_VISUAL_TIME` is extended; push/lift, cooldown and the
0.20s forced motion retain their timing. Authoring acceptance does not replace
follow-up game/device playtesting.

`gust_hit.tscn` adds a brief wind wrap and scattered flecks at the launched
player's current body position. The renderer gives a short mint tint during
the opening portion of the existing forced-launch timer, preserving Fireball
hit-flash priority. The wind overlay ends with that timer and is suppressed for
defeated actors. Protection still blocks the underlying Gust launch. This adds
no damage, windup, extra slow, new timer or network state.

The burst exports 48 frames at 128 x 208 over 0.60s, body pivot (12, 104),
source radius 96. Scale to actual Gust radius / 96 and rotate along recorded
cast aim. Player wind exports sixteen 72 x 80 frames over 0.20s, body pivot
(36, 40), scale 1. Sample its progress from the authoritative remaining launch
time divided by tuned launch duration; it follows the body rather than the
world impact site. Both clips have hard alpha, clear borders and blank endings.
PNG/RGBA/JSON/Rust files are `../exports/spells/gust-{burst,hit}-v1.*`.

`--play-gust` shows isolated wind and a 0.55x game-scale launch study. Space
pauses, R replays, 1/2 select quarter/normal speed, and the slider scrubs.
T switches to an incoming Fireball return study; the flame's phase continues
through reversal and the existing teal return marker appears. The workshop is
an art study; the core still decides casts, protection, launch and reflection
instantly. Character recoil/tumble remains separate work.
