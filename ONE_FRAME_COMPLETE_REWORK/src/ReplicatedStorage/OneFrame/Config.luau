-- ONE FRAME  /  Kinematic    Shared defaults. Tune a private copy at runtime.
return {
	StudioGear = true, StudioLab = true, StudioControls = true,
	Sprint = 29, Dash = 52, DashTime = .205, DashCooldown = .65, DashForce = 3000,
	AnimationRange = 185, FXRange = 135, MaxEffects = 96, ParticleRate = 155,
	Near = 43, Mid = 92, ClothHz = 90, ClothQuality = 1,
	-- Templates live under OneFrame.Assets. No templates are required for the lab.
	Weapon = {
		Name = "", TwoHanded = true,
		-- The adapter's pivot is the sword model pivot. These offsets calibrate the
		-- temporary test sword; replace them per imported weapon, not in the engine.
		Grip = CFrame.new(0,0,-.35), OffhandGrip = CFrame.identity,
		Orientation = CFrame.identity,
		Length = 3.6, Base = .40, TipName = "Tip", BaseName = "Base",
		TrailStart = .12, TrailEnd = 1,
		Sheath = CFrame.new(-1.08,-.75,-.22)*CFrame.Angles(0,math.rad(171),0)*CFrame.Angles(math.rad(-18),0,0),
		-- Asymmetric chudan combat-ready guard instead of dead-center symmetric rest.
		Relaxed = {.24,.04,-1.08, 6,16,8, -8,-2,2,.04},
		Guard = {1.09,-.15,-1.55, -16,29,-24, -19,-4,4,.10},
		Run = {1.72,-.55,1.29, 156,-12,46, 9,-5,-3,.06},
		-- Named idle stance library (selectable by runtime state/posture).
		Stances = {
			Unarmed      = {1.35,-.72,-.25, 0,-8,0, 0,0,0,0},
			RelaxedSheathed = {1.25,-.68,-.32, 0,-6,0, -4,0,1,.02},
			CombatReady  = {.24,.04,-1.08, 6,16,8, -8,-2,2,.04},
			Focused      = {.38,.12,-1.24, 14,22,14, -14,-5,4,.10},
			PostCombat   = {.86,-.22,-.92, 42,-12,26, -12,-3,3,.06},
			LowEnergy    = {.62,-.44,-.86, 22,-24,18, -6,-10,3,.16},
		},
	},
	Cape = {
		Name = "", Offset = CFrame.new(0,.77,.52),
		-- Sequential unique bone names per imported chain. Axis +X lifts a downward chain toward -Z.
		Chains = {}, Rows = 6, Columns = 5, Length = 3.28, Width = 2.32,
		Gravity = 1, Stiffness = 12, Damping = .66, MaxLift = 1.59, MaxSide = .68,
	},
	World = {TerrainFine=true, FineRadius=122, PropScale=1, Weather=true, Fireflies=true, Scars=true},
	Settings = {
		Effects=true, Stiffness=19, Damping=.86, Lean=1, Speed=1, Curve=1, Inertia=1, Wind=5,
		WindAngle=125, Width=1, Lifetime=.155, Particles=1, Impulse=1, Blend=1, Quality=1,
		ShakeReduced=false, FlashReduced=false, EffectsReduced=false,
		Afterimages=true, Finishers=false, Hitstop=true,
		Joints=false, IK=false, Blade=false, Velocity=false, Bones=false, States=true,
	},
}
