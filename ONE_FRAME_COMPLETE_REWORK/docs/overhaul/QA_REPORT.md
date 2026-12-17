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
