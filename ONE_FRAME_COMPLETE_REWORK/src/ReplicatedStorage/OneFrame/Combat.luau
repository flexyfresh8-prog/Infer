local Motion=require(script.Parent.Motion)
local D=require(script.Parent.Dynamics)
local Combat={}

local V,A=Vector3.new,CFrame.Angles
local rad=math.rad
local zero=Vector3.zero

-- Each row describes a load, contact or finish. Positions are in root space.
-- Hip and chest rotations use degrees here. The chest rotates relative to the hips.
local function key(px,py,pz,hp,hy,hr,sp,sy,sr,fx,fy,fz,lx,ly,lz)
	return {
		pelvis=V(px,py,pz), hips=V(rad(hp),rad(hy),rad(hr)),
		spine=V(rad(sp),rad(sy),rad(sr)), step=V(fx,fy,fz), offhand=V(lx,ly,lz),
	}
end

local keys={
	Cross={
		key(.18,-.20,.19,   -4,-30,7,    0,-16,4,     -.04,.12,-.08,   -.83,.12,-1.04),
		key(-.07,-.17,-.39, -9,21,-4,    -7,14,-3,    -.10,0,-.61,      -1.48,-.03,.22),
		key(-.20,-.22,-.35, -9,37,-6,    -4,18,-4,    -.10,0,-.61,      -1.28,-.17,.58),
	},
	Reverse={
		key(-.19,-.20,.13,  -5,37,-8,    -3,15,-3,    -.13,.07,-.16,   -1.53,-.02,.44),
		key(.08,-.17,-.38,  -10,-11,3,   -5,-13,4,    -.10,0,-.46,     -.84,.02,-1.02),
		key(.22,-.24,-.21,  -5,-32,7,    -1,-15,3,    -.10,0,-.46,     -.81,.22,-1.21),
	},
	Overhead={
		key(.04,-.19,.21,   6,-24,5,     9,-13,6,     -.05,.14,-.12,   -.55,.70,-.94),
		key(-.02,-.19,-.41, -13,6,-3,    -12,8,-3,    -.11,0,-.61,     -.93,.29,-.80),
		key(-.08,-.38,-.39, -19,19,-5,   -14,11,-3,   -.11,0,-.61,     -1.35,-.23,.19),
	},
	Rising={
		key(.22,-.37,.12,   -11,-27,10,  -12,-16,6,   -.07,.07,-.12,   -.70,-.11,-1.10),
		key(-.04,-.19,-.27, -8,12,-2,    -4,12,-4,    -.11,0,-.51,     -1.36,-.29,.03),
		key(-.15,.02,-.14,  6,30,-7,     8,15,-4,     -.11,0,-.51,     -1.48,-.21,.20),
	},
	Diagonal={
		key(.22,-.17,.18,   4,-28,8,     8,-18,6,     -.05,.10,-.10,   -.63,.24,-1.09),
		key(-.06,-.20,-.39, -12,17,-5,   -11,11,-5,   -.14,0,-.57,     -1.36,-.12,-.14),
		key(-.21,-.34,-.35, -17,35,-7,   -13,12,-6,   -.14,0,-.57,     -1.28,-.32,.38),
	},
	Thrust={
		key(.12,-.21,.20,   -2,-27,5,    -1,-16,2,    -.10,.09,-.12,   -.59,.03,-1.13),
		key(-.01,-.19,-.47, -12,13,-2,   -8,11,-4,    -.11,0,-.67,     -1.48,-.12,.01),
		key(-.04,-.23,-.41, -14,21,-4,   -9,12,-4,    -.11,0,-.67,     -1.52,-.26,.19),
	},
	Lunge={
		key(.15,-.36,.24,   -8,-31,8,    -3,-17,5,    -.15,.21,-.19,   -.59,.17,-1.01),
		key(-.04,-.30,-.68, -15,14,-4,   -14,13,-4,   -.16,0,-1.00,    -1.35,-.15,-.04),
		key(-.13,-.41,-.66, -22,24,-6,   -16,10,-5,   -.16,0,-1.00,    -1.62,-.33,.35),
	},
	Turn={
		key(.14,-.25,.10,   -9,-24,8,    -6,-21,7,    -.10,.13,-.16,   -.75,.00,-.94),
		key(.01,-.14,-.19,  -9,-4,2,     -8,-8,2,     -.08,.08,-.31,   -1.61,.11,-.01),
		key(-.09,-.26,-.29, -11,27,-5,   -8,16,-5,    -.08,0,-.53,     -1.26,-.13,.48),
	},
	Heavy={
		key(.23,-.34,.29,   7,-33,9,     15,-22,9,    -.13,.16,-.15,   -.54,.68,-.70),
		key(-.11,-.25,-.55, -17,22,-5,   -15,15,-5,   -.17,0,-.82,     -.65,.32,-1.26),
		key(-.24,-.43,-.48, -21,39,-7,   -18,17,-7,   -.17,0,-.82,     -.88,-.34,-.68),
	},
	Aerial={
		key(.13,-.05,.11,   10,-28,10,   10,-19,8,    -.10,.43,.25,   -.62,.37,-.76),
		key(-.05,-.10,-.21, -17,16,-3,   -15,11,-4,   -.04,.17,-.49,  -1.57,.22,-.15),
		key(-.19,-.27,-.23, -21,34,-7,   -19,15,-5,   -.10,0,-.53,    -1.44,-.54,.45),
	},
	Block={
		key(-.03,-.17,-.07, -5,8,-2,     -3,7,-2,     -.16,.035,-.26, -.79,.05,-1.12),
		key(-.05,-.27,-.13, -8,12,-4,    -6,8,-2,     -.18,0,-.42,    -.60,.20,-1.36),
		key(-.02,-.18,-.10, -5,8,-2,     -4,7,-2,     -.18,0,-.42,    -.74,.11,-1.19),
	},
	Parry={
		key(-.07,-.22,-.08, -7,10,-4,    -5,8,-4,     -.13,.05,-.19,  -.77,.15,-1.14),
		key(.00,-.13,-.32,  -9,-2,4,     -11,-8,3,    -.15,0,-.46,    -1.00,.34,-1.05),
		key(.12,-.11,-.01,  4,-19,7,     3,-16,6,     -.15,0,-.46,    -1.33,.19,-.29),
	},
	Riposte={
		key(.16,-.21,.05,   4,-20,6,     6,-17,4,     -.07,.09,-.15,  -.91,.21,-.94),
		key(-.01,-.16,-.42, -10,15,-3,   -13,13,-4,   -.12,0,-.63,    -1.24,.23,-.44),
		key(-.20,-.28,-.37, -16,32,-7,   -14,17,-5,   -.12,0,-.63,    -1.40,-.20,.36),
	},
	Feint={
		key(.12,-.15,.06,   1,-10,4,     3,-9,3,      -.07,.05,-.11,  -.83,.19,-.99),
		key(.02,-.19,-.19,  -8,7,-1,     -7,7,-3,     -.09,0,-.34,    -.73,.25,-1.17),
		key(.08,-.17,.08,   2,-12,3,     4,-8,3,      -.09,0,-.34,    -.92,.16,-.90),
	},
	Clash={
		key(-.04,-.19,-.24, -10,12,-3,   -8,8,-3,     -.15,.03,-.29,  -.69,.30,-1.31),
		key(.12,-.26,.10,   6,-13,6,     9,-10,6,     -.15,0,-.29,    -.86,.40,-1.06),
		key(.16,-.20,.20,   10,-18,7,    10,-15,7,    -.09,0,-.18,    -1.40,.30,-.23),
	},
	Draw={
		key(.06,-.18,.04,   -4,22,-2,    -6,18,-2,    -.06,.02,-.14,  -1.16,-.54,-.44),
		key(.06,-.14,-.08,  -4,-12,2,    -4,-10,2,    -.08,0,-.24,    -1.08,-.36,-.68),
		key(0,-.06,-.04,   0,0,0,       0,0,0,       0,0,-.20,      0,.02,-1.02),
	},
	Sheathe={
		key(.03,-.12,-.07,  -3,5,-2,     -3,8,-2,     -.06,.02,-.10,  -.94,-.58,-.09),
		key(-.10,-.13,-.08, -5,17,-5,    -6,20,-5,    -.09,0,-.16,    -.96,-.61,.00),
		key(-.11,-.11,-.03, -3,19,-6,    -3,21,-5,    -.09,0,-.16,    -1.02,-.67,.00),
	},
	Blocked={
		key(-.04,-.19,-.34, -10,15,-4,   -10,13,-4,   -.12,.02,-.42,  -1.15,.11,-.93),
		key(.13,-.26,.16,   6,-15,7,     10,-15,7,    -.12,0,-.42,    -1.06,.30,-1.06),
		key(.08,-.22,.04,   -4,4,3,      -5,8,2,      -.12,0,-.42,    -.88,.19,-1.10),
	},
	Miss={
		key(.04,-.16,-.07,  -5,8,1,      -4,13,2,     -.09,.05,-.13,  -.76,.19,-1.13),
		key(-.18,-.19,-.38, -12,29,-6,   -12,21,-6,   -.13,0,-.54,    -1.49,.05,.32),
		key(-.21,-.31,-.36, -17,35,-7,   -12,18,-7,   -.13,0,-.54,    -1.47,-.17,.38),
	},
	Hit={
		key(.02,-.15,.04,   -2,-7,2,     4,-9,3,      -.10,.04,-.08,  -1.02,.08,-.78),
		key(.13,-.21,.27,   7,-16,10,    20,-13,12,   -.17,0,.12,     -1.52,.33,-.38),
		key(.14,-.30,.16,   -8,-15,7,    -7,-12,8,    -.17,0,.12,     -1.36,-.24,-.42),
	},
	Break={
		key(.03,-.17,.01,   3,-9,4,      5,-12,5,     -.08,.07,-.07,  -.84,.13,-1.04),
		key(.18,-.22,.37,   13,-24,9,    24,-18,10,   -.25,0,.41,     -1.56,.42,-.26),
		key(-.11,-.69,.22,  -23,16,-11,  -28,13,-10,  -.21,0,.21,     -.81,-1.14,-.53),
	},
	Swing={
		key(.18,-.20,.26,   8,-30,7,     16,-22,6,    -.08,.14,-.14,  .48,1.00,.12),
		key(-.08,-.32,-.44, -16,12,-5,   -18,10,-5,   -.14,0,-.68,    -.28,.06,-1.28),
		key(-.20,-.44,-.38, -22,32,-8,   -20,18,-8,   -.14,0,-.68,    -.88,-.52,-.82),
	},
	Interrupt={
		key(-.04,-.16,-.06, -6,6,-3,     -5,7,-3,     -.08,.05,-.09,  -.72,.16,-1.14),
		key(.10,-.22,.14,   4,-14,6,     4,-10,5,     -.11,0,-.26,    -1.12,.23,-.74),
		key(.02,-.20,-.02,  -5,7,-2,     -4,6,-2,     -.11,0,-.26,    -.77,.17,-1.05),
	},

	-- ===== rework v2: body weight for lifecycle variants, aerial finisher, get-up =====
	DrawQuick={
		key(.10,-.26,.10, -6,30,-3, -8,24,-3, -.10,.02,-.20, -1.12,-.50,-.50),
		key(.02,-.16,-.16, -5,-16,2, -5,-12,2, -.12,0,-.34, -1.04,-.30,-.74),
		key(0,-.08,-.06, 0,-2,0, 0,-2,0, 0,0,-.22, 0,.02,-1.02),
	},
	DrawCombat={
		key(.08,-.24,.08, -5,26,-2, -7,20,-2, -.08,.02,-.16, -1.14,-.52,-.46),
		key(.04,-.18,-.12, -6,-8,3, -6,-6,3, -.10,0,-.30, -1.06,-.32,-.70),
		key(-.02,-.14,-.10, -4,10,-2, -5,9,-2, -.12,0,-.30, -.72,.14,-1.16),
	},
	DrawSlow={
		key(.03,-.14,.03, -2,14,-1, -3,12,-1, -.04,.01,-.10, -1.18,-.56,-.42),
		key(.03,-.10,-.06, -2,-8,1, -2,-7,1, -.05,0,-.18, -1.10,-.38,-.64),
		key(0,-.05,-.03, 0,0,0, 0,0,0, 0,0,-.18, 0,.02,-1.00),
	},
	SheatheSlow={
		key(.02,-.10,-.05, -2,4,-1, -2,6,-1, -.04,.01,-.08, -.92,-.56,-.10),
		key(-.08,-.11,-.07, -4,14,-4, -4,17,-4, -.07,0,-.14, -.95,-.60,.00),
		key(-.09,-.09,-.02, -2,17,-5, -2,19,-4, -.07,0,-.14, -1.00,-.65,.00),
	},
	SheathePostCombat={
		key(.14,-.16,.02, 4,-18,5, 6,-14,4, -.06,.04,-.10, -.90,-.40,-.30),
		key(-.06,-.13,-.08, -5,16,-4, -6,19,-4, -.09,0,-.16, -.96,-.60,.00),
		key(-.11,-.11,-.03, -3,19,-6, -3,21,-5, -.09,0,-.16, -1.02,-.67,.00),
	},
	Chiburi={
		key(.06,-.12,.04, 2,-12,3, 4,-10,2, -.05,.02,-.08, -.86,-.20,-.60),
		key(.12,-.16,-.06, 6,-22,6, 8,-16,5, -.08,0,-.18, -.92,-.44,-.24),
		key(.04,-.10,-.02, 1,-6,1, 2,-5,1, -.03,0,-.14, -.90,-.52,-.40),
	},
	Plunge={
		key(.06,-.02,.08, 8,-20,6, 10,-16,5, -.06,.30,.10, -.70,.30,-.80),
		key(-.04,-.34,-.30, -18,10,-4, -16,8,-4, -.14,0,-.52, -1.30,-.20,-.30),
		key(-.10,-.46,-.24, -24,16,-6, -20,12,-5, -.16,0,-.40, -1.10,-.60,-.20),
	},
	Recover={
		key(-.08,-.52,.18, -20,14,-8, -22,10,-7, -.18,0,.16, -.84,-.90,-.40),
		key(.02,-.24,-.06, -8,6,-2, -8,5,-2, -.08,0,-.18, -.96,-.40,-.70),
		key(0,-.08,-.04, 0,2,0, 0,2,0, 0,0,-.20, -.60,.06,-1.06),
	},
}

local idle={pelvis=zero, hips=zero, spine=zero, step=zero, offhand=V(-1.45,-.66,-.43)}
local function blend(from,to,t)
	return {
		pelvis=from.pelvis:Lerp(to.pelvis,t), hips=from.hips:Lerp(to.hips,t),
		spine=from.spine:Lerp(to.spine,t), step=from.step:Lerp(to.step,t),
		offhand=from.offhand:Lerp(to.offhand,t),
	}
end

local function through(first,contact,last,u,at)
	return V(
		Motion.through(first.X,contact.X,last.X,u,at),
		Motion.through(first.Y,contact.Y,last.Y,u,at),
		Motion.through(first.Z,contact.Z,last.Z,u,at)
	)
end

local function release(first,contact,last,u,at)
	-- Move off the back foot before the blade crosses center. Land the step at contact.
	local drive=1-(1-u)^1.24
	return {
		pelvis=through(first.pelvis,contact.pelvis,last.pelvis,drive,at),
		hips=through(first.hips,contact.hips,last.hips,drive,at),
		spine=through(first.spine,contact.spine,last.spine,u,at),
		step=through(first.step,contact.step,last.step,drive,at),
		offhand=through(first.offhand,contact.offhand,last.offhand,u,at),
	}
end

local function orient(pose,move,state,strength)
	local spin=state.spin or 0
	local angle=D.wrap(spin)
	local turn=A(0,angle,0)
	local direction=state.dir*strength
	local directional=if move.guard or move.reaction or move.contact then 1 else .35
	local recoil=if move.reaction then (state.power-1)*strength else 0
	return {
		pelvis=turn*pose.pelvis+V(direction*.12*directional,-.12*recoil,.16*recoil),
		hips=pose.hips+V(-recoil*.06,angle-direction*.15*directional,direction*.12*directional),
		spine=pose.spine+V(-recoil*.16,-direction*.16*directional,direction*.13*directional),
		step=if move.spin then pose.step else turn*pose.step,
		offhand=turn*pose.offhand+V(direction*.27*directional,0,0),
	}
end

-- A single timeline evaluation drives both the full body and the sword contact.
function Combat.sample(a,now,dt,base)
	local state=a.state
	local p=Motion.sample(state,now,base,a.settings.Curve)
	local move=state.move
	local profile=move and keys[move.name]
	local body=idle
	if profile then
		local first,contact,last=table.unpack(profile)
		local i,u=state.segment,state.progress
		if a.combatSequence~=state.sequence then
			a.combatSequence=state.sequence
			a.combatFrom=a.combatPose or idle
		end
		if i==1 then
			-- The root-space snapshot preserves the previous silhouette on interrupts.
			body=blend(a.combatFrom,orient(first,move,state,1),D.ease(u^.9))
		elseif i==2 then
			body=orient(release(first,contact,last,u,move.contactAt),move,state,1)
		elseif i==3 then
			body=orient(last,move,state,1)
		else
			body=blend(orient(last,move,state,1),idle,D.ease(u))
		end
	end

	local turn=A(0,state.spin or 0,0)
	local hand=turn*V(p[1],p[2],p[3])
	local blade=turn*A(0,-rad(p[4]),0)*A(rad(p[5]),0,rad(p[6]))
	a.combatPose=body
	return {
		pelvis=body.pelvis, hips=body.hips, spine=body.spine, step=body.step,
		hand=hand, offhand=body.offhand, blade=blade, weight=state.weight,
	}
end

return Combat
