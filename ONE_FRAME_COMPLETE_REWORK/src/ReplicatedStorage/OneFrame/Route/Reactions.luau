-- ONE FRAME | Controlled hit-reaction library. Pure numbers, deterministic.
-- Every reaction is an authored displacement + rotation + lift profile. The
-- simulation samples it each tick; no physics forces are applied to victims.
local Routes=require(script.Parent.Routes)
local Rx={Defs={},Order={}}
local pi=math.pi
local GRAVITY=128 -- must equal Tuning.Gravity (asserted in tests)
Rx.Gravity=GRAVITY

local function def(name,d)
	d.name=name
	d.moveDur=d.moveDur or .2
	d.dist=d.dist or 0
	d.yaw=d.yaw or 0
	d.lift=d.lift or 0
	d.shape=d.shape or "burst"
	d.launchV=if d.lift>0 then math.sqrt(2*GRAVITY*d.lift) else 0
	d.anim=d.anim or "Hit"
	d.power=d.power or 1
	d.invuln=d.invuln or 0
	d.hitstop=d.hitstop or .03
	d.lockAttack=d.lockAttack or d.stun
	Rx.Defs[name]=d
	table.insert(Rx.Order,name)
end
--            stun = no input at all, lockAttack = no attacks (movement allowed afterwards), dur = total
def("LightHit",  {stun=.24,dur=.32,dist=.55,moveDur=.12,anim="Hit",power=.85,hitstop=.03})
def("HeavyHit",  {stun=.42,dur=.55,dist=1.5,moveDur=.20,anim="Hit",power=1.25,hitstop=.055})
def("SideHit",   {stun=.28,dur=.38,dist=.75,moveDur=.14,yaw=.55,anim="Hit",power=1.0,hitstop=.035})
def("RearHit",   {stun=.32,dur=.42,dist=1.0,moveDur=.16,yaw=0,anim="Hit",power=1.1,hitstop=.04,dirScale=1})
def("Stagger",   {stun=.60,dur=.78,dist=1.1,moveDur=.24,anim="Break",power=1.0,hitstop=.05})
def("Knockback", {stun=.62,dur=.80,dist=5.2,moveDur=.34,anim="Hit",power=1.45,hitstop=.06})
def("Launch",    {stun=.95,dur=1.15,dist=1.9,moveDur=.40,lift=5.6,yaw=-pi*.5,anim="Break",power=1.3,hitstop=.05})
def("Knockdown", {stun=1.30,dur=1.70,dist=4.4,moveDur=.32,anim="Break",power=1.6,hitstop=.075,invuln=.55,chain="Recovery"})
def("GuardBreak",{stun=.85,dur=1.05,dist=1.3,moveDur=.22,anim="Break",power=1.4,hitstop=.07})
def("GuardHit",  {stun=.10,dur=.18,dist=.45,moveDur=.10,anim="Hit",power=.5,hitstop=.04,lockAttack=.10})
def("Parried",   {stun=.45,dur=.60,dist=.9,moveDur=.18,anim="Break",power=1.1,hitstop=.09})
-- Authored get-up chained after Knockdown (rework v2). Controlled rise, brief invulnerability.
def("Recovery",  {stun=.30,dur=.55,dist=0,moveDur=.10,anim="Recover",power=.6,hitstop=0,invuln=.25,lockAttack=.30})

Rx.Ids={}
for i,n in Rx.Order do Rx.Ids[n]=i end

-- ctx: angle (0=attacker in front .. 180=behind, degrees), side (+1/-1), guarding,
--      airborne, poiseBroken, down (already knocked down)
function Rx.select(hint,ctx)
	if ctx.parrying then return "Parried" end
	if ctx.guarding then
		if hint=="Knockdown" or hint=="Heavy" or hint=="Knockback" or ctx.poiseBroken then return "GuardBreak" end
		return "GuardHit"
	end
	if ctx.airborne or hint=="Launch" then return "Launch" end
	if hint=="Knockdown" then return "Knockdown" end
	if hint=="Knockback" then return "Knockback" end
	if hint=="Stagger" or ctx.poiseBroken then return "Stagger" end
	local a=ctx.angle or 0
	if a>135 then return "RearHit" end
	if a>60 then return "SideHit" end
	if hint=="Heavy" then return "HeavyHit" end
	return "LightHit"
end

local shapes=Routes.Shapes
-- Sample at time t (seconds since reaction start).
-- returns pushSpeed (studs/s along push direction), yawRate (rad/s), launchV (nonzero only
-- on the first tick), active(bool)
function Rx.sample(name,t,h,power,side)
	local d=Rx.Defs[name]
	if not d then return 0,0,0,false end
	if t<0 or t>=d.dur then return 0,0,0,false end
	local speed,yaw,lv=0,0,0
	if d.dist>0 and t<d.moveDur then
		local u=t/d.moveDur
		speed=d.dist*(power or 1)/d.moveDur*shapes[d.shape](u)
		if d.yaw~=0 then yaw=d.yaw*(side or 1)/d.moveDur*shapes.bell(u) end
	end
	if d.launchV>0 and t<h then lv=d.launchV end
	return speed,yaw,lv,true
end
function Rx.stunned(name,t)
	local d=Rx.Defs[name]
	return d~=nil and t<d.stun
end
function Rx.attackLocked(name,t)
	local d=Rx.Defs[name]
	return d~=nil and t<d.lockAttack
end

-- Poise: damage accumulates, decays after 2s without hits. Returns new poise, broken.
function Rx.poise(current,add,limit)
	local p=current+add
	if p>=limit then return 0,true end
	return p,false
end
return Rx
