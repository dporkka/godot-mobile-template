# Swarm Rescue — experimental game module

An original portrait, offline lane-rescue game module for the existing template.
The goal is to guide a fleet of rescue drones through 18 sectors, balancing
rescuing stranded drones against collecting signal points while avoiding storms.
Each sector contains exactly one rescue, one signal and one storm route.
Drag or tap a lane. Rescue adds up to six drones, signal scores the current
fleet size, and a storm removes ten drones. The mission ends on an empty fleet
or after the final sector. The fleet is capped at 72 so render work is bounded.

## Try it locally

Run `make smoke-rescue` to exercise a complete mission in the existing shell
without changing the default project configuration. The test fails on an early
loss even if a game-over screen was reached.

Keep the default Hop demo as-is in the canonical template. In a disposable
checkout, change only `[game] scene` in `game.cfg` to
`res://games/swarm_rescue/swarm_rescue.tscn`, then run:

```sh
make config
make test
make smoke
make capture
```

For Android, configure the required SDK and matching Godot export templates
as described in README first; build with `make apk`. Use a unique package name
and game branding before any store release. Ads and purchases stay disabled.

## Architecture

- Pure seeded rules: `games/swarm_rescue/swarm_rescue_rules.gd`.
- Presentation and input: `games/swarm_rescue/swarm_rescue.gd`.
- The existing game shell handles pause, retry, score persistence, and analytics.
- GUT tests exercise route reproducibility, bounds, terminal behavior, and
  completion signaling. The existing smoke driver supports either demo (10 seconds for Hop, 36 seconds and a completed mission for Swarm Rescue). CI runs both.
- All art is original programmatic geometry. No third-party game assets,
  SDKs, music, real ad IDs, credentials, or new network integrations are added.

## Before shipping

Qualify on the pinned 4.7.2 engine and a representative Android device, inspect
capture frames and safe areas, test touch latency and frame pacing, and
playtest difficulty. Confirm retention before implementing additional games or
enabling monetization. This is not a store-ready game or a change in the
template's default game.
