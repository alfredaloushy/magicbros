# LAN protocol v4

TCP carries UTF-8 JSON packets preceded by a four-byte unsigned big-endian payload
length. Maximum payload is 64 KiB; receive/send queues are bounded to 256 KiB.
Each poll processes at most 64 messages and bounded accepts. Partial reads/writes
and coalesced messages are handled. Invalid frames/messages or socket errors end play.

## Handshake and direction

1. Client sends `Hello { version: 4 }`.
2. Host assigns slot 1 and returns `Welcome { version: 4, slot: 1 }`.
3. Host sends initial `State`, then one after every four ticks (30Hz).
4. Client sends `Input` at up to 60Hz.

Host owns slot 0 and waits to simulate until the handshake. Queued host actions
are cleared at join. The client cannot choose a player ID; extra peers are closed.
Both sides validate version/message direction. Bump VERSION for incompatible changes.
Version 4 adds the FireballLaunch effect variant to the existing clash and hit state.
Update both peers together; older clients are rejected during the handshake.

## Controls

`Input { sequence, generation, command }` carries movement, world aim, jump/dash/
switch edges, selected spell and cast. The host accepts monotonic sequences and
reports the last received sequence in `State.acknowledged_input`.

Respawn generation must match the host actor. Old-generation commands/held actions
are discarded, and movement/aim is sanitized. No input variant supplies position,
health, tuning, projectile spawns or hit results. Edges execute once; held controls
persist between packets, and short cast presses survive coalesced press/release.

After 250ms without valid input the host clears held controls and pending edges.
Five seconds without peer messages, a socket failure, or either app closing ends
the session. LAN apps continue polling/simulating unfocused, with neutral local
controls; solo practice retains pause-on-focus-loss.

## Authoritative state

`State` includes tick, input acknowledgement, tuning, both Actor/Body records,
projectiles, terrain, transient effects, clashes and diagnostic counters. Complete state
replaces the previous client view; clients do not run the combat simulation.

Slots 0/1 identify players. Projectile IDs are monotonic u64 values, with current
owner/original caster encoded as player slots. No ECS Entity bits cross the wire.
Reflection changes current owner while preserving original caster, following the
existing core counter-return and self-damage rules.

Health, velocity, ground/jump/air-dash state, cooldowns, protection, Gust slow/
launch timers, Fireball hit-feedback timer and respawn generation all come from
the host. `fire_hit_left` is cosmetic: it adds no damage, stun or protection.
Fireball impact effects remain in state for 1.10 seconds so residue can fade,
while damage and knockback still resolve once at contact. Client state accepts
two players with valid tuning and bounded object counts. Older/equal ticks are
ignored after the first state. Entity fields in client presentation snapshots are
placeholders: never feed them back to a simulation or treat them as network IDs.

`FireballLaunch { direction, slot, generation }` effects last 0.18s per confirmed
Fireball cast. Their remaining time is preserved across snapshots; render at
that age, attached to the current matching living caster's hand along recorded
aim. An immediate collision can remove the shot while retaining its release.
Existing projectiles and Gust reflections never create client-side launches.
The renderer suppresses effects for defeated or respawned casters. Input and
projectile spawning retain their existing timing; this is cosmetic only.

Gust's cast effect now remains for 0.60s so its wind can decelerate and fade.
Its `left`/`duration` already travel in transient effects. Body-attached wind
uses existing `gust_launch_left` (0.20s by default), preserving instant combat,
protection, slow and reflection. No new field or protocol version is needed.

Clash records carry position, remaining lifetime and visual seed. The host alone
tracks which actors a wave has reached and applies half-Fireball damage once;
that private hit history and ECS Entity values are never sent. Clients rebuild
render-only clashes from each accepted snapshot. State bounds include at most
128 clashes, with finite positions and valid positive lifetimes.

No lockstep determinism, replay, prediction, deltas or stable audio-event stream is
implemented. Visual effects use the latest full state; audio/event IDs are future work.

## Lifecycle

Joining uses a timeout-bounded worker thread so rendering cannot block on connect.
Established sockets are nonblocking with TCP_NODELAY. Protocol/queue/socket/timeout
failures freeze the last view with SESSION ENDED in the HUD and a terminal error;
the client never substitutes local gameplay. Reconnect/host migration are deferred.
