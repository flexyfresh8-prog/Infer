# Testing

## What was actually run (headless, stock Luau CLI, no Roblox)
```
cd ONE_FRAME_COMPLETE_REWORK
LUAU=/path/to/luau tests/headless/run_all.sh
```
`build_bundle.py` bundles the pure modules with a tiny Vector3/CFrame shim, then:
- `combat_tests.luau` (22, includes the in-Studio `SimulationChecks` module run headlessly): route graph coherence; authored movement distance; buffering; anti-cancel; dash-cancel; directional variants; heavy/finisher transitions; rotation lock; reaction selection/determinism/launch/knockdown; parry -> riposte window; protocol round-trip; intent sanitising; determinism; 60k-input fuzz for illegal transitions/NaN.
- `vfx_tests.luau` (6): every route's slash profile exists; events ordered and trail never precedes strike; heavy > light; profiles distinct; value ranges.
- `world_tests.luau` (5): deterministic layout; validation (bounds, river, lab keep-out, slopes, bridge, road connectivity); lab floor stays y=1; heights finite; river bed below water.
Plus `luau-compile` on every `.luau` in `src/` (syntax only).

Last result: 33 passed, 0 failed. See ITERATION_LOG.md.

## What was NOT run
Nothing was run inside Roblox. No screenshots or animation captures exist. See KNOWN_LIMITATIONS.md and the Studio checklist in LUNA_HANDOFF.md section 9.

## Studio verification checklist (manual)
1. Play: world builds without warnings (`[OneFrame World]` prints stats). Output shows layoutErrors=0.
2. Walk/sprint: helical wind builds with speed, fades on stop; no static bubble; leaves/dust at feet.
3. LMB chain: trail starts at the strike, never before; heavy (R) differs from light; finisher largest.
4. Cancel a swing with dash/hit: trails vanish immediately, no residue after death/respawn.
5. Parry/block/guard break/hit: distinct effects, camera kick only for the local player.
6. Sanctuary: stand inside the courtyard, swing at a dummy within bounds: no damage.
7. Performance: MicroProfiler with 6+ actors; `Director.stats()` peak vs 16 pooled bursts.
