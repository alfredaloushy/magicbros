# Wild Magic Academy — art and animation project

Status: Gust has a new pixel-cloud authoring draft awaiting motion review.
Fireball and the previous Gust baseline remain integrated in the game.
Character motion approval and map artwork remain pending.

## Current work

### Gust — pixel-cloud visual rework in review

The user requested wind made from pixel-art streams of clouds, then rejected
the first draft as unnatural. The revised Godot burst uses five newly drawn
curved ribbons in the original Gust's mint-white/teal palette. Tails dissipate
early and the last wisps ease to rest over 0.60s. Open
`spell-godot.sh --play-gust` to review it with pause, quarter speed and scrubbing.
Godot import and native GPU capture pass; early/middle/ending frames were inspected.
User motion review and export/in-game integration remain pending; the committed
game atlases and player-wind clip still contain the previous baseline below.

### Gust — accepted mystical-wind baseline

The user selected pale mint-white highlights and stronger teal. The current
cast uses one subtle broken wave, five loose swirls and 144 drifting motes.
This follows requests for fewer waves, denser particles and more mystical wind. The 0.60s cast artwork and 0.20s body-attached wind feedback are exported
and embedded in solo/LAN presentation, using existing effect and forced-launch
timers. Combat and instant casting are unchanged. Character recoil/tumble is
still separate. The user accepted the denser motes and stronger 0.60s decelerating finish
as the baseline in Godot; in-game follow-up remains available.

`spell-godot.sh --play-gust` opens the isolated and game-scale workshop; T
switches between player launch and Fireball return, with pause/replay/slow/scrub.
`--gust` opens source, `--export-gust` bakes both clips and `--capture-gust`
captures target/return phases for inspection.

### Fireball casting and launch — accepted and integrated baseline

`spell-godot.sh --play-launch` shows an isolated 4x study alongside immediate
game-scale flight, with pause, replay, slow motion and timeline scrubbing.
Following feedback on the initial wedge shape, the 0.18s hand effect uses
curled, independently fading flame lobes. At the user's request, scattered air
motes gather while aiming, feeding a tiny core before the instant release.
The 96-frame ready loop has varied curls, acceleration and uneven flicker. It shares the
accepted Fireball palette and hard-alpha pixel treatment. Sixteen exported frames
are embedded in both desktop renderers, anchored to the current caster position.
Solo and LAN use a host-created effect per confirmed cast; reflection does not
replay it. Body-center projectile spawning and combat timing remain unchanged.
The user accepted the aiming-time gathering and instant release as the baseline
after reviewing the updated game.

### Fireball clash — accepted and integrated

The user approved Fireball-on-Fireball clashes as part of normal combat. The
[spell lab](godot-spells/README.md) retains the source and `--play-clash` preview.
Two Fireballs produce the accepted burst, twelve visual mini-Fireballs and a
shockwave dealing half-Fireball damage once per reached player, including the
casters. The mechanic is enabled in solo/LAN play with host-authored damage and
replicated clash visuals. The separate casting/launch baseline is described above.

### Fireball flight — finished and integrated

The new [spell animation lab](godot-spells/README.md) starts from a separate
Godot project. `./projects/art-animation/spell-godot.sh` opens Fireball for
editing; `--play` shows an enlarged animated study and a moving game-scale
preview. The user accepted the organic pixel flame and embers, then requested
final polish and game integration. The final eight-second animation exports
96 transparent frames and is used in solo practice and LAN presentation.
An in-game review led to a 1.25x visual scale for readability.
`spell-godot.sh --play-impact` opens the new impact baseline: the user accepted
the clean burst and requested lingering organic residue plus a fire-hit cue
on the struck player. Both are exported into the game, with 1.10s aftermath and
0.65s player feedback. At the user's request, glowing clothing embers remain
attached as the player moves; the workshop demonstrates this on a moving target.
The casting/launch baseline is now integrated. The user wants questions
and visible updates during future animation work.

### Character animation — previous focus

The current default is the **original reference mage**, separated into 19
exclusive source-pixel cutouts and rejoined as a connected 2D Godot rig.
`./projects/art-animation/godot.sh --play` shows the animated mage beside the
original, with a separated-parts gallery, part isolation, exact rest pose and
playback/scrub controls. The editable four-second idle adds breathing, head/hat
follow-through and cape sway while keeping the soles fixed. Native GPU rest
comparison reports zero differing pixels; source reassembly, seams, triangle
winding and loop continuity pass. Motion approval remains pending. See the
[reference rig guide](godot-rigging/reference_mage/README.md).

### Earlier cloth study

Current tool: [Godot character rig lab](godot-rigging/README.md), installed at the
user's request. The original pixel character now instances the reusable cloth
cape through a shoulder attachment. Broad placeholder body collisions were
removed after they caused cloth crumpling.
Run `./projects/art-animation/godot.sh --play-cloth-character` for the combined
character preview, with a gentle resting/breathing loop, planted feet, wind,
pause/reset and stretch-resistance controls. `Resting idle` switches breathing
on/off; the head follows the chest with a slight delay and the cape follows the shoulder.
`godot.sh --cape` opens the independent
cape asset, and the preview has a cape-only study button. The combined result
awaits visual review. This is an authoring project alongside the Bevy game. The
Blender stretching/wind trials below were rejected; the new motion awaits review.

Earlier exploration: [custom Blender deformable pixel rig](PIXEL-RIG.md), built from our
layered side-view v4 mage. Blender provides reusable body-part controls; Aseprite
packages a 128px-frame idle preview. This preserves the pixel look and is an
idle style test awaiting user review, before broad limb motion and Bevy import.
The cape and hat bend as continuous weighted meshes; chest shape keys provide
breathing instead of shifting the whole sprite up and down.

Current: [six-frame idle sprite sheet](exports/characters/red-mage-idle-sheet-v3.png),
a 1536 × 1024 transparent PNG with six equal 512 × 512 cells, clearer cape
flow and delayed hat-tip movement. The [editable Aseprite animation](source/characters/red-mage-idle-sheet-v3.aseprite)
plays a 1.3-second loop. [GIF preview](exports/characters/red-mage-idle-sheet-v3.gif)
and [frame metadata](exports/characters/red-mage-idle-sheet-v3.json) are saved.
Frame alignment was corrected in the live editor, and the planted boots are
pixel-identical in all six frames. The generated source's soft alpha and
large color range remain; native pixel cleanup is a separate step.

Earlier: the [four-frame idle animation](source/characters/red-mage-idle-sheet-v2.aseprite)
plays in Aseprite as a 1.2-second loop, with four 627 × 627 frames and timings
of 400/200/400/200ms. [GIF preview](exports/characters/red-mage-idle-aseprite-v2.gif),
[horizontal atlas](exports/characters/red-mage-idle-aseprite-v2.png) and
[frame metadata](exports/characters/red-mage-idle-aseprite-v2.json) are saved.
This uses the earlier side-facing sheet; the single magenta image below is a
separate source for the manual external-video workflow.

For the manual Pixelate workflow: [single front-facing red mage source](references/red-mage-idle-source-magenta-v1.png),
fully opaque with an exact `#FF00FF` background. The square source is styled as
256 × 256 pixel art and retained at its actual 1254 × 1254 raster size.

New: [generated four-frame red mage idle sheet](exports/characters/red-mage-idle-sheet-v2.png)
with [frame coordinates and timing](exports/characters/red-mage-idle-sheet-v2.json).
This preserves the generated RGBA image at 1254 × 1254, arranged as four
627 × 627 cells in reading order. It is reference-resolution animation art for
manual processing/review, not an integrated native-resolution game sprite.

The user supplies art direction and Codex draws in the live Aseprite window.
The current direction is to follow our original concept art exclusively. The red
mage is drawn from the lower-left character lineup in
[the concept sheet](../../documents/.build/concept-art.png). The earlier ANNO-inspired
apprentice is superseded and retained only as an earlier study.

- [Red mage brief](RED-MAGE.md): current reference, source, exports and review.
- [Generated red mage reference](references/red-mage-reference-v1.png):
  right-facing character reference for the next Aseprite recreation.
- [Exact Aseprite copy](source/characters/red-mage-reference-v1.aseprite):
  original reference pixels and transparency preserved at 1293 × 1217.
- [Red mage source](source/characters/red-mage.aseprite) and
  [preview](exports/characters/red-mage-preview.png).
- [Earlier concept brief](CONCEPT-01.md): superseded study.
- [Editable wizard concept](source/characters/wizard-concept-01.aseprite).
- [Blank character template](source/characters/wizard-template.aseprite).
- [Transparent sprite](exports/characters/wizard-concept-01.png),
  [atlas metadata](exports/characters/wizard-concept-01.json) and
  [enlarged preview](exports/characters/wizard-concept-01-preview.png).
- [Aseprite workflow](ASEPRITE-WORKFLOW.md): source/export conventions and the
  planned character, animation and map handoff to Bevy.

The earlier 64 × 64 character files are static design studies. The new idle
animation retains the generated sheet's reference resolution and soft alpha;
it has not been approved as the final character style or imported into Bevy.

## Brief

Create readable wizard sprites, animation, spell VFX and arena art for the Bevy
game. Begin with a small in-motion style test using one wizard, one platform,
Fireball and Gust. The storybook-background/pixel-character mixture is provisional.
Use the shared design PDF and illustrated pages 17–21 for exploration.

## Owns

Wizard silhouette/color variants, movement/casting/hit/defeat animations, spell
sprites/effects, terrain and background artwork, export metadata and asset manifests.
Use Aseprite and its connected MCP when asset creation begins.

## Inputs and deliverables

Read [core integration notes](../core-gameplay/INTEGRATION.md) for dimensions,
state and effect semantics. Agree pixel density/pivots before large asset batches.
Deliver editable sources, PNG sprite sheets, animation names/timings and a preview
integrated with the core lab. Do not change collision sizes or spell behavior.

First gate: readable movement, aiming, Fireball and Gust on desktop and a phone-size
preview, with player silhouettes visible during effects.
