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
Casting/launch and impact animation remain separate future work; the existing
impact rings remain in use. Bevy owns collision, flight speed, damage and timing.
