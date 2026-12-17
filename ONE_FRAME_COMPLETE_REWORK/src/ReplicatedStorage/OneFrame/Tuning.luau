-- Experimental laboratory defaults. No prestige or entitlement modifies these.
-- Overhaul: restored natural hip/chest counter-rotation, subtle banking, and grounded weight drop.
return table.freeze({
	Hz=60, MaxBatch=6, InputHz=30, SnapshotHz=20, Expire=.32, Horizon=.5, History=42, PendingLimit=16,
	RearSwing=90, FrontSwing=90,
	-- Gait weight. Distances in studs. Raise Drop for a heavier footfall,
	-- raise Stride for a slower, longer step at the same movement speed.
	WalkStride=.10, SprintStride=3.15,
	WalkLead=.78, SprintLead=.96,
	WalkLift=.50, SprintLift=1.08,
	WalkDrop=.30, SprintDrop=.18, WalkRise=.11, SprintRise=.26,
	-- Upper body. Yaw is radians per unit of stride phase; arms swing about the shoulder.
	HipYaw=.13, ChestYaw=-.10, YawRun=1.35, Sway=.13, SwayRun=.10, Bank=.028, BankRun=.052, Nod=.032, NodRun=.095,
	ArmFront=.38, ArmFrontRun=1.74, ArmBack=.32, ArmBackRun=1.50, ArmLen=1.62, ArmLagRun=.09,
	-- Studs the leg pivot (and the resting feet) sit in front of the torso centre.
	LegFwd=.45, LegBack=.45, WalkLegFwd=.20, WalkLegBack=.19, ArmFwd=.35, ArmBackPivot=.35, WalkArmFwd=.14, WalkArmBack=.14, ArmOut=0, ArmOutRun=0,
	-- Step style: Hang >1 holds the foot up longer before it drops; Knee tips the toe up on the swing.
	Hang=1.55, Knee=.38,
	Walk=9, Sprint=25, WalkAccel=89, SprintAccel=18, StopDecel=82, Fly=18, Jump=42, Gravity=128, Flash=52, StepCost=22,
	Duration=.23, Recovery=.38, Height=3, Radius=.82, StrideRise=.64,
	Mass=1.1, Length=3.6, Pivot=.40, Balance=1.33, Inertia=2.2,
	MaxOmega=14, Torque=392, Grip=1, BodyMass=8, Reach=.96,
	-- Two-handed ready angle: blade tracks forward across the left shoulder line.
	Idle=Vector3.new(1.05,.28,.18), MinAim=Vector3.new(-2.65,-1.32,0),
	MaxAim=Vector3.new(2.48,1.46,1),
	-- Flight (authored, server-validated). Speeds studs/s, angles radians.
	FlySpeed=26, FlyBoostSpeed=42, FlyAccel=58, FlyBrake=88, FlyVert=16,
	FlyTakeoff=.5, FlyRise=12, FlyHoverRate=6, FlyCeiling=235,
	FlyDrain=11.4, FlyBoostDrain=2.2, FlyHoverDrain=10.2, FlyMin=12, FlyRecover=25,
	FlyTakeoffCost=8, FlyLandRate=17, FlyFlare=6, FlyBoostRate=3,
	FlyBankMax=.55, FlyBankGain=.07, FlyBankRate=7, FlyPitchMax=.34, FlyPitchGain=.012,
	StanceLow=Vector3.new(.92,.08,.10), StancePost=Vector3.new(1.14,.36,.22),
})
