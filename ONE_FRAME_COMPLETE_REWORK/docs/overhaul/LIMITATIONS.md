# ONE FRAME — Honest Technical Limitations

1. **R6 Rig Constraint (6 Motor6Ds)**: Without elbows, wrists, fingers, or knees, full human motion-capture articulation (like *Ghost of Tsushima*'s finger grips, wrist rolls, and bent-knee footplants) cannot be authored natively inside an R6 skeleton. This overhaul uses analytical IK, parallel-transport arm twist limiting, `D.snapEase` acceleration, *zanshin* holds, hip/chest counter-rotation, and two-handed scabbard alignment to maximize fidelity on R6.
2. **No Binary `KeyframeSequence` / `rbxassetid://` Assets**: No fake animation IDs were invented. All animations are deterministic procedural keyframe tables in `Motion.luau` driven by `Locomotion.luau` + `Rig.luau`.
3. **GLB Offset Calibration**: External assets (`cape.glb` and the Tripo sword GLB) require one-time offset verification in Roblox Studio (`Config.Weapon.Grip`, `OffhandGrip`, `Sheath`).
