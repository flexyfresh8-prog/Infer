# Integration notes

## Combat routes
- Input: LMB = `Light` intent, R = `Strong` intent (`Pilot.luau`). The server resolves an intent to a concrete route from current route, elapsed time, held direction, air state and dash/counter windows (`Route/Routes.luau: resolve`). Legacy numbered moves (1-4, E, Z, X, C) remain addressable.
- Add a route: add an entry to `Routes.Routes` (timings `t`, `strikeAt`, `impactAt`, `followEnd`, `total`, movement/rotation profile, `slash` profile name, `follow` edges using `go`), add its name to `Motion.AttackOrder` AT THE END (ids are protocol-visible), add a Motion move with matching name, and run `tests/headless/run_all.sh`.
- Add a reaction: `Route/Reactions.luau` (profile + `Ids` entry appended at the end).
- Server: `Match.server` -> `Simulation.step` (route gating, movement, reactions) then `CombatServer.step` (blade sweep, parry/guard/hit, damage). Clients only predict visuals.

## Sanctuary / targets
- Any BasePart tagged `OF_Sanctuary` blocks combat for anyone whose position is inside its box (+6 studs vertical). The world builder creates one around the shrine courtyard and a `SpawnLocation` inside it.
- Any rigged model tagged `OF_Target` (with Humanoid + HumanoidRootPart) is hittable and regenerates. Tag `OF_Dummy` makes the client animate it with the R6 system.

## VFX
- Everything flows through `VFX/Director.luau`. Per actor: `attach`, `update(a,dt,stamp)`, `detach` (hooked in `Runtime.luau`). Strike confirmations arrive via the `Strike` RemoteEvent: `(kind, attacker, victim, reactionId, point, routeId, power)`.
- Add a slash look: add a profile in `VFX/SlashProfiles.luau`, reference it from a route's `slash` field. `tests/headless/vfx_tests.luau` checks coverage/distinctness.
- Quality: `Director` scales by `FX.quality * LOD` and `Config.Settings.EffectsReduced`.

## World
- `World/Layout.luau` is pure data (testable headless). `ServerStorage/World/Builder.luau` builds terrain and parts from it. `World/Atmosphere.luau` is the client atmosphere started from `OneFrameClient.client.luau`.
- Props: tag a BasePart `OF_Destructible` (attribute `Hp`, default 2) to make it breakable by routes.
- Tags used: `OF_Sway` (client wind sway, nearest 110 within 150 studs), `OF_Float` (anomaly shards), `OF_Sanctuary`, `OF_Target`, `OF_Dummy`.
