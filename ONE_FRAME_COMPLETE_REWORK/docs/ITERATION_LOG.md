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


## Iteration v3 — MAP GENERATION OVERHAUL (Layout.luau + Builder.luau)
- Inspected the full generation contract: Layout (pure data/math, headless-validated) -> Builder
  (Terrain FillBlock + Parts). Preserved lab, zones, roads, river, bridge, sanctuary, tags, B.build entry.
- Terrain: replaced the weak radial-only heightfield with a domain-warped multi-octave field + a dominant
  north-east range + a south-west dry valley; layered subsurface/surface voxels so cliffs show soil/rock.
- Composition: added rice paddies (flat Paddies zone), a still pond (levelled pad), stone staircase to the
  temple, a village well, a torii processional avenue, maple groves, and a 150-tree Poisson-disc mixed
  forest (pine/maple/oak) with elevation-based density. No uniform scatter.
- Architecture: reusable gableRoof() with overhang, upturned eave tips, brackets, ridge + gold caps;
  houses now use it (roof slope sign verified). New builders: ricePaddy, pond, stoneStairs, mapleTree,
  forestTree, well. Waterfall gains a plunge pool.
- Lighting/FX: added ColorCorrection, restrained Bloom, subtle DepthOfField, Sky; kept the violet night
  Atmosphere. Budgeted sakura/maple petal + pond mist emitters (Config.ParticleRate cap); PointLights capped at 26.
- Validation: world_tests 5/5; full suite 44/44 from the pushed tree; Builder syntax-checked via the Luau
  runner; generate() validate errors = 0; rim height(256,256)=118.7 (snow-capped mountain wall).
- STILL UNVERIFIED: 3D appearance (no Roblox Studio runtime here). Roof/eave orientation, terrain material
  transitions, particle density and lighting balance need a Studio visual pass. Not claiming visual inspection.


## Iteration v4 — ADVANCED MAP RECONSTRUCTION
- Deep audit found an interconnected defect I had introduced in v3: server-side OF_CC/OF_Bloom/OF_DOF
  duplicated the client World/Atmosphere post stack (double grading/bloom/DOF). Removed server post-FX;
  Atmosphere owns grade/bloom/DOF/sunrays client-side (quality-scaled). Server keeps base light + Atmosphere + Sky.
- Terrain engine: added rocky plateaus (discrete flat tops) + irregular cliff bands (partial height quantization)
  in the NE pass; biome-aware materials (moisture noise -> LeafyGrass forest floor vs Grass grassland), gravel
  banks (Sand) beside water, scree (Slate) at cliff feet; set Terrain water color/transparency/reflectance/waves.
- Regions: L.region() -> Forest/Bamboo/SakuraValley/ShrineMountain/Village/RiverFalls/Grassland/RockyPass drives
  forest kind + density and ground-cover type. Distinct, connected regions instead of uniform scatter.
- Architecture: curved 2-segment gable roofs (steep upper -> shallow upturned eave); houses gain engawa veranda,
  shoji window grids, timber bands, stepped entrance + door frame + noren; shrine uses the curved roof; pagoda
  tiers now use curved hip roofs with upturned corners.
- Detail: 180 Poisson-spaced ground cover (fern/tuft/bush/scree by biome), 14 fallen logs, 3 zen stone arrangements.
- Engineering: L.Params budgets; B.reset() for cleanup/regeneration; overlap prevention via shared Poisson grid.
- Validation: world_tests 5/5 (incl. heights bounded), full suite 44/44; Builder syntax OK; validate errors 0;
  counts forest 150 / groundcover 180 / logs 14 / stones 3 / maples 24 / paddies 4; rim 123.
- STILL UNVERIFIED: 3D appearance (no Studio runtime). Curved-roof continuity, cliff banding, material transitions,
  water look need a Studio visual pass. Not claiming visual inspection.


## Iteration v5 — REALISTIC PROP GENERATION & POPULATION ENGINE
- New module ServerStorage/World/Props.luau: 45 multi-part prop builders (village/shrine/forest/road/river/
  storytelling) with material variation, wood-tone jitter, moss/weathering, 3 variants + scale variation.
  Examples: cart (frame + 2 spoked wheels + axle + handles + cargo), stone lantern (base/pedestal/post/housing/
  roof/cap + light), crate (individual planks + corner reinforcement + lid).
- Layout.planProps(W): intelligent, region-aware placement plan (pure data, headless-validated). Specialized
  placers per region; spatial-grid spacing; house/door/walkway/road-centre/river exclusions; slope limits;
  biome density; deterministic seed. ~240 props, 44 kinds placed.
- Props.populate(plan,ctx): raycasts straight down onto Terrain only (props never stack on props/structures),
  falls back to L.height, pcall-guarded per prop, batched yields. No per-frame scripts (OF_Sway reused).
- Wired into B.build after terrain + structures; stats report prop count. B.reset clears the Props folder.
- New tests/headless/prop_tests.luau (8): determinism, validate, count/variety, builder coverage, lab/river/road
  exclusion, min spacing, region coverage, scale/variant variation.
- Validation: full suite 52/52 (combat 22, vfx 6, world 5, expansion 11, prop 8); Props + Builder syntax OK.
- STILL UNVERIFIED: 3D appearance/proportions in Studio (no runtime). Geometry is authored, not visually inspected.
