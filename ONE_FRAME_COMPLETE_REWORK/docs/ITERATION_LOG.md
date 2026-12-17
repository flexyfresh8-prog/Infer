# Iteration log

Environment: Linux sandbox, stock Luau CLI (luau, luau-analyze, luau-compile), python/matplotlib. NO Roblox Studio/runtime: the "launch -> screenshot -> critique" loop could not be performed. The loop that WAS possible was edit -> compile -> headless simulation tests -> fix. No screenshot of the game exists, and none is claimed.

| # | Change | Evidence | Problem found | Fix |
|---|--------|----------|---------------|-----|
| 1 | Inspected export (34 scripts): kinematic 60Hz server sim, client IK/gait, authored Motion moves. No damage, sanctuary or world existed. | source read | Prompt assumptions did not match the project | Built CombatServer, sanctuary tag, world |
| 2 | `Route/Routes.luau`, `Route/Reactions.luau`, Simulation rewrite of attack gating/movement | headless tests | Route follow field `to` collided with window `to` -> renamed target to `go` | fixed, tests pass |
| 3 | Riposte/Swing not in `Motion.AttackOrder` | test "every route addressable" failed | ids missing | appended at end (ids 15,16) |
| 4 | Reaction/route movement under-delivered distance via acceleration | distance test failed | accel-limited velocity | direct authored velocity, midpoint sampling |
| 5 | Input buffer timing | buffer test failed | lead .22 too wide, allowed early cancel | BufferLead .16 |
| 6 | Parry follow window beyond total | graph coherence test | window > total | clamped |
| 7 | Server `CombatServer` + `Strike` broadcast | compile only | n/a | needs Studio |
| 8 | VFX framework (Pool, Slash, Wind, CombatFX, Director) | compile + data tests | none in data; visuals unverified | needs Studio |
| 9 | Fixed Strike remote lookup (was ReplicatedStorage root, remote lives under OneFrame) | code review | would have never connected | `root:WaitForChild("Strike")` |
| 10 | World Layout | headless validate + top-down plot (`docs/world_layout_validation.png`) | first layout validated clean; plot showed roads/zones/river consistent, lab untouched | none |
| 11 | Locomotion weight term | compile only | n/a | needs Studio |

| 12 | Sound bank, destructible props, StopDecel 119->82, suppress duplicate landing dust, SimulationChecks Light/Strong cases | headless: all pass | none new | visuals/audio need Studio |

Final headless state: 33/33 pass; all `src/**/*.luau` compile.


## Iteration v2 (second autonomous pass)
- Change: completed sword lifecycle (6 variants got body weight + gameplay reachability), added
  aerial finisher Plunge, parry-counter follow-ups, authored Recovery get-up, context draw/sheath.
- Why: audit found 6 lifecycle moves were arm-only and unreachable; aerial/parry chains dead-ended;
  no get-up reaction; a shipped test failed.
- Validation: built a from-source Luau runner; ran headless suites. Fixed pre-existing buffer
  dead-zone bug (BufferLead .16->.10). Result: 44 passed / 0 failed (combat 22, vfx 6, world 5,
  expansion 11).
- Still wrong / unverified: all visual playback (no Studio runtime here). New keyframes are drafts.
- Next: Studio visual tuning pass (see LUNA_HANDOFF v2 roadmap).
