-- ONE FRAME | Server-authoritative combat resolution for authored routes.
-- Called once per fixed tick from Match.server.luau after every Simulation.step.
-- Clients never report hits: they only send sanitized Intent packets (Protocol.sanitize).
-- This module:
--   * validates route + hit window timing from the SERVER's own simulation state
--   * sweeps the blade segment (3 sub-samples per tick) against victim capsules
--   * resolves parry / guard / hit, applies damage and authored reactions
--   * broadcasts one compact Strike event to nearby clients for VFX / camera
local storage=game:GetService("ReplicatedStorage").OneFrame
local Tags=game:GetService("CollectionService")
local Players=game:GetService("Players")
local S=require(storage.Simulation)
local T=require(storage.Tuning)
local D=require(storage.Dynamics)
local Routes=require(storage.Route.Routes)
local Rx=require(storage.Route.Reactions)
local Motion=require(storage.Motion)

local C={}
C.Kind={Hit=1,Guard=2,Parry=3,GuardBreak=4,Death=5,Respawn=6,Clash=7,Prop=8}
local V=Vector3.new
local VIEW=185
local BROAD=10
local capsuleTop,capsuleBottom,capsuleRadius=1.1,-2.1,.95

local strike -- RemoteEvent
local targets={}   -- non-player hittable models: model -> {h=Humanoid,root=Part,react=nil,...}
local sanctuaries={}
local props={}     -- destructible BaseParts tagged OF_Destructible: part -> {hp,max,solid,transparency,restore}
local PROP_RESPAWN=28

function C.init(remote)
	strike=remote
	local function addTarget(m)
		local h=m:FindFirstChildOfClass("Humanoid")
		local r=m:FindFirstChild("HumanoidRootPart")
		if h and r then targets[m]={model=m,h=h,root=r,home=r.CFrame,max=h.MaxHealth,s=S.new(r.Position,select(2,r.CFrame:ToOrientation())),regen=0} end
	end
	for _,m in Tags:GetTagged("OF_Target") do addTarget(m) end
	Tags:GetInstanceAddedSignal("OF_Target"):Connect(addTarget)
	Tags:GetInstanceRemovedSignal("OF_Target"):Connect(function(m) targets[m]=nil end)
	local function addProp(p)
		if p:IsA("BasePart") then
			local hp=p:GetAttribute("Hp") or 2
			props[p]={hp=hp,max=hp,solid=p.CanCollide,trans=p.Transparency,restore=0}
		end
	end
	for _,p in Tags:GetTagged("OF_Destructible") do addProp(p) end
	Tags:GetInstanceAddedSignal("OF_Destructible"):Connect(addProp)
	Tags:GetInstanceRemovedSignal("OF_Destructible"):Connect(function(p) props[p]=nil end)
	local function addSanct(p) if p:IsA("BasePart") then sanctuaries[p]=true end end
	for _,p in Tags:GetTagged("OF_Sanctuary") do addSanct(p) end
	Tags:GetInstanceAddedSignal("OF_Sanctuary"):Connect(addSanct)
	Tags:GetInstanceRemovedSignal("OF_Sanctuary"):Connect(function(p) sanctuaries[p]=nil end)
end

-- Sanctuary = any part tagged OF_Sanctuary whose box contains the point. No combat inside.
local function inSanctuary(pos)
	for p in sanctuaries do
		if p.Parent then
			local l=p.CFrame:PointToObjectSpace(pos)
			local h=p.Size*.5
			if math.abs(l.X)<=h.X and math.abs(l.Y)<=h.Y+6 and math.abs(l.Z)<=h.Z then return true end
		end
	end
	return false
end
C.inSanctuary=inSanctuary

local function broadcast(kind,at,attacker,victim,reaction,route,power)
	if not strike then return end
	local rid=if reaction then Rx.Ids[reaction] or 0 else 0
	local routeId=Motion.AttackIds[route] or 0
	for _,p in Players:GetPlayers() do
		local c=p.Character
		local root=c and c:FindFirstChild("HumanoidRootPart")
		if root and (root.Position-at).Magnitude<VIEW then
			strike:FireClient(p,kind,attacker,victim,rid,at,routeId,power or 1)
		end
	end
end
C.broadcast=broadcast

local function bladeSamples(s)
	local out={}
	for _,f in {0,.5,1} do
		out[#out+1]={s.oldBase:Lerp(s.base,f),s.oldTip:Lerp(s.tip,f)}
	end
	return out
end

local function victimFrame(vs)
	local look=V(-math.sin(vs.yaw),0,-math.cos(vs.yaw))
	return look
end

local function resolveVictim(att,vic,route,rname,point)
	local as,vs=att.s,vic.s
	if S.invulnerable(vs) then return end
	local push=V(vs.pos.X-as.pos.X,0,vs.pos.Z-as.pos.Z)
	if push.Magnitude<.05 then push=V(0,0,-1) end
	push=push.Unit
	local look=victimFrame(vs)
	local toAtt=-push
	local angle=math.deg(math.acos(math.clamp(look:Dot(toAtt),-1,1)))
	local side=if look:Cross(toAtt).Y>=0 then 1 else -1
	local vname,vt=S.routeOf(vs)
	local vroute=vname and Routes.Routes[vname]
	local at=point
	-- Parry: precise window, frontal only.
	if vroute and angle<100 and Routes.parryActive(vname,vt+1/T.Hz) then
		S.openCounter(vs)
		S.react(as,"Parried",-push.X,-push.Z,1,1)
		vs.poise=0
		broadcast(C.Kind.Parry,at,att.model,vic.model,"Parried",rname,1)
		return "parry"
	end
	local guarding=vroute~=nil and Routes.guarding(vname,vt) and angle<100
	local damage=route.damage or 0
	local poiseDamage=route.poise or 0
	local ctx={angle=angle,side=side,guarding=guarding,airborne=not vs.ground}
	if guarding then
		poiseDamage*=.8 damage*=.12
	end
	local poise,broken=Rx.poise(vs.poise,poiseDamage,100)
	vs.poise=poise vs.lastHitClock=vs.clock
	ctx.poiseBroken=broken
	local reaction=Rx.select(route.reaction or "Light",ctx)
	local def=Rx.Defs[reaction]
	S.react(vs,reaction,push.X,push.Z,1,side)
	if guarding and reaction~="GuardBreak" then
		-- Guard stays up: the reaction pushes but must not cancel the guard pose.
	end
	if damage>0 and vic.h.Health>0 then vic.h:TakeDamage(damage) end
	local kind=if reaction=="GuardBreak" then C.Kind.GuardBreak elseif guarding then C.Kind.Guard else C.Kind.Hit
	broadcast(kind,at,att.model,vic.model,reaction,rname,def.power)
	if vic.h.Health<=0 then broadcast(C.Kind.Death,at,att.model,vic.model,reaction,rname,1) end
	-- Attacker feel: tiny hit-stop is cosmetic and sent to clients as def.hitstop; sim never pauses.
	return "hit"
end

-- Player vs player / dummy resolution for one attacker.
local function attackerStep(att,list)
	local s=att.s
	local name,elapsed=S.routeOf(s)
	if not name then att.hitStart=nil return end
	local route=Routes.Routes[name]
	if not route or not route.hit then return end
	local active,box=Routes.hitActive(name,elapsed)
	if not active then return end
	if att.hitStart~=s.attackStart then att.hitStart=s.attackStart att.hitSet={} end
	if att.h.Health<=0 or inSanctuary(s.pos) then return end
	local samples=bladeSamples(s)
	local function tryTarget(key,vic)
		if att.hitSet[key] or vic.h.Health<=0 then return end
		local vs=vic.s
		if (vs.pos-s.pos).Magnitude>BROAD+box.reach*T.Length then return end
		if inSanctuary(vs.pos) then return end
		local a=vs.pos+V(0,capsuleBottom,0)
		local b=vs.pos+V(0,capsuleTop,0)
		local best,bestPoint
		for _,seg in samples do
			local base,tip=seg[1],seg[2]
			if box.reach~=1 then tip=base+(tip-base)*box.reach end
			local mid,dist=D.closest(base,tip,a,b)
			if not best or dist<best then best=dist bestPoint=mid end
		end
		if best and best<=capsuleRadius+box.radius then
			att.hitSet[key]=true
			resolveVictim(att,vic,route,name,bestPoint)
		end
	end
	for _,other in list do
		if other~=att then tryTarget(other.player,other) end
	end
	for m,t in targets do
		tryTarget(m,t)
	end
	-- destructible props: closest approach of any blade sample to the prop's centre
	local heavy=route.class=="heavy" or route.class=="finisher"
	for p,st in props do
		if st.hp>0 and p.Parent and not att.hitSet[p] and (p.Position-s.pos).Magnitude<BROAD+box.reach*T.Length+p.Size.Magnitude then
			local reach=p.Size.Magnitude*.5
			for _,seg in samples do
				local _,dist=D.closest(seg[1],seg[2],p.Position,p.Position)
				if dist<=reach*.8+.5 then
					att.hitSet[p]=true
					st.hp-=if heavy then 2 else 1
					if st.hp<=0 then
						p.Transparency=1 p.CanCollide=false p.CanQuery=false
						st.restore=os.clock()+PROP_RESPAWN
						broadcast(C.Kind.Prop,p.Position,att.model,att.model,nil,name,math.clamp(reach/1.5,.5,2))
					else
						broadcast(C.Kind.Hit,p.Position,att.model,att.model,"LightHit",name,.6)
					end
					break
				end
			end
		end
	end
end

local function propUpkeep()
	local t=os.clock()
	for p,st in props do
		if st.hp<=0 and t>=st.restore and p.Parent then
			st.hp=st.max p.Transparency=st.trans p.CanCollide=st.solid p.CanQuery=true
		end
	end
end
local function targetUpkeep(dt,now)
	propUpkeep()
	for m,t in targets do
		if not m.Parent then targets[m]=nil continue end
		local s=t.s
		-- Dummies are anchored fixtures: they run the same reaction sampler to move, then return home.
		if S.reactionOf(s) then
			s.clock+=1
			local react,rt,def=S.reactionOf(s)
			if react then
				local speed,yaw=Rx.sample(react,rt+1/T.Hz*.5,1/T.Hz,s.reactPower,s.reactSide)
				s.pos+=V(s.reactDirX,0,s.reactDirZ)*speed/T.Hz
				s.yaw+=yaw/T.Hz
				t.root.CFrame=CFrame.new(s.pos)*CFrame.Angles(0,s.yaw,0)
			end
			t.regen=now+3
		else
			s.clock+=1
			if t.regen>0 and now>t.regen then
				t.root.CFrame=t.home t.h.Health=t.max t.regen=0
				local _,yaw=t.home:ToOrientation()
				s.pos=t.home.Position s.yaw=yaw s.poise=0 s.invulnUntil=0
			end
		end
	end
end

-- Entry point: list = Match.server.luau record list (each has .s, .player, .model, .h)
function C.step(list,now)
	for _,att in list do
		if att.h.Health>0 then attackerStep(att,list) end
	end
	targetUpkeep(1/T.Hz,now)
end
return C
