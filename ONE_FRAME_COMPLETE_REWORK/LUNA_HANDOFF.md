# LUNA HANDOFF: ONE FRAME complete rework

Read `docs/KNOWN_LIMITATIONS.md` first. The headline: this rework was written and validated WITHOUT a Roblox runtime. Logic (routes, movement, reactions, protocol, layout) is covered by headless tests (33 passing). Everything visual is unverified.

## 1. Original architecture
- Server (`ServerScriptService/Match.server`): per-player fixed 60Hz kinematic sim (`Simulation.step`), HumanoidRootPart anchored and driven by the sim; receives sanitized `Intent` packets (`Protocol.sanitize/enqueue`); sends 20Hz `Frame` snapshots (f32 buffer, `Protocol.pack/unpack`).
- Client (`Runtime.luau`): builds an actor per R6 model (`Rig` six Motor6Ds, `Equipment` weapon, `Cloth` cape, `Locomotion` procedural gait + IK), `Prediction` predicts/reconciles the local player, `Motion` + `Combat` hold authored attack timing and body poses, `FX` is a pooled client effects set, `Contact` does sword-vs-sword clash, `Pilot` input.
- Studio-only: `OneFrameLab` (practice floor x +-42 z -62..18, sprint track, steps, dummies), `Console/Instrument/Probe` diagnostics, `*Checks` + `UnitTest`.
- There was no damage, no sanctuary, no world.

## 2. Major modifications
1. Combat is now authored routes (`Route/Routes.luau`) with server-resolved intents `Light`/`Strong`.
2. Controlled reaction library (`Route/Reactions.luau`) replaces any physics-driven response.
3. `Simulation.luau`: route gating, buffering, cancel windows, authored movement/rotation profiles, reaction displacement, poise, invulnerability, counter window. `Protocol.luau` packs the new state. `Motion.AttackOrder` extended with Riposte, Swing (appended; ids 15/16).
4. `ServerStorage/CombatServer.luau`: sanctuary, targets, blade sweep, parry/guard/hit, damage, `Strike` broadcast; wired from `Match.server`.
5. Client: `Pilot` bindings, `Prediction.syncReaction`, `Runtime` hooks into VFX Director, `Locomotion` weight term, `FX`/`Equipment` colors moved to the palette, legacy wind/charge in `FX:motion` gated off when Director owns the actor (`a.v`), `Config` Effects/Hitstop now true, `Console` help text.
6. New VFX framework (`VFX/*`), new world (`World/*`, `ServerStorage/World/Builder`, `World.server`, `StarterPlayerScripts/OneFrameClient.client` atmosphere hook). `default.project.json` (Rojo).

## 3. New scripts and responsibilities
- `Route/Routes.luau`: route data + pure functions `resolve, canStart, canDash, movement, turnLimit, hitActive, parryActive, guarding, events, relative`. Intents ids = `#AttackOrder+1/+2`.
- `Route/Reactions.luau`: `select(hint,ctx)`, `sample(name,t,...)`, `poise`, `stunned`, `attackLocked`.
- `ServerStorage/CombatServer.luau`: `init(remote)`, `step(list,now)`, `broadcast`, `inSanctuary`; `Kind={Hit=1,Guard=2,Parry=3,GuardBreak=4,Death=5,Respawn=6,Clash=7}`.
- `VFX/Palette`: colors/textures/sequence helpers. `VFX/SlashProfiles`: 8 slash profiles + ground impact sizes. `VFX/Pool`: 16 pooled burst parts (5 emitter styles), single `update`, `clearOwner`. `VFX/Slash`: per-actor persistent 4-layer Trail rig + tip emitters, pinned each frame to `equip.b/.t`. `VFX/Wind`: running wind. `VFX/CombatFX`: hit/block/parry/guard break/death/respawn/ground/dash/dodge/jump/land/charge/residue. `VFX/Director`: the only gameplay->VFX bridge. `VFX/Sound`: pooled positional sound bank (10 voices).
- `World/Layout`: pure layout + `validate`. `World/Atmosphere` (client). `ServerStorage/World/Builder`: terrain + structures. `ServerScriptService/World.server`: pcall'd launcher.
- Tests/tools: `tests/headless/*`, `tools/plot_layout.py`.

## 4. Animation changes
- Route movement/rotation are authored (`Routes.movement` shapes burst/bell/ramp/flat integrate to total distance; `turnLimit` locks rotation during strikes). Reactions displace along authored profiles.
- `Locomotion.luau` (~line 297): `compression` drive now adds `weight` = anticipation sink (0.09, x1.7 heavy during `phase=="Load"`) + decaying reaction dip (0.2*exp(-7t)) from `a.reactPulse` (set by `Prediction.syncReaction`). `Tuning.StopDecel` was lowered 119 -> 82 (less abrupt stops; blind). Duplicate legacy landing dust is suppressed when the Director owns the actor. The gait/IK solver, stride values and the pose keys in `Combat.luau` were NOT retuned. The "drunk walk / floaty feet" complaints are NOT demonstrably fixed; they were never observed.

## 5. VFX architecture
Director (per actor) -> Slash (persistent trails toggled by events, no per-swing instances), Wind (persistent ribbons + emitters toggled by velocity), CombatFX -> Pool/FX (one-shots). Pool returns bursts via one scheduler (`Director.tick` from the render loop). Clean-up: new motion `sequence` hard-cancels slash; `detach` clears pool owner, destroys rig; `Effects=false` cancels everything.

## 6. How effects are triggered
- Route: `Routes.events(name)` -> `{at,kind}`: `charge`, `trailOn` (at `strikeAt`), `slash`, `ground`, `trailOff` (at `followEnd`), `residue`. Fired when `(stamp - state.start)*state.rate >= at`; events later than 0.22s past due are skipped.
- Locomotion: edge detection in `Director.update` from `a.floor`, `a.vel`, `a.dash` (jump, land by fall speed, dash vs dodge by direction vs facing). Wind from smoothed `a.vel`/`a.acc`.
- Combat results: server `Strike` RemoteEvent -> `Director.onStrike`.

## 7. Dependencies / integration
See `docs/INSTALL.md`, `docs/INTEGRATION.md`. Needs original place's `OF_LabRig`, `Intent`, `Frame`. Roblox APIs only: ParticleEmitter, Trail, Attachment, PointLight, Terrain:FillBlock, CollectionService, RemoteEvent, Atmosphere, ColorCorrection, Bloom, DepthOfField, SunRays.

## 8. Tested (headless only)
33 tests (docs/TESTING.md); all `src` compiles with `luau-compile`; layout plotted (`docs/world_layout_validation.png`, a data plot, not a render).

## 9. Needs Roblox Studio verification (everything visual)
1. World build completes, time, no errors, lab undisturbed (terrain flat at y=1 under lab).
2. Trail appearance for each of the 8 profiles; FaceCamera choice; width/lifetime.
3. Wind helix reads as airflow, not a bubble; leg wisps; ground leaves.
4. Server hit sweep alignment with the visible blade; sanctuary blocks damage; Strike VFX positions.
5. Parry/riposte feel, buffering feel at real latency.
6. Locomotion weight term magnitude (watch for pelvis dip on every attack).
7. Performance: particle counts, Pool peak/denied (`Director.stats()`), terrain build hitch, memory.
8. Roof tilt direction on houses/shrine; bridge deck angles; bamboo/sakura sway pivot.
9. Colors in the actual lighting (night ClockTime 21.4 may be too dark: adjust `Builder.lighting`).

## 10. Known bugs / incomplete
- Sound is placeholder built-in rbxasset sounds (`VFX/Sound.luau` Bank; swap ids). Destruction is props only (`OF_Destructible`, `Kind.Prop=8`, hidden then restored; client shatter). No gait retune, no custom sky/distant silhouettes beyond terrain, waterfall is a sheet.
- `Pool` has no per-style cap; if 16 bursts are in flight new ones are dropped (`denied` counter).
- Terrain mountains are stepped voxels.

## 11. Recommended next improvements (see roadmap)

## 12. Continuing without breaking things
- Run `LUAU=... tests/headless/run_all.sh` before and after every change; it must stay green.
- Never reorder `Motion.AttackOrder` or `Reactions.Ids`; append only. Protocol packing depends on them.
- Keep `Routes.events` times monotonic and inside `total`; `vfx_tests` enforces this.
- Do not parent anything to `a.rig.model` from VFX except via Slash/Wind rigs (they are destroyed in `Director.detach`).
- Server owns damage; do not add client-authoritative hit logic.
- Layout changes: edit `World/Layout.luau`, rerun `world_tests`, re-plot.

## Prioritized roadmap
1. (P0) Open in Studio via Rojo, run checklist in section 9, capture real screenshots, and fix first-look problems (trail visibility, lighting darkness).
2. (P0) Watch locomotion in play; retune `Tuning.luau` (stride, lean) and verify the weight term; fix drunk/float if present.
3. (P1) Tune each `SlashProfiles` entry against real swings; verify light vs heavy readability.
4. (P1) Measure performance; tune Pool size, Atmosphere rates, terrain build time (consider coarser columns outside radius 120).
5. (P2) Replace placeholder sounds with authored audio; camera shake per `kick`.
6. (P2) Smooth terrain (use FillBall/FillWedge or imported meshes) and distant silhouette meshes; custom Sky.
7. (P3) Physics debris / destructible architecture beyond the prop tier.
8. (P3) Extend the remaining in-Studio check modules for Light/Strong intents.


---

## REWORK V2 — second autonomous pass (predefined-route polish + sword lifecycle completion)

This pass did NOT rebuild the architecture. The v1 route/reaction/VFX/world systems were kept.
It closed concrete gaps found by auditing the v1 source, and fixed a pre-existing failing test.

### Files changed (all under `src/`)
- `ReplicatedStorage/OneFrame/Motion.luau` — added 2 moves (`Plunge`, `Recover`); appended 8 ids to
  `AttackOrder` (17..24): DrawQuick, DrawCombat, DrawSlow, SheatheSlow, SheathePostCombat, Chiburi,
  Plunge, Recover. **Append-only**: ids 1..16 unchanged. `IntentBase` derives from `#AttackOrder`,
  so Light/Strong intents moved 17/18 -> **25/26**. Everything (Pilot, Protocol, Prediction, tests)
  derives ids; nothing hardcodes them.
- `ReplicatedStorage/OneFrame/Combat.luau` — added body-key triplets (pelvis/hips/spine/step/offhand)
  for the 6 lifecycle variants that previously had hand/blade keys only, plus Plunge and Recover.
  This gives them torso/hip/footwork weight instead of arm-only motion.
- `ReplicatedStorage/OneFrame/Route/Routes.luau` —
  - new `Plunge` route (class finisher, air+ground, reaction Knockdown, slash "Plunge");
  - `Aerial.follow` += `{go=Plunge,input=Strong,from=.30,air=true}`;
  - `Riposte.follow` = `{Reverse(Light,.30), Turn(Strong,.34)}` (parry counter no longer dead-ends);
  - Strong opener while airborne -> Plunge;
  - util route defs for the 6 lifecycle variants + Recover;
  - **BufferLead .16 -> .10** (fixes pre-existing failing test: .16 left only ~4ms dead-zone before
    Cross's follow window, so "too-early" inputs were always buffered).
- `ReplicatedStorage/OneFrame/Route/Reactions.luau` — appended `Recovery` reaction (authored get-up,
  anim "Recover", brief invuln .25, lockAttack .30); `Knockdown.chain="Recovery"`.
- `ReplicatedStorage/OneFrame/Simulation.luau` —
  - context draw/sheath selection in `steer`: sprint->DrawQuick, active counter->DrawCombat,
    else Draw; sheathe after recent combat->SheathePostCombat; Chiburi/variant gating by drawn state;
  - deterministic get-up chain in `step`: a finished Knockdown auto-starts Recovery (runs identically
    in server sim and client prediction).
- `ReplicatedStorage/OneFrame/Prediction.luau` — predict loop now calls `syncReaction` when
  `reactStart` changes, so the get-up (and any reaction) plays immediately under prediction.
- `ReplicatedStorage/OneFrame/Pilot.luau` — `Chiburi = Keys.H`.
- `ReplicatedStorage/OneFrame/VFX/SlashProfiles.luau` — appended `Plunge` profile + Order entry.

### How effects trigger (unchanged mechanism)
`Routes.events(name)` emits the timed event list; `VFX/Director` fires them off the same pose clock.
Plunge uses the new "Plunge" slash profile + a heavy ground event. No Director changes were needed.

### Tested (headless Luau, real execution — 44 passed / 0 failed)
- combat_tests 22, vfx_tests 6, world_tests 5, **expansion_tests 11 (new)**.
- New coverage: append-only id integrity; new route phase coherence; Plunge profile/events;
  standing-vs-sprint draw selection; draw/sheath/Chiburi gating; Aerial->Plunge and airborne Strong
  opener; Riposte->Reverse; Knockdown->Recovery chain + invuln + attack-lock/release.
- Runner: a from-source Luau 0.750 CLI (`luau-run`) built in the sandbox; binary cached on the
  `qa-cache` branch. `tests/headless/run_all.sh` picks up `*_tests.luau` automatically.

### NOT verified — requires Roblox Studio (honest)
- All VISUAL results: the 8 new body-key sets, Plunge blade arc/impact, get-up blend, lifecycle
  draw/sheath blends, foot planting, wind/slash appearance, world composition. No Studio runtime or
  screenshots were available in this environment. Treat new keyframes as authored drafts to review.
- Multiplayer replication of the new ids in a live server (logic is shared/deterministic, but a live
  session was not run).

### Known limitations / notes
- New animation keyframes are procedural approximations, not motion-captured assets; tune in Studio.
- `DrawSlow`/`SheatheSlow` are reachable via direct ids (lab); auto-selection currently uses
  Draw/DrawQuick/DrawCombat and Sheathe/SheathePostCombat. Wire idle-time selection if desired.
- `qa-cache` branch holds only the test binary (build artifact); delete when no longer needed.

### Prioritized continuation roadmap for Luna
1. Studio visual pass on the 8 new body-key sets + Plunge + Recover (weight, clipping, foot slide).
2. Tune Plunge descent feel (currently horizontal profile + gravity); consider a vertical drive curve.
3. Add idle-duration selection for DrawSlow/SheatheSlow (needs an idle timer field in Simulation).
4. Live 2-player replication check of intents 25/26 and the new direct ids.
5. Optional: dedicated aerial-juggle reaction tuning so Plunge on airborne victims reads as a slam.


## MAP v3 (generation overhaul) — for Luna
- Files: `World/Layout.luau` (heightfield + authored content + additive validate) and
  `ServerStorage/World/Builder.luau` (layered terrain, gableRoof, new structure builders, post-FX, particles).
- Contract preserved: `B.build(log)` entry + `OF_WorldBuilt` idempotency; `L.generate()/validate()`;
  tags OF_Sanctuary/OF_Destructible/OF_Target/OF_Sway/OF_Float; lab untouched; Config read defensively.
- New W fields consumed by Builder: paddies, pond, stairs, maples, forest, well (all optional via `or {}`).
- New zone "Paddies" flattens rice plots; pond pad flattens the pond disc. Both keep validate green.
- Next (Studio): visual pass on roofs/eaves, terrain transitions, lighting balance, particle density;
  consider a night sky; tune forest density and mountain silhouettes from gameplay cameras.


## MAP v4 (advanced reconstruction) — for Luna
- Builder.lighting no longer creates OF_CC/OF_Bloom/OF_DOF (client World/Atmosphere owns post). Keep it that way.
- New Layout API: L.region(x,z), L.Params{Forest,GroundCover,Logs}; new W fields groundcover/logs/stoneClusters.
- New Builder helpers: gableRoof (curved 2-segment), hipRoof (pagoda), groundcover/fallenLog/stoneCluster builders;
  B.reset() tears down OF_World + Terrain + attribute for regeneration.
- Terrain: plateaus + cliff bands in natural(); columnMaterial uses moisture()/banks/scree; water props set in B.terrain.
- Next (Studio): verify curved-roof continuity + cliff banding + material transitions + water; tune region density.


## PROPS v1 — for Luna
- New: ServerStorage/World/Props.luau (Lib[kind] builders + Props.populate(plan,ctx) + Props.clear()).
- Layout.planProps(W) -> W.propPlan (data). L.PropParams density knobs. Plan is headless-validated (prop_tests).
- Builder.build calls Props.populate after structures with ctx{part,cyl,C,M,V,CF,A,RGB,ground,folder,rng}.
- To add a prop: write Lib.<kind> (multi-part), add placements in Layout.planProps, add kind to prop_tests LIB.
- Next (Studio): verify proportions/seating/density; consider normal-aligning small ground props; add interior
  furniture set if buildings get interiors.
