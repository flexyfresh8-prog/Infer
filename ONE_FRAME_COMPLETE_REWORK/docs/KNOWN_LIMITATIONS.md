# Known limitations (honest)

1. No Roblox runtime was available: nothing here has been launched in Studio; no screenshots/animation captures exist. All visuals (trail look, particle sizes, colours, wind shape, terrain look, lighting) are written from API knowledge and are unverified.
2. The original request assumed a sanctuary mechanic, a damage system, and a world existed. The export had none; they were created (CombatServer, `OF_Sanctuary`, world builder). Existing gameplay (kinematic server sim, prediction, lab) is preserved.
3. `ONE FRAME R6.rbxl` is not edited. Place-level things (Intent/Frame remotes, OF_LabRig) rely on the original file.
4. Animation weight pass is minimal: a body-sink spring term for anticipation and reaction impact in `Locomotion.luau`, authored route movement/rotation profiles in the sim, and reaction dips. The gait/IK solver (strides, foot placement, turning) was NOT retuned: it could not be evaluated without playback.
5. Terrain is 4-stud voxel columns: slopes are stepped (mountains look blocky up close; fog is the mitigation). Terrain write cost (~16k FillBlock calls, yielded) is unmeasured. Waterfall is a translucent sheet + mist emitter, not simulated water. Roofs are slab approximations; roof tilt signs are reasoned, not seen.
6. Slash trails use Roblox Trail objects pinned to blade points: FaceCamera on core/aura layers is a guess; swap if trails look flat from the side.
7. Hit detection is a 3-sub-sample blade sweep vs capsule on the server at 60Hz. Very fast weapons or lag spikes may tunnel; not stress-tested against real latency.
8. Destruction is limited to server-tracked props (urns/crates tagged `OF_Destructible`, hidden for 28s then restored) with a client shatter effect. There is no physics debris and the terrain/buildings are not destructible.
9. Sound uses Roblox built-in `rbxasset://sounds/*` files named from memory as placeholders (`VFX/Sound.luau` Bank). Some may not exist in your client; a missing file is silent. Replace with your own asset ids. No custom audio was authored.
10. In-Studio check scripts: `SimulationChecks` (including 2 new Light/Strong cases) was executed headlessly and passes; the other `*Checks` modules (Motion, Stride, Terrain, Contact, Peer) were not run.
11. `Tuning.StopDecel` was lowered 119 -> 82 to soften abrupt stops. This is a blind tuning change; the gait/IK solver and stride values are otherwise unchanged and no walking was observed.


## Rework v2 limitations
- No Roblox Studio runtime / screenshots were available; all new animation keyframes (8 body-key
  sets), the Plunge arc, the Recovery get-up, and lifecycle blends are authored drafts that need a
  Studio visual pass. Headless logic tests (44) pass, but visual quality is unverified.
- BufferLead reduced .16 -> .10 to create a real early-input dead-zone (fixes a v1 failing test).
- DrawSlow/SheatheSlow currently require direct ids; idle-time auto-selection not yet wired.
- The `qa-cache` git branch stores only the headless test binary (build artifact), not game content.


## Map v3 limitations
- No Studio runtime: terrain layering, roof/eave geometry, lighting/post-FX balance, and particle density
  are authored but visually unverified. Verify in Studio from multiple camera angles (spawn, village, temple,
  river/bridge, forest) and tune.
- Sky uses the built-in sky51 textures at night; if the day skybox reads wrong at ClockTime 21.4, swap to a
  night sky or lower ClockTime toward dusk.
- Terrain uses ~2 FillBlock calls per column (128x128 grid) for layering; one-time cost at load. If load time
  is high on low-end devices, raise L.Step to 6 or drop the subsurface band.
- Petal/mist emitters and PointLights are budget-capped; raise Config.ParticleRate / LIGHT_MAX cautiously.


## Map v4 limitations
- No Studio runtime: curved-roof segment continuity, cliff banding, biome material transitions, and water
  appearance are authored but visually unverified. Inspect in Studio from spawn/village/temple/river/forest/pass.
- Terrain cost ~2 FillBlock/column on a 128x128 grid plus slope sampling; one-time at load. Raise L.Step to 6
  or drop the subsurface band if low-end load time is high.
- Post-processing is client-side (World/Atmosphere); a dedicated server shows base lighting only until a client
  loads. This is intentional to avoid double grading/bloom/DOF.


## Props v1 limitations
- No Studio runtime: prop proportions, ground seating on slopes, and density balance are authored but visually
  unverified. Inspect village/shrine/forest/road/river in Studio and tune PropParams density.
- Props raycast onto Terrain only; on very steep banks a prop may sit slightly proud of the surface. Upright
  props stay vertical (intentional); only small ground props could be normal-aligned later.
- ~240 props (~2-2.5k parts) added; streaming-friendly anchored models. Raise/lower L.PropParams for perf.
