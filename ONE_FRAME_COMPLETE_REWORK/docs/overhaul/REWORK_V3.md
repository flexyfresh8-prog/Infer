# ONE FRAME — Rework v3 (animation / VFX / procedural world / flight)

Script-only pass built on the existing server-authoritative kinematic simulation + client
prediction + authored combat routes. Append-only network IDs and route timing preserved.

## Flight (new, server-authoritative, deterministic)
- Flight.luau: pure state machine (none/takeoff/cruise/hover/landing); authored accel curves,
  momentum, banking, pitch, hover altitude hold, braking, ceiling clamp, exertion gating
  (forced landing + re-takeoff lock), reaction abort. Integrated into Simulation.step.
- Presentation fields packed by Protocol. Pilot: F toggle, Space/Ctrl vertical, Shift boost,
  wider flight camera range. Locomotion flight pose layer. VFX/FlightFX + Director phase edges.
- Camera: fixed dead Scriptable bail (shake/FOV now apply) + flight FOV. Wind flight mode.

## VFX
- Pool heavy-burst priority steal; FX/CombatFX pooled fading ground scars; Sound flight voices
  (built-in client sounds, no invented asset ids).

## Procedural world
- Adaptive terrain (2-stud inside play radius, 4-stud outside); new lake, second bridge +
  village->temple road loop, two watchtowers, 3-tier cascade waterfall; CanQuery=false on decor.
- Atmosphere: region-aware fog, weather/rain cycle, night fireflies (bounded, quality-scaled).

## Animation
- Idle stance selection from packed state; fixed undefined drawId global in buffer condition.

## Validation
- Headless Luau CLI: 78/78 tests pass (combat 22, expansion 11, flight 16, prop 8, vfx 6,
  world 5, worldv3 10). All 48 bundled modules compile (syntax gate).
- Roblox Studio runtime testing NOT performed (no Studio here). Visual modules syntax-checked
  and implemented, not runtime-verified. Flight/world pure logic unit-tested.

## Commits
- 82f85ab2 flight state machine + world v3 + tests
- 21f80d1f ONE FRAME: Complete animation, VFX, procedural world and flight rework
