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

These are integrated baselines for further adjustment. Casting/launch remains
the next separate piece of Fireball animation.

## Fireball-on-Fireball clash — experiment, not final

The user proposed this specifically for two Fireballs colliding with each other.
It is separate from the approved wall/player impact baseline. The first test
consumes the two original shots and shows a burst, twelve smaller visual
Fireballs in all directions and a fast expanding shockwave. The user approved
the look and requested damage from the wave: each reached player takes half a
normal Fireball hit once, including the casters (12.5 HP with current tuning).
The smaller Fireballs remain cosmetic; the wave adds no push or recursive blasts.

`spell-godot.sh --play-clash` opens a two-shot approach/contact preview; Space,
R and 1/2 control pause, replay and slow/normal speed. `--clash` opens its source
scene. `fireball_clash.gd` reuses the existing flight and impact assets, while
`fireball_clash_wave.gd` owns the pressure-wave clip. `--export-clash` bakes only
the new wave (20 transparent 144 x 144 frames, pivot (72, 72), source radius 64)
to `fireball-clash-wave-v1.*`; it leaves the baseline exports alone.
`--capture-clash` captures three actual GPU-rendered review phases to the cache.

The game trial launches with `projects/core-gameplay/run.sh --bevy --fireball-clash`.
F6 toggles it for comparison. It is local to solo practice and disabled by
default; ordinary impacts and LAN combat retain the baseline. Visual fragment
paths have varied speed/angle/lifetime and stop at terrain. Acceptance, balance
and further damage/force tuning remain open decisions; this is still optional.
