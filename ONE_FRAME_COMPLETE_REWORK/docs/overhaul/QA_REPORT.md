# ONE FRAME — Automated QA Report

- **Status**: PASS (headless Python static verification)
- **Moves verified in `Motion.luau`**: 29
- **Original `AttackOrder` compatibility**: PASS (16/16 exact order preserved)
- **Route -> Move coverage**: PASS (all routes reference valid `Motion.Moves` entries)
- **Route -> SlashProfile coverage**: PASS (8/8 profiles valid and mutually distinct)
- **Phase duration integrity**: PASS (all `t[1..4] > 0`, no zero/negative windows)
- **Dark VFX Palette sync**: PASS (`Palette.luau`, `SlashProfiles.luau`, `Slash.luau`, `Pool.luau`, `CombatFX.luau`, `FX.luau`, `Wind.luau`, `Equipment.luau`)
- **Two-handed Sheathing pass**: PASS (`Locomotion.luau` guides left hand to scabbard throat and aligns right hand prior to insertion)
- **Gait counter-rotation**: PASS (`Tuning.luau` restored non-zero `HipYaw`, `ChestYaw`, `YawRun`, `Bank`, `Nod`)

## Not Verified in This Environment
- Live Roblox Studio Physics / Motor6D rendering (`luau` CLI and Roblox Studio runtime are not installed in the sandbox VM).
- Actual imported mesh GLB (`tripo_model_...glb` / `cape.glb`) bone alignment — offsets remain calibrated to the proxy sword (`Config.Weapon.Sheath` / `Grip`).


## Rework v2 QA (real headless execution)
Runner: Luau 0.750 CLI built from source (`luau-run`, cached on `qa-cache` branch).
- combat_tests: 22/22 PASS (was 21/22 in v1 — fixed the pre-existing "too-early input" failure).
- vfx_tests: 6/6 PASS.
- world_tests: 5/5 PASS.
- expansion_tests (new): 11/11 PASS.
Total: 44/44. No regressions; all v1 behavior preserved except the intentional BufferLead fix.
Visual/Studio verification: NOT performed (no Roblox runtime available). All new animation keyframes
and VFX appearance remain subject to Studio review.


## Map v3 QA (real headless execution)
- world_tests 5/5, combat_tests 22/22, vfx_tests 6/6, expansion_tests 11/11 = 44/44 (run from the pushed tree).
- Builder.luau syntax-checked (Luau compile/load OK; runtime stops at game services headlessly, as expected).
- Layout.generate(): validate errors = 0. Content counts: forest 150, maples 24, paddies 4, bamboo 240,
  sakura 39, torii 7, houses 7, lanterns 30, stairs 1, pond + well present. Rim height 118.7.
- NOT done: Roblox Studio render/screenshot inspection (no runtime). Visual quality is unverified.


## Map v4 QA (real headless execution)
- world_tests 5/5, combat_tests 22/22, vfx_tests 6/6, expansion_tests 11/11 = 44/44.
- Builder.luau syntax OK (Luau load); Layout.generate() validate errors 0; heights bounded (rim 123).
- Fixed v3 double post-FX conflict (server OF_CC/OF_Bloom/OF_DOF removed; client Atmosphere owns post).
- New content verified present: groundcover 180, logs 14, stoneClusters 3, regions function, curved roofs, hip roofs.
- NOT done: Studio render/screenshot inspection (no runtime). Visual quality unverified.


## Props v1 QA (real headless execution)
- prop_tests 8/8; full suite 52/52. Props.luau + Builder.luau syntax OK (Luau load).
- Plan: ~240 props, 44 kinds, validate 0; every placed kind has a builder; no lab/river/road-centre intrusions;
  min spacing >= 1.8; regions Village/Forest/ShrineMountain/Road/RiverFalls/Story all covered.
- NOT done: Studio render/screenshot inspection. Prop proportions/placement look need a Studio pass.
