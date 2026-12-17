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
