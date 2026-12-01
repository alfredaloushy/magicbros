# Wild Magic Academy — live project board

This file is updated as work progresses. Open it alongside the conversation to follow the build.

## Current experiment: two Fireballs clash, scatter smaller Fireballs and a shockwave

The user proposed this as an idea to test, explicitly not final, and clarified
that the trigger is two Fireballs colliding with each other. The first version
is an optional solo trial: the two original shots cancel, with the existing
burst, twelve outgoing mini-Fireballs and a 0.35s pressure wave. The user liked
the visual result and requested half-Fireball damage from the wave. It now
deals one `fire_damage * 0.5` hit per reached player, including both casters
(12.5 HP by default), with normal protection and no push/self-damage reduction.
Mini-Fireballs remain visual and do not recursively create more Fireballs.
Normal wall/player impacts retain the existing baseline.

Launch `projects/core-gameplay/run.sh --bevy --fireball-clash`; the dummy starts
firing, and F6 toggles the idea for comparison. The mode is disabled by default,
persists across practice reset and is excluded from LAN sessions/wire state.
The Godot source is isolated in `fireball_clash.tscn`, with `--play-clash` for
the two-shot preview and separate `--export-clash` wave assets.

Swept relative-motion collision tests pass, including fast crossings, near
misses, prior wall/player hits, simultaneous contacts and expiry. Baseline
regressions, experiment cleanup/CLI guards, Godot export and three GPU review
captures pass. The experimental game is open for human testing; visual/gameplay
acceptance and further tuning remain open. New tests cover once-only half damage,
both casters, protection, the exact radius boundary and disabling pending waves.

### Previous baseline: Fireball impact, organic residue and attached player embers

The user accepted the clean explosion baseline, then requested residue embers
and a fire-specific hit cue, with embers remaining on the player during movement.
The Godot workshop now shows a moving target: the fast 0.28s flash/flame burst
gives way to irregular drifting residue over a 1.10s cosmetic clip. A separate
0.65s hit overlay adds warm flash, small flame licks, shedding sparks and ember
flecks attached to the wizard's clothing/current body position.

Both effects are exported and integrated into the shared desktop/Bevy renderer.
Damage and knockback still occur once at contact. The host starts the player
feedback only for positive Fireball damage that passes protection, refreshes it
on repeat hits and clears it on defeat/respawn. No burn damage or new gameplay
status is added. Protocol v2 replicates the timer; impact art draws behind terrain.

The burst was accepted as a baseline. Residue/player feedback were also accepted
as a baseline, with the requested attached clothing flecks now implemented.
Godot export checks and three native GPU phase captures pass; gameplay/render
regressions cover expiry, no burn damage, moving-player attachment, terrain
occlusion and host/client snapshot agreement. Follow-up in-game visual review
remains separate from those checks. Casting/launch is still future work.

### Previous milestone complete: organic Fireball flight integrated into the game

On 2026-12-01 the user requested moving from character animation to spell
animation, starting with Fireball in a clean Godot project, with questions and
live visual updates throughout. The selected direction is pixel fire with a
bright core and trailing embers, starting with flight and trail.

The user accepted the organic ember motion and requested final polish and game
integration. The final Godot source keeps a 20px flame tail and 14 irregular
ember emitters in a compact 24px trail envelope, with subtle asymmetric flicker,
core movement and varied cooling. Its seamless eight-second loop exports 96
transparent frames at 12 FPS, with a fixed head pivot and verified hard alpha.

Both the desktop harness and Bevy game now embed the exported pixels. Shots
orient with velocity and animate from authoritative lifetime and stable ID, so
Gust returns and received LAN snapshots retain consistent presentation. Returned
shots have a teal ring. Following in-game user feedback, the final visual scale
is 1.25x. Collision and combat tuning are unchanged.

The game was opened and an actual Fireball cast was captured and inspected.
Core/harness checks, full Bevy tests/strict Clippy/build and Godot export checks
pass. The user reviewed the initial in-game scale and requested enlargement;
the larger build is available for follow-up playtesting. Casting/launch and
impact animation remain separate future work. See the
[spell lab guide](projects/art-animation/godot-spells/README.md).

### Previous milestone: original reference mage separated and animated in Godot

The original 1293 × 1217 reference now has a structured 19-part native 2D rig,
using exclusive source-pixel cutouts and shared mesh deformation at every seam.
`godot.sh` opens its authoring scene; F5 runs a live/reference comparison with
a separated-parts gallery, part isolation, exact-pose reset and animation
controls. The editable four-second idle adds breathing, head and hat
follow-through, cape sway and small sleeve motion with planted soles.

Source RGBA reconstructs byte-for-byte with zero duplicate pixels. Native GPU
rest renders match at every pixel after disabling Godot alpha-border correction
on these textures. All 121 keys at maximum strength preserve seam alignment,
positive triangle areas, fixed soles and continuous loop pose/velocity. The
existing rig and Jolt cloth regressions also pass. The workshop and eight native
animation poses were captured, with selected poses visually inspected. User
motion acceptance and Bevy integration remain pending. See the
[source guide](projects/art-animation/godot-rigging/reference_mage/README.md).

### Earlier resting character with reusable Godot cape

The user requested keeping the cape as a separate asset and attaching it to the
character. `mage_with_cape.tscn` now instances the original `cape_world.tscn`, with
a shoulder attachment and original pixel
layers for the character. `--play-cloth-character` opens `character_preview.tscn`; the cape-only study
remains available for independent editing. A 3.6-second editable `resting` loop
now gives the torso gentle breathing about the belt and the head delayed motion,
with planted feet. The shoulder follows the breath while the cape simulates freely.
Moving-shoulder, breathing, loop continuity and shared pause checks pass.
Combined presentation review and Bevy sprite integration remain pending.
Placeholder body collision volumes were removed after the user reported cape
crumpling; they changed the flat cloth's response and are not part of the asset.

### Cape-only milestone

At the user's request, Godot Editor 4.7.2 is installed and a separate
[2D rigging project](projects/art-animation/godot-rigging/README.md) now uses our
Aseprite textures. It has ten editable bones, normalized mesh weights and a
cape-wave preview with play/reset/breeze controls. The user found that motion
insufficient and requested that the cape be developed independently first.
That milestone introduced a cape-only native Jolt soft-body simulation, with a pinned collar,
whole-surface wind response, stiffness controls and the original pixel texture.
The independent asset remains available alongside the combined preview. The character rig's rendered
rest pose matches the source pixels exactly.
The user rejected the earlier Blender cape stretching; that is not an approved
animation. The Godot motion still needs visual review, and Bevy integration
remains pending. Bevy continues to own gameplay; the Godot lab is for art authoring.

### Earlier Blender study

The user requested a custom pixel-style character after reviewing a downloaded
3D rig. A [Blender pixel mesh study](projects/art-animation/PIXEL-RIG.md) now
uses the existing layered v4 artwork, with twelve controls and a one-second idle.
The user's cloth feedback replaces separate cape/hat tiles and height-only
motion with continuous weighted bending and chest-expansion shape keys.
The neutral render matches the source pixels exactly; hard alpha, the original
27 opaque colours, fixed boots, frame timing and atlas handoff pass validation.
User visual review, hidden-joint cleanup, full movement animation and Bevy import
remain pending. Earlier art milestones below are retained as historical context.

Two-computer Wi-Fi testing is paused at the user's request until a second
computer is available. The host is stopped and its temporary firewall rule has
been removed. Art exploration proceeds alongside the pending network gate.

| Part | Status |
| --- | --- |
| Read design document and earlier Godot prototype | Complete |
| Separate development projects | Complete: five project directories with scope/handoff briefs |
| Bevy ECS simulation | Implemented; 51 gameplay tests pass |
| Run, double jump, directional dash, solid platforms | Implemented; regression tests pass |
| World-space aiming and spell switching | Implemented |
| Fireball, explosions, damage, knockback | Implemented; regression tests pass |
| Fireball flight artwork | Organic Godot animation finished; 96-frame export integrated in both desktop renderers; 1.25x gameplay scale |
| Fireball impact and hit feedback | Integrated baseline: fast burst, 1.10s residue and 0.65s player-attached flame/ember feedback; no burn damage |
| Gust push and projectile return | Implemented; regression tests pass |
| Gust knockback tuning | Fixed 850 launch, minimum 500 upward lift, 0.2s forced motion; 190-unit range |
| Gust movement slow | In-range hits reduce run/dash speed and dash reach by 30% for 1 second; timer shown |
| Defeat, protection and automatic respawn | Implemented; regression tests pass |
| Offline desktop test window and basic HUD | Builds; CLI/render/input regressions pass; snapshot reviewed |
| Full Bevy renderer adapter | Bevy 0.18.1 downloaded; build, twelve adapter tests and strict Clippy pass |
| Bevy window startup | Running on NVIDIA GTX 1650 / Vulkan after graphics library fix |
| Core baseline | Accepted by user after local playtesting; tuning retained |
| Formatting and static checks | Pass: rustfmt, Clippy with warnings denied, shell syntax |
| Input timing, jump/dash and counter-return fixes | Verified by regression tests |
| Repeatable setup | `run.sh` and `check.sh` use a persistent project-local Cargo cache |
| Airborne dash charge | One per flight; landing restores charge; cooldown retained |
| LAN host/join | Implemented in Bevy; manual IP, TCP 24560; exactly two players |
| Shared combat state | Host-authoritative movement, spells, Gust status, health and respawn |
| Protocol/input correctness | Stable IDs, sequencing, respawn generations, bounded framing and timeouts |
| LAN verification | Real loopback combat tests pass; host/client GPU screenshots inspected |
| Physical network/device gate | Two computers on Wi-Fi and Android/iOS playtests still pending |
| Aseprite art workstream | Live editor connected; first wizard concept, rigged template and PNG/JSON handoff prepared |
| Character style | Original concept sheet only; red mage revised to a right-facing profile with realigned body proportions; awaiting user review |
| Idle animation | Six-frame v3 idle: cape/hat follow-through, aligned 512 × 512 frames, identical planted boots, 1.3s loop; Aseprite source and GIF/PNG/JSON saved; earlier four-frame version retained |
| Native-pixel cleanup and map artwork | Pending visual review and in-motion scale test |

## Development projects

- `projects/core-gameplay/` — active: movement, combat, collision and respawn.
- `projects/art-animation/` — Fireball flight and impact/hit baselines integrated; casting, character and map work remain.
- `projects/multiplayer/` — implemented authoritative host, input transport and synchronization.
- `projects/ui-audio/` — HUD, menus, feedback, audio and eventual touch controls.
- `projects/mobile-builds/` — Android/iOS packaging, device testing and performance.

Shared design reference: `documents/Wild_Magic_Academy_Design_Draft.pdf`.
Later decisions in the conversation supersede the draft: Bevy is selected; Android and iOS are targets.

## Current constraints

Full Bevy 0.18.1 and its locked dependencies are cached. Desktop startup has
been verified, but the user reported an unresponsive host window during Wi-Fi
setup. No second computer connected; further diagnosis was deferred when the
test was stopped. Two-device Wi-Fi playtesting remains unverified.
The core uses Bevy ECS; both the full Bevy adapter and the winit/softbuffer harness
exercise that same simulation with placeholder graphics.
The existing Godot project remains available as a reference.

## Latest verification

- 77 tests pass: 51 baseline gameplay, ten experimental clash, five shared
  input/clock and eleven desktop CLI/render.
- Twelve additional full-Bevy adapter tests pass; its strict Clippy check and build pass.
- Fifteen LAN tests pass, including six real TCP loopback cases and stalled-input
  handling. Total: 104 tests across core/harness, Bevy adapter and LAN package.
- Godot export verifies 96 transparent frames, clear borders, a bright fixed
  pivot and identical zero/eight-second poses. Fireball render tests cover
  aiming/pivots, animation, returns and identical LAN-converted presentation.
- Impact/hit exports verify hard alpha, unclipped frames and transparent endings.
  New regressions cover player attachment, residue lifetime, terrain occlusion,
  protected/Gust hits, feedback clearing and unchanged health after the initial hit.
- Includes a 12,000-tick combat soak and regressions for missed clicks, thin-wall
  shots, dash/jump consumption, dash knockback, counter-returns and resize aiming.
- `projects/core-gameplay/check.sh` passes from the project-local Cargo cache.
- Offline desktop binary builds and generates a 1280 × 720 preview successfully.
- Preview: [core gameplay lab](projects/core-gameplay/preview.png).
- Preview inspected: arena, player/dummy, health, spell selection, controls and training status are legible.
- Full Bevy compiled successfully and created the playtest window using NVIDIA
  GeForce GTX 1650, driver 595.71.05, Vulkan. The LAN host is currently stopped.
- Fixed Wayland build-time library discovery with runtime loading, and fixed
  NixOS GPU discovery by exposing the Vulkan loader and graphics driver libraries.
- User accepted the locally tested core baseline and requested the LAN milestone.
- Two actual Bevy windows connected on loopback. GPU captures were inspected:
  each has its correct YOU label, own HUD, peer actor and connected status.
- Loopback tests confirm shared Fireball damage/defeat/respawn, Gust launch/slow/
  reflection, disconnects, extra-player rejection and continued unfocused hosting.

## Next concrete action

The forward plan is in [ROADMAP.md](ROADMAP.md), from real Wi-Fi validation through
mobile controls, a polished combat slice, complete matches, expanded combat and
release hardening. Each milestone has an explicit pass condition.

Test the optional Fireball-on-Fireball clash, compare with F6 and record the
user's feedback before changing the baseline. Fireball casting/launch or Gust
can follow next. Flight and the impact/hit baseline remain available.

Character work is set aside for now. Its next steps remain: review the
original-reference mage in the Godot workshop. Compare the
exact reference pose, inspect the 19 separated parts and review the four-second
resting loop. Refine the connected cape/hat/head motion with the user, then
plan articulated movement and an export handoff. The earlier six-frame
Aseprite sheet remains available alongside this rig. Continue running and a
small courtyard sample using the
[art workflow](projects/art-animation/ASEPRITE-WORKFLOW.md). The art is not yet
integrated into Bevy. The front-facing magenta image remains a separate source
for the user's manual external-video workflow.

To host, run `projects/multiplayer/run.sh host`; join with
`projects/multiplayer/run.sh join HOST_IP`. Use 127.0.0.1 for two windows locally.
Follow `projects/multiplayer/PLAYTEST.md` on two physical computers next and record
client responsiveness. Client prediction/interpolation are not yet implemented.

For solo practice, run `projects/core-gameplay/run.sh --bevy`. For the complete
download/build/check/launch flow, use `bevy-playtest.sh`; its output is logged to
`.cache/logs/bevy-playtest.log` inside the core project.

Code fixes are detailed in [FIXES.md](projects/core-gameplay/FIXES.md).

Phones, hotspot/no-internet validation and the broader release features remain
separate milestones. Loopback evidence does not mark those gates complete.
