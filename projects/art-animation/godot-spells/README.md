# Spell animation lab

Standalone Godot authoring project, started on 2026-12-01 at the user's request.
The current focus is **Fireball flight and its trail**, with a pixel flame,
bright core and trailing embers. Character animation is set aside for now.

From the repository root:

```sh
./projects/art-animation/spell-godot.sh          # edit Fireball in Godot
./projects/art-animation/spell-godot.sh --play   # run the flight workshop
./projects/art-animation/spell-godot.sh --check  # import and script checks
./projects/art-animation/spell-godot.sh --capture # GPU still in ignored art cache
```

The workshop shows a 5x study and a moving preview at native gameplay scale.
Space pauses, R restarts, 1 selects quarter speed and 2 selects normal speed.
The 480 x 270 canvas scales with nearest-neighbor filtering to a 1440 x 810
window. Each flame cell is one native pixel; the flame updates at 12 frames
per second. The `@tool` script also animates inside the 2D editor.

`fireball.tscn` is the independent effect. Select its root to edit radius,
tail length, ember count/trail length/lifetime, animation rate and six palette
colors. `fireball.gd` draws the
animated silhouette and detached embers; `workshop.gd` owns preview travel
and controls. Preview travel speed is an authoring aid, not gameplay tuning.

The current draft uses a seven-pixel radius, a warm white/yellow/orange/red
palette and a 24-pixel flame tail (shortened from 30 after user feedback).
Embers increased from nine to fourteen, with a separate 24-pixel travel distance
and 0.65-second lifetime, keeping a denser particle trail closer to the flame.
These are provisional: the user has selected pixel
fire, bright core, embers and flight-first work; specific silhouette/palette
choices and visual motion acceptance remain pending. Continue asking for art
direction at each visible iteration. Casting and impact are future steps.

Godot import/script checks and an actual GPU-rendered still have been verified.
This is a visual draft, without Bevy integration or final sprite-sheet exports.
Bevy continues to own gameplay, collision, flight speed, damage and timing.
